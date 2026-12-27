# wifi-gsm-generator

iOS Wi-Fi / GSM spoofing toolkit (Theos tweak, rootless/roothide, iOS 15–26).

The tweak lets you:
- spoof the **current network** (SSID / BSSID / security type) in Wi-Fi settings and the status sheet;
- spoof the **scan list**: your own networks (up to 20; ssid, bssid, security, rssi, channel), hide real networks;
- spoof the Control Center / status domain Wi-Fi data;
- spoof `CNCopyCurrentNetworkInfo` (what third-party apps see);
- guard `NEHotspotConfiguration` against SSID-based crashes;
- config model includes places for **WiGLE / OpenCelliD** providers (`wigleName`, `wigleToken`, `ocidToken`, `lastLat`, `lastLon`, `allowGeneratorFallback`) and **cell tower emulation** (`spoofTowers`, `towerCells`) — hooks are still to be done.

See `ios/README.md` for architecture, the 5 hook layers, roothide caveats and status.

## Build

```bash
export THEOS=$HOME/theos
cd ios
make package FINALPACKAGE=1            # rootless (THEOS_PACKAGE_SCHEME=rootless)
make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=roothide   # roothide (roothide/theos)
```

Deploy helpers: `ios/Scripts/deploy.sh`, `ios/Scripts/cfg.sh` (config mirror: `show|push|set`).

## iOS 15 – 26 support (0.2.0)

* `CNCopyCurrentNetworkInfo` hook is now really installed (`MSHookFunction`); before it
  was resolved with dlsym but never hooked.
* `NEHotspotNetwork` (`SSID` / `BSSID`) hooked — the API apps use since iOS 14.
* `WFCModernHooks` dynamically scans loaded classes for `WF*` / `CWF*` and hooks every
  string getter (`ssid` / `SSID` / `bssid` / `BSSID` / `networkName` / `currentSSID`),
  so renamed Wi-Fi classes on newer iOS releases are picked up automatically.
* Filter now also matches `Classes: UIApplication`, i.e. third-party apps get the
  tweak too (`com.apple.springboard`, `com.apple.Preferences` kept). A runtime gate
  in `WFCBootstrap` skips daemons and non-UI processes.
