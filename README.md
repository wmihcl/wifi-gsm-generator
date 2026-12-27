# wifi-gsm-generator

iOS Wi-Fi / GSM spoofing toolkit (Theos tweak, rootless/roothide, iOS 15–17).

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
