# SafeRAM Guardian v1.2.1

**Profile:** 8 GB RAM · 2048 MiB MemAvailable target · Smart mode · Magisk / KernelSU Next

SafeRAM Guardian is a conservative Android root module. It measures Linux `MemAvailable` (rather than the misleading `MemFree` value) and only considers Android `am force-stop` for installed third-party apps explicitly selected by the user when a supported game is foregrounded and available memory is below the configured target.

It does not kill arbitrary PIDs or send signals to root-owned processes.

## Defaults

- RAM profile: 8192 MiB; actual RAM is detected independently.
- Target: 2048 MiB `MemAvailable`.
- Mode: Smart; 30-second check interval.
- Supported game package defaults: `com.pubg.imobile` and `com.tencent.ig`.
- Selected-app list is empty after installation; nothing is force-stopped until the user selects packages.
- A detected external shell interpreter running a visible `.sh` script pauses app cleanup globally.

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

## Selected-app-only operation

The cleanup path is deliberately package-scoped: it calls Android `am force-stop` only for an explicitly selected, installed third-party package. It never terminates arbitrary processes, sends signals to PIDs, or modifies root/module directories.

**Important root-module companion-app warning:**
- Root module files and module directories under `/data/adb/modules` are not Android app packages and are not cleanup targets.
- A root module may also install a separate Android companion app. That companion app has its own package name and is distinct from the module files and daemon.
- **Do not select unknown root-module companion apps**, or any companion app whose background service you rely on. If selected, its Android app package may be force-stopped even though the module files remain untouched.
- The protected-package list covers known root managers, not every third-party module companion app. There is no reliable universal automatic detection of all such companion apps; never assume an unknown one is protected.

## Manual shell-script protection

Before cleanup, the daemon scans `/proc/*/cmdline` and process names for an external shell interpreter running a visible `.sh` script. If one is detected, **all app cleanup is skipped**, rather than risking force-stopping the app/session that launched it. The check is repeated immediately before each force-stop.

This is best-effort protection, not a guarantee. Android does not expose a perfect universal mapping from every shell script to its originating app. Scripts launched through opaque `sh -c` commands, renamed scripts, native daemons, or detached child processes may not be identifiable. Do not add terminal or automation apps to the cleanup list.

## Safety

- BGMI, Android core, Google Play services, Xiaomi/MIUI and common vendor packages are protected.
- Magisk, KernelSU / KernelSU Next, APatch, Termux and known Termux add-ons are blocked from selection.
- Only installed third-party user packages may be selected.
- The module uses `am force-stop` only for the exact selected package; it does not run `kill`, `kill -9`, terminate arbitrary PIDs, or modify `/data/adb/modules`.
- If game foreground detection fails, cleanup is skipped.
- No `drop_caches`, kernel tuning, boot-image, or system/vendor modifications.
- Force-stopped apps may restart; notifications and sync can be delayed.
- 2048 MiB is a target, not a guarantee. Android manages RAM dynamically and aggressive cleanup can hurt performance.

## Build, artifacts, and public releases

On every push to `main`, GitHub Actions validates shell syntax, checks required files and default configuration, creates the module ZIP, verifies ZIP integrity, uploads a temporary Actions artifact, and publishes or updates the public GitHub Release named `v<version>` using the version in `module.prop`.

A Git tag beginning with `v` or a manual workflow dispatch also runs the release publishing step. The Actions artifact is a temporary CI download (30-day retention); it is not a public GitHub Release asset. The public release ZIP is available from the repository's Releases page.

When preparing a new version, update the version in `module.prop` and this README before pushing. Reusing the same version updates that version's existing release; increment the version for a distinct release.

GitHub Actions checks packaging and shell syntax only. It does not prove runtime behavior on a physical phone; no physical-device runtime test is claimed. Verify on your device and remove the module if problems occur.

## Links

- [GitHub Releases](https://github.com/0556sagar/SafeRAM-Guardian/releases)
- [GitHub Actions](https://github.com/0556sagar/SafeRAM-Guardian/actions)
