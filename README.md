# SafeRAM Guardian

A conservative root module for Magisk and KernelSU Next. It periodically checks Linux `MemAvailable` and, only under configured pressure while the display is confirmed off, requests reclaim of **clean page cache**.

## Safety model
- Does not kill apps, games, shell sessions, or background processes.
- Does not change kernel tuning parameters or modify the boot image.
- Does not mount or replace system/vendor files.
- Skips reclaim while the screen is on, and also skips if screen state cannot be determined.
- Uses a 15-minute default cooldown and a small bounded log.
- Uninstalling the module removes its service; it makes no persistent kernel/system changes.

## Important limitation
This is **not a RAM booster**. `drop_caches=1` only asks Linux to discard clean file page-cache pages. It cannot free memory held by running apps or anonymous allocations, and reclaiming cache can increase later storage I/O. Android already manages memory aggressively, so this module may do nothing on many devices. No device runtime test is claimed.

## Install
1. Download the packaged ZIP from the GitHub Actions artifact or Releases.
2. In Magisk or KernelSU Next, install it as a module and reboot.
3. Check status from the module's Action button (if supported), or run `su -c /data/adb/modules/saferam_guardian/system/bin/saferam.sh status`.

## Configuration
Edit `config/settings.conf`:
- `CHECK_INTERVAL=300`: check interval in seconds (minimum 60).
- `MIN_AVAILABLE_MB=512`: absolute low-memory threshold.
- `MIN_AVAILABLE_PERCENT=10`: percentage threshold; the larger of absolute and percentage thresholds is used.
- `RECLAIM_COOLDOWN=900`: minimum seconds between reclaim requests.
- `LOG_ENABLED=1`: enable bounded log at `/data/adb/modules/saferam_guardian/saferam.log`.

Changing configuration requires no boot image changes. Reboot after editing to restart the service with the new interval.

## Compatibility
Designed for standard Magisk / KernelSU Next module layouts on Android. Root manager behavior and kernel support vary. The module only attempts reclaim if `/proc/sys/vm/drop_caches` is writable. Test on your own device and remove the module if you notice unwanted I/O or performance effects.
