# AGENTS.md

Operational guidelines for AI agents and contributors working in `starfield-nexus-dlc-fix`.

## Repository Role

This repository packages patches, configuration, install/uninstall scripts, and a prebuilt Win64 `xgameruntime.dll` binary for an **unofficial workaround** enabling Microsoft Store *Starfield* DLCs on Linux under Nexus Launcher. Upstream runtime code lives in [`domsvoboda/nexus-xgameruntime`](https://github.com/domsvoboda/nexus-xgameruntime).

## Critical Invariants & Guardrails

1. **Never edit `~/.local/share/xodus-nexus/runtimes/`:** Nexus Launcher checks runtime integrity before launch. Place custom `xgameruntime.dll` builds only inside the game's Wine prefix (`pfx/drive_c/windows/system32/xgameruntime.dll`).
2. **Keep the `user.reg` DLL override:** Nexus Launcher strips `WINEDLLOVERRIDES` from the process environment (`proton.js`), so `"xgameruntime"="native,builtin"` must live under `[Software\\Wine\\DllOverrides]` in `pfx/user.reg`.
3. **Never use symlinks (`CreateSymbolicLinkW`) in `Mount.h`:** Windows symlinks report `nFileSizeLow == 0` and `FILE_ATTRIBUTE_REPARSE_POINT`, which can break asset size/reparse checks. Keep `CreateHardLinkW` (or `CopyFileW` fallback), which preserves regular directory entries, exact file sizes, and `FILE_ATTRIBUTE_READONLY`.
4. **Never bypass store/DRM checks:** Keep `package_mount_request_license` / `XStoreIsLicenseValid` / `package_mount_ui_recheck` intact in `Mount.h` and `PackageLicense.h`.
5. **Preserve user saves:** Never delete or modify `~/.local/share/xodus-nexus/compatdata/<compat-id>/pfx/drive_c/users/steamuser/Documents/My Games/Starfield/Saves/` or `~/.local/share/xodus-nexus/content/`.
6. **Avoid heavy `stderr` logging in Win32 file hooks:** If adding temporary `CreateFileW`/`NtCreateFile` tracing in Wine, filter paths strictly to `.esm`, `Plugins.txt`, and `XodusDlcMount` control calls—logging every `.ba2`/`CopyFileW` call triggers Wine `msvcrt` `file_crit.crit` lock contention and distorts startup timing.
7. **Strip diagnostics before publishing:** Always verify zero temporary `NEXUS_FILE_HOOK` / `NEXUS_FILE_TRACE` / `NEXUS_NT_TRACE` / `NEXUS_API_TRACE` / `NEXUS_MOUNT_DEBUG` / VEH handlers remain before rebuilding `artifacts/xgameruntime.dll` and regenerating `patches/nexus-xgameruntime-starfield-dlc.patch`.

## Standard Verification Commands

Run these before committing updates:

```bash
# 1. Verify scripts syntax and artifact checksum
bash -n scripts/install-xgameruntime.sh scripts/uninstall-xgameruntime.sh
(cd artifacts && sha256sum -c SHA256SUMS)

# 2. Verify xgameruntime patch applies cleanly against upstream 4443d11
git -C ~/src/nexus-xgameruntime apply --check patches/nexus-xgameruntime-starfield-dlc.patch

# 3. Smoke-test install/uninstall against a scratch HOME directory (never live prefix)
# See install-xgameruntime.sh / uninstall-xgameruntime.sh for exact flags.
```

## Updating `artifacts/xgameruntime.dll` & Patches

- **Rebuild `xgameruntime.dll`:**
  ```bash
  cmake -S ~/src/nexus-xgameruntime -B ~/src/nexus-xgameruntime/build-win64 -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_TOOLCHAIN_FILE=~/src/nexus-xgameruntime/win64-target.cmake \
    -DNEXUS_WINE_SOURCE=~/src/wine-xml2
  cmake --build ~/src/nexus-xgameruntime/build-win64 --target xgameruntime
  cp ~/src/nexus-xgameruntime/build-win64/bin/xgameruntime.dll artifacts/xgameruntime.dll
  (cd artifacts && sha256sum xgameruntime.dll > SHA256SUMS)
  ```
- **Regenerate runtime patch:**
  ```bash
  git -C ~/src/nexus-xgameruntime diff 4443d11 -- src/System/Package/Content.h src/System/Package/Mount.h \
    > patches/nexus-xgameruntime-starfield-dlc.patch
  ```
- Keep `LICENSE` (LGPL v2.1) and the disclaimer at the top of `README.md` intact whenever redistributing `xgameruntime.dll`.
