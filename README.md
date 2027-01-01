# SafeRAM Guardian v1.2.0

**Profile: 8 GB RAM · 2048 MiB MemAvailable target · Smart mode · Magisk / KernelSU Next**

A conservative root module for Android. It measures Linux `MemAvailable` (not the misleading `MemFree` value), and only considers stopping third-party packages explicitly selected by the user when a supported game is foregrounded and available memory is below the configured target.

## Defaults
- RAM profile: 8192 MiB; actual RAM is detected independently.
- Target: 2048 MiB MemAvailable.
- Mode: Smart; 30-second check interval.
- Supported game package defaults: `com.pubg.imobile` and `com.tencent.ig`.
- Selected-app list is empty after installation; nothing is force-stopped until the user selects packages.
- Any detected external shell interpreter running a `.sh` script pauses app cleanup globally.

## KernelSU WebUI
Open the module's WebUI in KernelSU Next to view RAM, target, mode, foreground app, selected packages, and recent logs. The page can refresh status, change the target (512–4096 MiB), and add/remove installed third-party packages. The WebUI uses KernelSU's `ksu.exec` bridge and is not a native Magisk WebUI; on Magisk, use the CLI/config files below.

## CLI
Run as root:
```sh
su -c '/data/adb/modules/saferam_guardian/system/bin/saferam.sh status'
su -c '/data/adb/modules/saferam_guardian/system/bin/saferam.sh installed'
su -c '/data/adb/modules/saferam_guardian/system/bin/saferam.sh add com.example.app'
su -c '/data/adb/modules/saferam_guardian/system/bin/saferam.sh remove com.example.app'
su -c '/data/adb/modules/saferam_guardian/system/bin/saferam.sh target 2048'
```

Or edit `/data/adb/modules/saferam_guardian/config/selected-apps.txt` (one package per line).

## Manual shell-script protection
Before cleanup, the daemon scans `/proc/*/cmdline` and process names for an external shell interpreter running a visible `.sh` script. If one is detected, **all app cleanup is skipped**, rather than risking force-stopping the app/session that launched it. The check is repeated immediately before each force-stop.

This is deliberately conservative, but Android does not expose a perfect universal mapping from every shell script to its originating app. Scripts launched through opaque `sh -c` commands, renamed scripts, native daemons, or detached child processes may not be identifiable. Therefore this is best-effort protection, not a mathematical guarantee. Do not add terminal or automation apps to the cleanup list.

## Safety
- BGMI, Android core, Google Play services, Xiaomi/MIUI and common vendor packages are protected.
- If game foreground detection fails, cleanup is skipped.
- No arbitrary PID killing, `kill -9`, `drop_caches`, kernel tuning, boot-image, or system/vendor modifications.
- Force-stopped apps may restart; notifications and sync can be delayed.
- 2048 MiB is a target, not a guarantee. Android manages RAM dynamically and aggressive cleanup can hurt performance.

## Build and testing
GitHub Actions validates shell syntax and ZIP integrity and uploads an installable module ZIP as an artifact. No physical-device runtime test is claimed; verify on your device and remove the module if problems occur.
