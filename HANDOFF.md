# Technical Handoff Notes

Detailed engineering context for maintaining, updating, or upstreaming this fix if future Nexus Launcher or *Starfield* updates break DLC loading again.

## Baseline & Verified Identifiers

- **Host OS:** CachyOS Linux (`kernel 7.3.7-2-cachyos`)
- **Launcher:** `nexus-launcher-bin` `0.5.1-1` (`/opt/nexus-launcher/resources/app.asar`)
- **Upstream `nexus-xgameruntime` base commit:** `4443d11` (`Report when a configured endpoint needs no token or signature`)
- **Pinned Wine `libs/xml2` commit:** `db11d0f` (`wine-11.0`, verified by `cmake/xml2.lock.json`)
- **Compatdata prefix ID (local setup):** `5175d08fcae56c8c`
- **Store / Package IDs:**
  - Base game (*Starfield: Premium Edition*): `9NCJSXWZTP88`
  - *Constellation*: Store ID `9P90BH1ZH2R9` / Package ID `ffcf43f19b69a5859e6c944cae8ae935` (`Constellation.esm`)
  - *Shattered Space*: Store ID `9N77PDNB7CWZ` / Package ID `79c982f990490f596f8fe837f4b612bb` (`ShatteredSpace.esm`)
  - *Terran Armada*: Store ID `9MVJ1KSRJQJQ` / Package ID `22ffc7b757fce37d685f180cd1ce1bd0` (`SFBGS050.esm`, `BlueprintShips-SFBGS050.esm`)

---

## Diagnostic Timeline (All 4 Failure Layers)

### Layer 1: Nexus Launcher Content Validation (`game-content.js`)
- **Symptom:** Launcher refused to validate/install extracted Xbox DLC packages.
- **Cause:** DLC `layout_*.xml` files declare `Destination`-coordinate groups with `<Prefix>DelocalizedESM\</Prefix>` and `*.xvd` entries, while the extracted files sit directly under `Data\` without `DelocalizedESM\` or `.xvd` files.
- **Fix:** `patches/nexus-launcher-0.5.1-game-content.patch` adds `checkPayloadFolder()` fallback (retry without `layout.prefix` when `coordinate === 'destination'`) and skips missing `*.xvd` groups.

### Layer 2: `xgameruntime.dll` Package Discovery & UAF Crash (`Content.h`)
- **Symptom:** `Starfield.exe` crashed (`EXCEPTION_ACCESS_VIOLATION` at `Starfield.exe+0x2936366`) or enumerated zero DLCs.
- **Causes:**
  1. `content_layout_files()` failed on `*.xvd` entries and missing `DelocalizedESM\` subdirectories.
  2. `enumerate_content_packages()` freed the temporary `content_snapshot` and passed a stack-local `XPackageDetails` struct to the game's callback, leaving dangling pointers after `XPackageEnumeratePackages` returned.
- **Fix:** `src/System/Package/Content.h` skips `*.xvd`, adds `CONTENT_LAYOUT_DESTINATION` fallback without `prefix`, and persists strings/structs via `content_intern()` and `content_intern_details()`.

### Layer 3: Mount Layout, Trailing Backslash, and ~40 GB Startup Copy Race (`Mount.h`)
- **Symptom:** Non-deterministic flip-flop between launches (sometimes `Constellation.esm` loaded and expansions were missing; next launch expansions loaded and `Constellation.esm` was missing; other times all 4 were missing).
- **Causes:**
  1. `package_mount_collect()` needed the same `*.xvd` skip and `destination_relative` fallback; `package_mount_create()` needed a trailing `\` on `owner.p->path` (`XPackageGetMountPath`).
  2. `nexus-launcher` `0.5.1` does not run a FUSE mount-view broker (`XODUS_DLC_VIEW_PORT`), so `Mount.h` fell back to copying every file via `CopyFileW` from `~/.local/share/xodus-nexus/content/` to `/mnt/games/xodus/.xodus-mounts-XXXXXX/`. Because `Starfield.exe` calls `XPackageMountWithUiAsync` **twice per DLC** (6 mounts total, closing neither Mount #1 nor Mount #2 at boot), every launch copied **~40 GB** across two NVMe drives concurrently with `Starfield.exe`'s startup `TESDataHandler` `.esm` scan. Any mount finishing after the startup scan missed `.esm` loading (even though `Starfield.exe` later scanned its `.ba2` archives).
- **Fix:** `src/System/Package/Mount.h` stages a persistent read-only cache in `<parent-of-XODUS_MOUNT_ROOT>/.xodus-dlc-cache/<package-id>/` serialized per package with `package_mount_mutex` (`Local\XodusDlcCache-<id>`) and projects mounts with `CreateHardLinkW` (`package_mount_stage_file`, falling back to `CopyFileW` if cross-volume or unsupported). With warm cache, all 6 mounts complete in ~2–3s.

### Layer 4: Creations `Plugins.txt` Disabling Mounted DLC `.esm`s (`Starfield.ccc`)
- **Symptom:** After downloading Creations in-game (creating `%LOCALAPPDATA%\Starfield\Plugins.txt` + `ContentCatalog.txt`), all 4 DLC `.esm`s stopped loading on every launch **even when all 6 mounts completed before `Plugins.txt` was opened**.
- **Cause:** When `Plugins.txt` does not exist, `Starfield.exe` loads all discovered `.esm`s across `Data\` and mounted `XodusDlcMount-*\Data\` folders. Once `Plugins.txt` exists, `Starfield.exe` loads only hardcoded base masters (`Starfield.esm`, `BlueprintShips-Starfield.esm`, `SFBGS003..047.esm`), starred entries in `Plugins.txt`, and plugins listed in `Starfield.ccc`.
- **Fix:** `configs/Starfield.ccc` in `Documents\My Games\Starfield\Starfield.ccc` declares base + DLC `.esm` masters so all 4 DLCs load alongside `Plugins.txt` without touching the game install folder or `Plugins.txt`.

---

## Known Limitations & What to Check If It Breaks Again

1. **Cold-cache first launch:** Before `.xodus-dlc-cache` is populated on disk, Mount #1 still copies ~20 GB once. If a future first-run copy loses the startup timing race, launching a second time (warm hardlink cache) resolves it.
2. **Duplicate Store license roundtrips (`~1.5s x 2` per DLC):**
   - Even with `.xodus-dlc-cache` warm (hardlinking takes milliseconds), `package_mount_request_license()` in `Mount.h` still performs `XStoreAcquireLicenseForPackageAsync` -> `entitled_fetch()` (live HTTP request to the local Xodus account bridge, ~1.2–1.8s) on both Mount #1 and Mount #2 sequentially (~2.2–2.9s total).
   - In tested runs, `Starfield.esm` loaded ~1.1s *after* Mount #2 completed, so all 4 DLC `.esm`s loaded. If a future game patch speeds up boot or slows down license fetches so `Starfield.esm` opens before Mount #2 returns, check:
     - Reusing a still-valid `XStoreLicenseHandle` (`XStoreIsLicenseValid == TRUE`) across the duplicate Mount #2 in `Mount.h` (cutting startup mount latency roughly in half without bypassing license verification).
     - Whether newer `nexus-launcher` / `nexus-backend` releases implement `XODUS_DLC_VIEW_PORT` (`MountView.h`), which removes the need for `CopyFileW` / `.xodus-dlc-cache` entirely.
3. **New Nexus Launcher versions:** Upstream changes to `dist-electron/main/game-content.js` inside `/opt/nexus-launcher/resources/app.asar` may require regenerating `patches/nexus-launcher-0.5.1-game-content.patch` (check `DelocalizedESM` fallback and `*.xvd` handling). If `nexus-launcher` or `nexus-xgameruntime` merges upstream fixes for these layout/intern/mount bugs, this workaround may become partially or wholly obsolete.
4. **New official Starfield DLCs / Creations:** Any newly released official expansion `.esm` (or official Creation `.esm` not managed in `Plugins.txt`) should be appended to `configs/Starfield.ccc` in load order if `Plugins.txt` is present—`Starfield.ccc` may need to be updated depending on which Creations/DLCs a user has installed.

## Debugging Playbook (Wine / Proton)

- Logs live at `~/.local/share/xodus-nexus/logs/<compat-id>-latest.log`.
- `Mount.h`, `Content.h`, `XPackage.cpp`, and `XStore.cpp` already have opt-in `NEXUS_DLC_DIAGNOSTICS=1` stage telemetry via `src/Runtime/DlcDiagnostics.h` (requires `NEXUS_DLC_DIAGNOSTICS=1` in the game process environment; note Nexus Launcher regenerates `xodus-proton-game` each launch).
- If you ever need to trace `Starfield.exe` file opens again, Wine's `kernelbase.dll` exports (`CreateFileW`, `FindFirstFileExW`, etc.) start with an 8-byte hotpatchable prolog (`48 8d a4 24 00 00 00 00`) and `ntdll.dll` syscalls (`NtCreateFile`, `NtOpenFile`) start with a 16-byte syscall stub; filter strictly in-memory before calling `fprintf(stderr, ...)` so `msvcrt` `file_crit.crit` does not contend across threads.
