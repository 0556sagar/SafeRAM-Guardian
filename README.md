# SafeRAM Guardian v1.1.0

**Profile: 8 GB RAM · 2048 MiB MemAvailable target · Smart mode · Magisk / KernelSU Next**

Monitors Linux MemAvailable. Only while BGMI is positively detected as the foreground app, and only when MemAvailable is below 2048 MiB, the module can force-stop third-party apps explicitly listed by the user in config/selected-apps.txt. It processes the list one app at a time and checks memory after each stop.

## Defaults
- RAM profile: 8192 MiB (actual RAM is detected independently).
- Target: 2048 MiB MemAvailable.
- Mode: smart; 30-second check interval.
- Game package names: com.pubg.imobile and com.tencent.ig.
- Selected-app list is intentionally empty after installation. No app is stopped until you choose packages.

## Select apps
Run with root:
```sh
su -c '/data/adb/modules/saferam_guardian/system/bin/saferam.sh installed'
su -c '/data/adb/modules/saferam_guardian/system/bin/saferam.sh add com.example.app'
su -c '/data/adb/modules/saferam_guardian/system/bin/saferam.sh remove com.example.app'
su -c '/data/adb/modules/saferam_guardian/system/bin/saferam.sh status'
```
Or edit /data/adb/modules/saferam_guardian/config/selected-apps.txt (one package per line). Only add apps you accept being force-stopped during gameplay.

## Safety
BGMI, Android core, Google Play services, Xiaomi/MIUI and common vendor packages are protected. If game foreground detection fails, cleanup is skipped. No arbitrary PID killing, kill -9, drop_caches, kernel tuning, boot image or system/vendor modifications. Force-stopped apps may restart, and notifications/sync may be delayed.

## Important
2 GB is a target, not a guarantee. Android manages RAM dynamically; MemAvailable is more meaningful than the simplistic Free RAM figure. Aggressive cleanup can hurt performance. No physical-device runtime test is claimed; verify behavior on your device and remove the module if problems occur.
