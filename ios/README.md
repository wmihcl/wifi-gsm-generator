# Wi-Fi Control (iOS 17.5.1 / Dopamine roothide)

Твик для спуфинга отображаемого Wi-Fi: SSID/BSSID текущей сети, список
сетей (потолок 0..20), эмуляция вышек. Плюс защитный слой, чтобы сторонние
приложения не падали от подмены.

Проверено на: **iPhone11,8 (iPhone XR), iOS 17.5.1, dopamine roothide, arm64e**.
Деплой-таргет: **iOS 14.0+** (`TARGET=iphone:clang:latest:14.0`, `Depends: firmware (>= 14.0)`); классы, которых нет в версии (напр. `STWifiStatusDomainData` — iOS 16+), пропускаются по `WFCAnyClassExists`.
Тесты на устройстве: **94 passed, 0 failed**.

---

## 1. Структура

```
ios/
├── Makefile                       # TARGET/ARCHS + цели деплоя
├── control                        # com.wifigsmgen.ios
├── README.md                      # этот файл
│
├── Tweak/                         # WifiControl.dylib
│   ├── Makefile, WifiControl.plist (фильтр: Preferences, SpringBoard, CoverSheet)
│   ├── Tweak.xm                   # %ctor: probe → конфиг → установка 5 слоёв
│   ├── Core/
│   │   ├── WFCEnv.{h,m}           # пути roothide (POSIX, без Foundation)
│   │   ├── WFCLog.{h,m}           # файл + os_log + stderr, ротация
│   │   ├── WFCGuard.{h,m}         # fail-safe после 3 исключений (БАГ3)
│   │   ├── WFCNetEntry.{h,m}      # модель сети + JSON
│   │   ├── WFCConfig.{h,m}        # модель конфига, потолок 20 (БАГ8)
│   │   ├── WFCConfigStore.{h,m}   # зеркало/основной/CFPrefs (БАГ4)
│   │   ├── WFCWire.{h,m}          # ЕДИНАЯ точка подмены (БАГ1)
│   │   ├── WFCNetPlan.{h,m}       # правило потолка 0..20 — чистые функции
│   │   └── WFCNetworkGuard.{h,m}  # защитный слой SSID-параметров (БАГ2)
│   └── Hooks/
│       ├── WFCPreferencesHooks.xm # WiFiKit UI + CaptiveNetwork
│       ├── WFCCStatusDomainHooks.xm # Control Center (STWifiStatusDomainData)
│       ├── WFCScanListHooks.xm    # список сетей (потолок 0..20)
│       ├── WFCNetworkGuardHooks.xm# NEHotspotConfiguration (защита)
│       ├── WFCPreferencesHooks.m  # probe-API
│       └── WFCProbe.m             # карта классов + универсальные жучки
│
├── Tests/                         # WiFiGsmGenTests (запуск по SSH)
│   ├── Makefile                   # подпись ldid -I + scp→tmp→mv
│   ├── ents.plist                 # platform-application + no-container
│   ├── main.m, WFCTest.h
│   ├── TestConfigRoundTrip.m      # JSON round-trip
│   ├── TestGuard.m                # fail-safe
│   ├── TestMirror.m               # зеркало/CFPrefs + потолок конфига
│   ├── TestNetPlan.m              # 26 тестов потолка (0/1/5/6/20/40)
│   ├── TestCFPrefs.m              # диагностика чтения
│   └── TestParseQuick.m           # парсинг реального конфига
│
├── Scripts/
│   ├── deploy.sh                  # build | test | logs | diag | config
│   └── cfg.sh                     # show | push | set — пишет в ОБА корня
│
└── layout/                        # DEBIAN/*, LaunchDaemons/*
```

---

## 2. Пять слоёв — что и где перехвачено

| Слой | Файл | Перехват | Проверено |
|---|---|---|---|
| **Клиент** | `WFCPreferencesHooks.xm` | `WFNetworkScanRecord.ssid/bssid`, `WFCurrentNetworkScanRecord.*`, `WFNetworkProfile.ssid`, `WFInterface.ssid/bssid`, `WFNetworkListController.currentNetworkName`, `WFSettingsController.*`, `CNCopyCurrentNetworkInfo` | ✅ |
| **SpringBoard** | `WifiControl.plist` | инъекция в SB (плашка Wi-Fi в шторке) | ✅ |
| **Control Center** | `WFCCStatusDomainHooks.xm` | `STWifiStatusDomainData.ssid/wifiName/SSID/bssid`, `CCUIConnectivityManager.wifiName` | ✅ группа установлена |
| **Список сетей** | `WFCScanListHooks.xm` | `WFNetworkListController.networks` | ✅ `0 -> 3` |
| **Защита** | `WFCNetworkGuardHooks.xm` | `NEHotspotConfiguration.initWithSSID:*` | ✅ группа установлена |

### Классы, которых НЕТ на 17.5.1

`WFScanRecord`, `WFNetworkRow` — из старых гайдов по WiFiKitUI.
Хукать их бессмысленно: хуки встанут «в пустоту».

Реально задействованы: `WFNetworkScanRecord`, `WFCurrentNetworkScanRecord`
(подкласс подключённой сети), `WFNetworkProfile`, `WFInterface`,
`WFNetworkListController`, `WFSettingsController`, `STWifiStatusDomainData`.

---

## 3. Подтверждённая работа

```
CONFIG_LOADED source=mirror enabled=1 spoofCur=1 ssid=WiFiControlTest nets=3
GROUP_INSTALLED Captive / StatusDomain / ScanList / NetworkGuard / WiFiKit
[DIAG] WFNetworkScanRecord.ssid  real="ExampleHomeWiFi" => "WiFiControlTest"
[DIAG] WFNetworkScanRecord.bssid real="aa:bb:cc:dd:ee:01" => "02:11:22:33:44:55"
NETPLAN [DIAG] networks 0 -> 3 (hideReal=0 extra=3)
TOTAL: 94 passed, 0 failed
```

---

## 4. Грабли roothide (самое важное)

### 4.1. ДВА разных каталога с ОДНИМ путём

```
SSH-шелл (jbroot):   /var/mobile/Library/RootHide/WifiControl/...
Preferences (rootfs): /rootfs/private/var/mobile/Library/RootHide/WifiControl/...
```

**Разные inode, разные файлы.** Если писать только в один — из шелла виден
один конфиг, а твик читает другой (симптом: «настройки не применяются»).

> [!IMPORTANT]
> `scp host:/rootfs/...` резолвится через **jb**-корень и может попасть
> не туда. `Scripts/cfg.sh` передаёт файл через `ssh + cat`, а не путём.

Используйте:
```bash
./Scripts/cfg.sh show              # посмотреть оба
./Scripts/cfg.sh push cfg.json     # записать в оба + перезапустить Preferences
```

### 4.2. Подпись CLI-бинаря в `/var/jb/usr/bin`

| Симптом | Причина | Решение |
|---|---|---|
| `exit=137` сразу | jetsam убивает неподписанный | `ldid -S` |
| `ldid` на устройстве тоже 137 | сам не подписан | подписывать **на Mac** |
| `ldid: Unknown header magic` | два `-S` — первый съедает entitlements | `ldid -S<abs_path> <binary>` |
| подписан, всё равно 137 | Theos перезаписал подпись | брать arm64e-срез (делает `deploy.sh`) |
| подписан верно, 137 | `scp` перезаписал файл по ходу запуска | `scp` → `.tmp` → `mv` (делает `deploy.sh`) |

> [!CAUTION]
> `com.apple.private.security.storage.AppDataContainers` **ломает запуск**
> на 17.5.1. Только `platform-application` + `no-container`.

### 4.3. Logos

- `%ctor` обязателен, если в файле ≥ 2 групп (автоконструктор падает).
- `%init(Group)` — только в файле, где объявлен `%group`.
- `%end // комментарий` **не поддерживается**, только голый `%end`.
- `%orig` **нельзя** вызывать внутри блока — только в теле метода.
- `ARCHS=arm64e` для тестов: fat-бинарь подписывается некорректно.

### 4.4. SpringBoard

`%ctor` в SB выполняется **до** готовности UIKit — перебор классов
(`objc_copyClassList`) дёргает `mainScreen` и падает с
`NSInternalInconsistencyException`. В SB probe откладывается на 8 секунд.

### 4.5. Падение Preferences при входе в Wi-Fi (SIGABRT)

Симптом: заходишь в Настройки → Wi-Fi → приложение мгновенно закрывается.

Краш-лог показывает:

```
-[WFNetworkListController _updateViewControllerScanResults]_block_invoke
  -> +[NSSet setWithSet:]
  -> -[__NSPlaceholderSet initWithSet:copyItems:]
  -> NSInvalidArgumentException  ->  SIGABRT
```

**Причина:** `-networks` возвращает массив `WFNetworkScanRecord`. Система
кладёт его в `NSSet`. Если подмешать туда СВОИ объекты (`WFCNetEntry`),
`NSSet` падает на чужом классе.

> [!CAUTION]
> В хуке `-networks` **нельзя добавлять новые объекты**.
> Только фильтровать/обрезать существующие — это делает
> `WFCNetPlanFilterReal()`. Пользовательские сети показываются отдельным
> путём (свой источник списка), а не подмешиванием в системный массив.

### 4.6. Инъекция dylib на iOS 17.5.1 (roothide/ellekit) НЕ РАБОТАЕТ

Симптом: твик собирается, копируется, TweakInject видит его, plist корректен, но log пуст, и хуки не срабатывают ни в Preferences, ни в SpringBoard.

> [!CAUTION]
> **ПРИЧИНА 1: -Wl,-undefined,dynamic_lookup**
> На arm64e (iOS 17+) этот флаг **ломает PAC-сигнатуры** (Pointer Authentication). dyld или ellekit молча отбраковывают такой dylib при загрузке. Уберите его, даже если не хватает символов.

**ПРИЧИНА 2: Отсутствие __mod_init_func**
Линкер ld64 по умолчанию удаляет конструкторы (%ctor), если на них нет ссылок.
**Решение:** -Wl,-no_dead_strip_inits_and_terms + нестатический C-конструктор.

**ПРИЧИНА 3: Зависимость от CydiaSubstrate.framework**
Logos по умолчанию линкует фреймворк. В ellekit его нет (есть только /usr/lib/libsubstrate.dylib).
**Решение:** -Wl,-no_fixup_chains (для возврата старых форматов секций, понятных инжектору).

### 4.7. Сборка

- `$THEOS_PACKAGE_SCHEME=roothide` ломает Theos (схемы нет) → `rootless`.
- `-DDEBUG` уже приходит от Theos → не дублировать.
- Xcode 27 SDK не собирает armv7; деплой-таргет — iOS 14.0 (`TARGET=iphone:clang:latest:14.0`).
- `CNCopyCurrentNetworkInfo` нет в `.tbd` → `-Wl,-undefined,dynamic_lookup`.

---

## 5. Быстрый старт

```bash
export THEOS=~/theos
cd ios

./Scripts/deploy.sh test     # сборка + подпись + тесты  → 94/94
./Scripts/deploy.sh          # собрать и установить твик
./Scripts/deploy.sh logs     # хвост лога
./Scripts/deploy.sh diag     # [DIAG] / GUARD / MIRROR_MISMATCH / NETPLAN

./Scripts/cfg.sh show        # конфиг в обоих корнях
./Scripts/cfg.sh push cfg.json
./Scripts/cfg.sh set currentSSID=Cafe_WiFi spoofCurrent=true enabled=true
```

Требуется `iproxy 2222 22` и SSH-алиас `iphone`.

---

## 6. Статус

| # | Слой | Статус |
|---|---|---|
| 1 | Каркас, конфиг, зеркало, guard | ✅ 94/94 тестов |
| 2 | Клиент (Preferences SSID/BSSID) | ✅ работает |
| 3 | SpringBoard (шторка) | ✅ работает |
| 4 | Control Center | ⚠️ хуки стоят; срабатывание проверяется при открытии CC |
| 5 | Список сетей, потолок 20 | ✅ работает (`0 -> 3`) |
| 6 | Защитный слой NEHotspot | ✅ хуки стоят |
| 7 | Системный слой (`wifid`) | ⬜ default OFF |
| 8 | Эмуляция вышек | ⬜ |
| 9 | Гео/провайдеры (WiGLE/OpenCelliD) | ⬜ |
| 10 | UI-приложение на SpringBoard | ⬜ |

### Что осталось проверить вручную

- **Control Center**: свайп из правого верхнего угла → плитка Wi-Fi.
  В логе должно появиться `STWifiStatusDomainData.ssid real="ExampleHomeWiFi"`.
  Без тач-инъекции по USB открыть CC программно нельзя.
- **Защитный слой**: нужен тестовый клиент с `NEHotspotConfiguration`.
