# Starfield (Xbox / Microsoft Store) DLC Fix for Nexus Launcher on Linux

> **Disclaimer:** This is an **unofficial personal workaround** created solely to get *Starfield* DLCs working on my own system. It is **not** affiliated with, endorsed by, or part of Nexus Launcher, `nexus-xgameruntime`, Wine, Bethesda, or Xbox, and is provided **as-is with no support or warranty**. Use at your own risk and back up your saves and `app.asar` before making changes.

Fixes DLC installation, validation, mounting, and startup loading for Microsoft Store *Starfield: Premium Edition* (`9NCJSXWZTP88`) in Nexus Launcher on Linux, enabling:

- **Constellation Skin Pack** (`9P90BH1ZH2R9` -> `Constellation.esm`)
- **Shattered Space** (`9N77PDNB7CWZ` -> `ShatteredSpace.esm`)
- **Terran Armada** (`9MVJ1KSRJQJQ` -> `SFBGS050.esm`, `BlueprintShips-SFBGS050.esm`)

## Tested Environment

- **OS:** CachyOS Linux (kernel `7.3.7-2-cachyos`)
- **Launcher:** `nexus-launcher-bin` `0.5.1-1` (`/opt/nexus-launcher/resources/app.asar`)
- **Runtime source:** [`domsvoboda/nexus-xgameruntime`](https://github.com/domsvoboda/nexus-xgameruntime) commit `4443d11`
- **Pinned Wine XML2 source:** Wine `11.0` (`db11d0f`)

---

## Root Causes & Fixes

Getting all three DLCs to install and load consistently required fixing three separate issues across Nexus Launcher and `xgameruntime.dll`:

### 1. Launcher DLC layout validation (`game-content.js`)

Xbox Store DLC `layout_*.xml` files declare `Destination`-coordinate groups containing `<Prefix>DelocalizedESM\</Prefix>` (while extracted files on disk live under `Data\`, e.g. `Data\ShatteredSpace.esm`), as well as `*.xvd` entries that are omitted after extraction.

Without patching `/opt/nexus-launcher/resources/app.asar` (`dist-electron/main/game-content.js`), Nexus Launcher fails to validate extracted DLC payloads.

**Patch:** [`patches/nexus-launcher-0.5.1-game-content.patch`](patches/nexus-launcher-0.5.1-game-content.patch)
- Falls back to the `Destination` folder without `layout.prefix` when `coordinate === 'destination'` and `layout.prefix` (`DelocalizedESM\`) is absent on disk.
- Skips missing groups whose `layout.pattern` ends with `.xvd`.
- Pre-warms `<parent-of-game.path>/.xodus-dlc-cache/<productId>/` in `complete(game, pkg)` after DLC install or repair so the first launch uses instant hardlinks instead of copying ~20 GB during startup.

> **Upstream Issue:** Tracked in [`domsvoboda/nexus-launcher#517`](https://github.com/domsvoboda/nexus-launcher/issues/517).

<a id="original-dlc-layouts"></a>
<details>
<summary>Original <code>layout_*.xml</code> files and extracted directory paths for each DLC</summary>

In all three extracted DLC directories, **`.esm` files are placed directly under `Data/`** (there is no `DelocalizedESM/` subdirectory) and **no `.xvd` files are present** on disk.

#### Constellation Skin Pack (`9P90BH1ZH2R9`)

- **Layout file:** `layout_ffcf43f1-9b69-a585-9e6c-944cae8ae935.xml`

```xml
<Package>
  <Chunk Id="1000" Marker="Launch">
    <FileGroup DestinationPath="." SourcePath="." Include="*.*" />
    <FileGroup DestinationPath=".\Config\Images" SourcePath=".\Config\Images" Include="*.*" />
    <FileGroup DestinationPath=".\Data" SourcePath=".\Data" Include="*.*" />
  </Chunk>
</Package>
```

- **Extracted paths (relative to DLC root):**

```text
appxmanifest.xml
Config/Images/Logo150x150.png
Config/Images/Logo44x44.png
Config/Images/Logo480x480.png
Config/Images/LogoStore100x100.png
Config/Images/SplashScreen1920x1080.png
Data/Constellation - Localization.ba2
Data/Constellation - Textures.ba2
Data/Constellation.esm
layout_ffcf43f1-9b69-a585-9e6c-944cae8ae935.xml
MicrosoftGame.config
```

#### Shattered Space (`9N77PDNB7CWZ`)

- **Layout file:** `layout_79c982f9-9049-0f59-6f8f-e837f4b612bb.xml`

```xml
<?xml version="1.0" encoding="utf-8"?>
<!-- Packaging mapfile for Genesis ShatteredSpace: PC -->
<Package>
       <!-- Shattered Space Content -->
    <Chunk Id="1001" Tags="OmitFromDisc">
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="DelocalizedESM\ShatteredSpace*.esm"/>
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="ShatteredSpace - Main*.ba2"/>
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="ShatteredSpace - Textures*.ba2"/>
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="ShatteredSpace - Voices_en*.ba2"/>
    </Chunk>
     <!-- Localized content: French -->
    <Chunk Id="1030" Languages="fr-CA;fr-FR;fr-BE;fr-CH" Tags="OmitFromDisc">
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="ShatteredSpace - Voices_fr*.ba2"/>
    </Chunk>

    <!-- Localized content: German -->
    <Chunk Id="1031" Languages="de-AT;de-DE;de-CH" Tags="OmitFromDisc">
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="ShatteredSpace - Voices_de*.ba2"/>
    </Chunk>

    <!-- Localized content: Japanese -->
    <Chunk Id="1032" Languages="ja-JP" Tags="OmitFromDisc">
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="ShatteredSpace - Voices_ja*.ba2"/>
    </Chunk>

    <!-- Localized content: Spanish -->
    <Chunk Id="1033" Languages="es-AR;es-CL;es-CO;es-ES;es-MX" Tags="OmitFromDisc">
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="ShatteredSpace - Voices_es*.ba2"/>
    </Chunk>

      <!-- Launch chunk -->
    <Chunk Id="1002" Marker="Launch">
        <FileGroup SourcePath="." DestinationPath="." Include="*.Config"/>
        <FileGroup SourcePath=".\Config\Images\" DestinationPath=".\Config\Images\" Include="*.png"/>
        <FileGroup SourcePath="." DestinationPath="." Include="*.xvd"/>
    </Chunk>

</Package>
```

- **Extracted paths (relative to DLC root):**

```text
appxmanifest.xml
Config/Images/Logo150x150.png
Config/Images/Logo44x44.png
Config/Images/Logo480x480.png
Config/Images/LogoStore100x100.png
Config/Images/SplashScreen1920x1080.png
Data/ShatteredSpace - Main01.ba2
Data/ShatteredSpace - Main02.ba2
Data/ShatteredSpace - Textures.ba2
Data/ShatteredSpace - Voices_de.ba2
Data/ShatteredSpace - Voices_en.ba2
Data/ShatteredSpace - Voices_es.ba2
Data/ShatteredSpace - Voices_fr.ba2
Data/ShatteredSpace - Voices_ja.ba2
Data/ShatteredSpace.esm
layout_79c982f9-9049-0f59-6f8f-e837f4b612bb.xml
MicrosoftGame.config
```

#### Terran Armada (`9MVJ1KSRJQJQ`)

- **Layout file:** `layout_22ffc7b7-57fc-e37d-685f-180cd1ce1bd0.xml`

```xml
<?xml version="1.0" encoding="utf-8"?>
<!-- Packaging mapfile for Genesis Terran Armada (SFBGS050): PC -->
<Package>
       <!-- Terran Armada Content -->
    <Chunk Id="1001" Tags="OmitFromDisc">
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="DelocalizedESM\SFBGS050*.esm"/>
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="DelocalizedESM\BlueprintShips-SFBGS050*.esm"/>
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="SFBGS050 - Main*.ba2"/>
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="SFBGS050 - Textures*.ba2"/>
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="SFBGS050 - Voices_en*.ba2"/>
    </Chunk>
     <!-- Localized content: French -->
    <Chunk Id="1030" Languages="fr-CA;fr-FR;fr-BE;fr-CH" Tags="OmitFromDisc">
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="SFBGS050 - Voices_fr*.ba2"/>
    </Chunk>

    <!-- Localized content: German -->
    <Chunk Id="1031" Languages="de-AT;de-DE;de-CH" Tags="OmitFromDisc">
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="SFBGS050 - Voices_de*.ba2"/>
    </Chunk>

    <!-- Localized content: Japanese -->
    <Chunk Id="1032" Languages="ja-JP" Tags="OmitFromDisc">
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="SFBGS050 - Voices_ja*.ba2"/>
    </Chunk>

    <!-- Localized content: Spanish -->
    <Chunk Id="1033" Languages="es-AR;es-CL;es-CO;es-ES;es-MX" Tags="OmitFromDisc">
        <FileGroup SourcePath=".\" DestinationPath=".\Data" Include="SFBGS050 - Voices_es*.ba2"/>
    </Chunk>

      <!-- Launch chunk -->
    <Chunk Id="1002" Marker="Launch">
        <FileGroup SourcePath="." DestinationPath="." Include="*.Config"/>
        <FileGroup SourcePath=".\Config\Images\" DestinationPath=".\Config\Images\" Include="*.png"/>
        <FileGroup SourcePath="." DestinationPath="." Include="*.xvd"/>
    </Chunk>

</Package>
```

- **Extracted paths (relative to DLC root):**

```text
appxmanifest.xml
Config/Images/Logo150x150.png
Config/Images/Logo44x44.png
Config/Images/Logo480x480.png
Config/Images/LogoStore100x100.png
Config/Images/SplashScreen1920x1080.png
Data/BlueprintShips-SFBGS050.esm
Data/SFBGS050 - Main.ba2
Data/SFBGS050 - Textures.ba2
Data/SFBGS050 - Voices_de.ba2
Data/SFBGS050 - Voices_en.ba2
Data/SFBGS050 - Voices_es.ba2
Data/SFBGS050 - Voices_fr.ba2
Data/SFBGS050 - Voices_ja.ba2
Data/SFBGS050.esm
layout_22ffc7b7-57fc-e37d-685f-180cd1ce1bd0.xml
MicrosoftGame.config
```

</details>

---

### 2. Runtime DLC enumeration, UAF crash, and layout parsing (`Content.h`)

Once installed, `Starfield.exe` crashed (`EXCEPTION_ACCESS_VIOLATION` inside `Starfield.exe` at `+0x2936366`) or skipped DLCs due to issues in `nexus-xgameruntime`'s `src/System/Package/Content.h`:

1. **`*.xvd` & `DelocalizedESM\` rejection:** `content_layout_files` failed validation on omitted `*.xvd` patterns and required `Prefix` subdirectories even in `CONTENT_LAYOUT_DESTINATION`.
2. **Dangling pointers returned by `XPackageEnumeratePackages`:** `enumerate_content_packages` freed the temporary `content_snapshot` and reused a stack-local `XPackageDetails` across callbacks, leaving stale string/struct pointers when `Starfield.exe` retained `XPackageDetails` fields after enumeration returned.

**Fix in [`patches/nexus-xgameruntime-starfield-dlc.patch`](patches/nexus-xgameruntime-starfield-dlc.patch) (`src/System/Package/Content.h`):**
- Skip `.xvd` entries in `content_layout_files`.
- Add `CONTENT_LAYOUT_DESTINATION` fallback when `prefix` (`DelocalizedESM\`) is absent.
- Persist `XPackageDetails` strings and structs via `content_intern()` and `content_intern_details()`.

---

### 3. Mount path formatting and 40 GB startup copy race (`Mount.h`)

After discovery and store license acquisition succeeded, `Starfield.exe` exhibited a non-deterministic flip-flop between launches on the exact same save (e.g. `Constellation.esm` loading while `ShatteredSpace.esm` + `SFBGS050.esm` reported missing on one launch, then the opposite on the next launch).

Tracing `XPackageMountWithUiAsync` and filesystem calls revealed why:
1. `package_mount_collect` needed the same `*.xvd` skip and `destination_relative` fallback as `Content.h`, and `package_mount_create` needed a trailing `\` on `XPackageGetMountPath` results.
2. **Startup race condition (~40 GB `CopyFileW` bottleneck):** `nexus-launcher` `0.5.1` does not activate the FUSE mount-view broker (`XODUS_DLC_VIEW_PORT`), so `Mount.h` fell back to copying every file with `CopyFileW` from `~/.local/share/xodus-nexus/content/` to `/mnt/games/xodus/.xodus-mounts-XXXXXX/`. Because `Starfield.exe` mounts each of the 3 DLCs twice at boot (6 mounts total), every launch copied **~40 GB** across NVMe drives concurrently with `Starfield.exe`'s initial `Plugins.txt` / `.esm` scan. Whichever DLC finished before Starfield's startup plugin scan loaded; any mount finishing afterwards missed `.esm` loading.

**Fix in [`patches/nexus-xgameruntime-starfield-dlc.patch`](patches/nexus-xgameruntime-starfield-dlc.patch) (`src/System/Package/Mount.h`):**
- Skip `.xvd` entries and add `CONTENT_LAYOUT_DESTINATION` fallback in `package_mount_collect`.
- Ensure trailing `\` on `owner.p->path` in `package_mount_create`.
- Stage a persistent read-only cache under `<parent-of-XODUS_MOUNT_ROOT>/.xodus-dlc-cache/<package-id>/` guarded per-package with `package_mount_mutex` (`Local\XodusDlcCache-<id>`) and hardlink mounts via `CreateHardLinkW` (`package_mount_stage_file`, with `CopyFileW` fallback).
  - First launch populates `.xodus-dlc-cache` once (~20 GB); duplicate mounts and all subsequent launches hardlink DLCs in ~2-3 seconds total—well before Starfield scans `.esm` plugins.
- To avoid a cold-cache race on the first launch after installing or repairing DLCs in Nexus Launcher, [`patches/nexus-launcher-0.5.1-game-content.patch`](patches/nexus-launcher-0.5.1-game-content.patch) also pre-warms `.xodus-dlc-cache/<productId>/` in `complete(game, pkg)` (or you can run [`scripts/warm-dlc-cache.sh`](scripts/warm-dlc-cache.sh) manually).

> **Why FUSE (`XODUS_DLC_VIEW_PORT`) isn't active on CachyOS (`nexus-launcher-bin` `0.5.1-1`):**
> - Tested on CachyOS Linux with `nexus-launcher-bin` `0.5.1-1` (`/opt/nexus-launcher/resources/app.asar`) and `/dev/fuse` + `/usr/bin/fusermount3` present.
> - `nexus-xgameruntime` (`MountView.h`) and `nexus-backend` (`xodus-dlc-projection-host` + `DlcViewHost` in `xodus-cli` `0.2.18`) already implement the `XODUS_DLC_VIEW_PORT` FUSE projection broker.
> - However, `nexus-launcher-bin` `0.5.1-1` (the latest upstream `v0.5.1` release) bundles `xodus-cli` `0.2.16` under `~/.config/xodus-nexus/xodus-backends/releases/`, which predates `DlcViewHost` (`__dlc-view-host` is not present in the binary).
> - Even when `xodus-cli` `0.2.18` is compiled from `nexus-backend` and substituted in place of `0.2.16` (confirmed via `strings` that `0.2.18` ran without being overwritten), `nexus-launcher-bin` `0.5.1-1` does not set `XODUS_CONTENT_ROOTS` in `xodus-cli`'s environment, causing `DlcViewHost::start` to return `Ok(None)` and skip FUSE mounting. Until `nexus-launcher` passes `XODUS_CONTENT_ROOTS` and ships a newer `xodus-cli`, the `.xodus-dlc-cache` pre-warm workaround is required.

### 4. Creations `Plugins.txt` overriding mounted DLC `.esm`s (`Starfield.ccc`)

When no Creation mods are installed (`%LOCALAPPDATA%\Starfield\Plugins.txt` does not exist), `Starfield.exe` auto-loads every `.esm` discovered across `Data\` and mounted `XodusDlcMount-*\Data\` folders.

However, as soon as you download or enable any Creation in-game, Starfield creates `Plugins.txt` containing only your Creations mods. Once `Plugins.txt` exists, `Starfield.exe` loads only hardcoded base masters (`Starfield.esm`, `BlueprintShips-Starfield.esm`, `SFBGS003..047.esm`), plugins starred in `Plugins.txt`, and entries in `Starfield.ccc`—skipping `Constellation.esm`, `ShatteredSpace.esm`, `SFBGS050.esm`, and `BlueprintShips-SFBGS050.esm` even though their `XPackageMountWithUiAsync` mounts succeeded.

**Fix:** [`configs/Starfield.ccc`](configs/Starfield.ccc) placed in `Documents\My Games\Starfield\Starfield.ccc` inside the Wine prefix lists the official base + DLC `.esm` masters so all 4 DLC plugins continue loading cleanly alongside Creations' `Plugins.txt`. Note that `Starfield.ccc` may need to be updated depending on which official Creations or future DLCs you have installed (if an official Creation `.esm` isn't listed in `Plugins.txt`, add it to `Starfield.ccc`).

---

## Repository Contents

- [`artifacts/xgameruntime.dll`](artifacts/xgameruntime.dll) — Prebuilt Win64 Release DLL (`6.4 MiB`, LGPL-2.1) built from `domsvoboda/nexus-xgameruntime` @ `4443d11` + the patch in this repo.
- [`artifacts/SHA256SUMS`](artifacts/SHA256SUMS) — SHA-256 checksum for `xgameruntime.dll`.
- [`configs/Starfield.ccc`](configs/Starfield.ccc) — Official base + DLC master list (`Starfield.esm`, `Constellation.esm`, `ShatteredSpace.esm`, `SFBGS003..047.esm`, `SFBGS050.esm`, `BlueprintShips-SFBGS050.esm`) for `Documents\My Games\Starfield\`.
- [`patches/nexus-xgameruntime-starfield-dlc.patch`](patches/nexus-xgameruntime-starfield-dlc.patch) — Unified git diff for `nexus-xgameruntime` (`Content.h` and `Mount.h`).
- [`patches/nexus-launcher-0.5.1-game-content.patch`](patches/nexus-launcher-0.5.1-game-content.patch) — Unified diff for `nexus-launcher` `0.5.1` (`dist-electron/main/game-content.js`).
- [`scripts/install-xgameruntime.sh`](scripts/install-xgameruntime.sh) — Installs `xgameruntime.dll`, ensures `"xgameruntime"="native,builtin"` is set in `user.reg`, and installs `configs/Starfield.ccc`.
- [`scripts/uninstall-xgameruntime.sh`](scripts/uninstall-xgameruntime.sh) — Removes the prefix `xgameruntime.dll`, `user.reg` override, and `Starfield.ccc` (with optional `--remove-cache` and `--restore-asar` flags).
- [`scripts/warm-dlc-cache.sh`](scripts/warm-dlc-cache.sh) — Pre-populates `.xodus-dlc-cache` from extracted DLC content (useful after a DLC install/repair if not using the launcher patch).
- [`AGENTS.md`](AGENTS.md) — Operational guardrails and build/verification commands for contributors or coding agents.
- [`HANDOFF.md`](HANDOFF.md) — Technical deep-dive, verified IDs, known limitations, and debugging playbook for future updates.
- [`LICENSE`](LICENSE) — GNU Lesser General Public License v2.1 (matching upstream `nexus-xgameruntime`).

---

## Step-by-Step Setup Guide

```bash
git clone https://github.com/wildgatto/starfield-nexus-dlc-fix ~/src/starfield-nexus-dlc-fix
```

### Step 1: Patch Nexus Launcher (`0.5.1-1`) to validate & install the DLCs

> Back up `/opt/nexus-launcher/resources/app.asar` before modifying it.

```bash
sudo cp /opt/nexus-launcher/resources/app.asar /opt/nexus-launcher/resources/app.asar.bak

mkdir -p ~/src/nexus-app-unpacked
npx @electron/asar extract /opt/nexus-launcher/resources/app.asar ~/src/nexus-app-unpacked

cd ~/src/nexus-app-unpacked
patch -p1 < ~/src/starfield-nexus-dlc-fix/patches/nexus-launcher-0.5.1-game-content.patch

npx @electron/asar pack ~/src/nexus-app-unpacked ~/src/app.asar.patched
sudo cp ~/src/app.asar.patched /opt/nexus-launcher/resources/app.asar
```

Restart Nexus Launcher and install/validate *Constellation*, *Shattered Space*, and *Terran Armada*. Confirm each DLC directory under `~/.local/share/xodus-nexus/content/23fedb4b519949df62b717e7b4ed9e29/` has `.nexus-content-complete.json`.

### Step 2: Install patched `xgameruntime.dll`

#### Option A: Use the prebuilt artifact

```bash
cd ~/src/starfield-nexus-dlc-fix
chmod +x scripts/install-xgameruntime.sh
./scripts/install-xgameruntime.sh 5175d08fcae56c8c
```

*(Replace `5175d08fcae56c8c` if your Starfield compatdata directory under `~/.local/share/xodus-nexus/compatdata/` has a different ID.)*

> **Important:** Do **not** replace files inside `~/.local/share/xodus-nexus/runtimes/`, as Nexus Launcher verifies runtime integrity before launch. Nexus Launcher also strips `WINEDLLOVERRIDES` from the environment, which is why the DLL override must be placed in the prefix's `pfx/user.reg` (`[Software\\Wine\\DllOverrides]` -> `"xgameruntime"="native,builtin"`).

#### Option B: Build `xgameruntime.dll` from source

Requirements: `cmake`, `ninja`, `mingw-w64-gcc`, `widl` (Wine IDL compiler).

1. Clone `nexus-xgameruntime` at `4443d11` and apply the patch:
   ```bash
   git clone https://github.com/domsvoboda/nexus-xgameruntime ~/src/nexus-xgameruntime
   cd ~/src/nexus-xgameruntime
   git checkout 4443d11
   git apply ~/src/starfield-nexus-dlc-fix/patches/nexus-xgameruntime-starfield-dlc.patch
   ```
2. Provide the pinned Wine `11.0` (`db11d0f`) `libs/xml2` source verified by `cmake/xml2.lock.json`:
   ```bash
   git clone --depth 1 --branch wine-11.0 --filter=blob:none --sparse https://gitlab.winehq.org/wine/wine.git ~/src/wine-xml2
   git -C ~/src/wine-xml2 sparse-checkout set libs/xml2
   ```
3. Configure & build:
   ```bash
   cmake -S ~/src/nexus-xgameruntime -B ~/src/nexus-xgameruntime/build-win64 -G Ninja \
     -DCMAKE_BUILD_TYPE=Release \
     -DCMAKE_TOOLCHAIN_FILE=~/src/nexus-xgameruntime/win64-target.cmake \
     -DNEXUS_WINE_SOURCE=~/src/wine-xml2
   cmake --build ~/src/nexus-xgameruntime/build-win64 --target xgameruntime
   ```
4. Copy `build-win64/bin/xgameruntime.dll` into your prefix's `pfx/drive_c/windows/system32/xgameruntime.dll`, ensure `"xgameruntime"="native,builtin"` is in `pfx/user.reg`, and copy `configs/Starfield.ccc` into `pfx/drive_c/users/steamuser/Documents/My Games/Starfield/Starfield.ccc`.

---

## Verification

1. **First launch:** If `.xodus-dlc-cache` is not yet populated next to your game library (`/mnt/games/xodus/.xodus-dlc-cache`), the first launch copies the ~20 GB DLC payload once. If any DLC still finishes after Starfield's startup scan on the very first run, close the game and launch once more so all mounts use the instant hardlink cache.
2. **Save load check:** Loading an existing save requiring `Constellation.esm`, `ShatteredSpace.esm`, `SFBGS050.esm`, and `BlueprintShips-SFBGS050.esm` succeeds with no missing-content warning.
3. **In-game checks:**
   - **Constellation:** Check weapon/spacesuit workbench skins (e.g., Constellation Mark I suit / Equinox).
   - **Shattered Space:** Grav-jump to a non-faction star system without an active encounter to trigger the *Oracle* distress call.
   - **Terran Armada:** After reaching Akila City in the main story, listen to an SSNN kiosk (e.g., Akila City or Cydonia) until the *Opulence of the Stars* / Nirvana system broadcast triggers **"Attack of the Terran Armada"**.

   ![Shattered Space "What Remains" quest running in-game](assets/shattered-space-working.jpg)

---

## Rollback

Make sure Starfield and Nexus Launcher are closed before rolling back. None of these steps touch your saves under `~/.local/share/xodus-nexus/compatdata/<compat-id>/pfx/drive_c/users/steamuser/Documents/My Games/Starfield/Saves/` or installed DLCs under `~/.local/share/xodus-nexus/content/`.

### Option A: Automated script

```bash
cd ~/src/starfield-nexus-dlc-fix
chmod +x scripts/uninstall-xgameruntime.sh

# Remove prefix xgameruntime.dll, user.reg override, and Starfield.ccc
./scripts/uninstall-xgameruntime.sh 5175d08fcae56c8c

# Optional: also delete /mnt/games/xodus/.xodus-dlc-cache and restore app.asar from app.asar.bak
./scripts/uninstall-xgameruntime.sh 5175d08fcae56c8c --remove-cache --restore-asar
```

### Option B: Manual rollback

1. **Restore Nexus Launcher (`app.asar`):**
   ```bash
   sudo cp /opt/nexus-launcher/resources/app.asar.bak /opt/nexus-launcher/resources/app.asar
   ```
   *(Or reinstall the `nexus-launcher-bin` package if you did not keep `app.asar.bak`.)*

2. **Remove the patched `xgameruntime.dll` and Wine DLL override:**
   *(Replace `5175d08fcae56c8c` with your compatdata ID if different.)*
   ```bash
   PFX=~/.local/share/xodus-nexus/compatdata/5175d08fcae56c8c/pfx

   rm -f "${PFX}/drive_c/windows/system32/xgameruntime.dll"
   sed -i '/^"xgameruntime"="native,builtin"$/d' "${PFX}/user.reg"
   ```
   *(If `scripts/install-xgameruntime.sh` created a backup `user.reg.bak.*`, you can alternatively restore that file.)*

3. **Remove `Starfield.ccc`:**
   ```bash
   rm -f "${PFX}/drive_c/users/steamuser/Documents/My Games/Starfield/Starfield.ccc"
   ```
   *(If you had a prior `Starfield.ccc.bak.*` backup, restore it instead.)*

4. **Optional — Remove the DLC hardlink cache and build/source directories:**
   ```bash
   rm -rf /mnt/games/xodus/.xodus-dlc-cache
   rm -rf ~/src/nexus-app-unpacked ~/src/app.asar.patched ~/src/nexus-xgameruntime ~/src/wine-xml2 ~/src/starfield-nexus-dlc-fix
   ```
   *(Removing `.xodus-dlc-cache` frees the ~20 GB staging cache without deleting installed DLC payloads in `~/.local/share/xodus-nexus/content/`.)*

---

## Configuring with Antigravity

If you use [Antigravity](https://antigravity.google/) (`agy`), you can clone this repo and let Antigravity inspect `AGENTS.md`, `HANDOFF.md`, and your local Nexus Launcher paths to apply or adapt the setup for your machine:

```bash
git clone https://github.com/wildgatto/starfield-nexus-dlc-fix ~/src/starfield-nexus-dlc-fix
cd ~/src/starfield-nexus-dlc-fix
```

Then ask Antigravity something like:

> Read `README.md`, `AGENTS.md`, and `HANDOFF.md`, then configure the Starfield DLC fix for my local Nexus Launcher install and Wine compatdata prefix (backing up `app.asar` and `user.reg` first, and checking my `Plugins.txt` / installed Creations before installing `Starfield.ccc`).

Antigravity can also help you:
- Detect your compatdata prefix ID under `~/.local/share/xodus-nexus/compatdata/`
- Re-generate `patches/nexus-launcher-0.5.1-game-content.patch` if a newer Nexus Launcher release changes `game-content.js`
- Rebuild `xgameruntime.dll` from source or update `configs/Starfield.ccc` for your installed Creations and DLCs
