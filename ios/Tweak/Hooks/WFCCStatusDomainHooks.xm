//
//  WFCCStatusDomainHooks.xm
//  Слой «Control Center» — перехват системного домена состояния Wi-Fi.
//
//  ПОЧЕМУ ИМЕННО ТАК:
//   В iOS 17 у Control Center нет публичного «SSID»-API: бандл
//   ConnectivityModule.bundle рисует плитку из СИСТЕМНОГО ДОМЕНА состояния
//   (StatusKit): класс STWifiStatusDomainData с полями SSID/wifiName.
//   Тот же домен читают модули ControlCenterUI* и шторка.
//
//   Перехватываем СВОЙСТВА ДОМЕНА, а не UI-классы CC: набор UI-классов
//   меняется между прошивками, домен состояния — стабилен.
//
//  Всё через WFCGuardRun (fail-safe) и без мутаций системных объектов.
//

#import <Foundation/Foundation.h>
#import "../Core/WFCWire.h"
#import "../Core/WFCGuard.h"
#import "../Core/WFCLog.h"

// ---------------------------------------------------------------------------
//  STWifiStatusDomainData — «слово» состояния Wi-Fi (StatusKit).
//  Свойства могут отсутствовать в конкретной версии прошивки — Logos
//  ставит хуки только на реально существующие методы.
// ---------------------------------------------------------------------------

%group WFCStatusDomainHooks

%hook STWifiStatusDomainData
- (NSString *)ssid {
    NSString *real = %orig;
    id r = WFCGuardRun(@"STWifiStatusDomainData.ssid",
                       ^id{ return WFCWireSSID(real, @"STWifiStatusDomainData.ssid"); });
    return (NSString *)r ?: real;
}
- (NSString *)wifiName {
    NSString *real = %orig;
    id r = WFCGuardRun(@"STWifiStatusDomainData.wifiName",
                       ^id{ return WFCWireSSID(real, @"STWifiStatusDomainData.wifiName"); });
    return (NSString *)r ?: real;
}
- (NSString *)SSID {
    NSString *real = %orig;
    id r = WFCGuardRun(@"STWifiStatusDomainData.SSID",
                       ^id{ return WFCWireSSID(real, @"STWifiStatusDomainData.SSID"); });
    return (NSString *)r ?: real;
}
- (NSString *)bssid {
    NSString *real = %orig;
    id r = WFCGuardRun(@"STWifiStatusDomainData.bssid",
                       ^id{ return WFCWireBSSID(real, @"STWifiStatusDomainData.bssid"); });
    return (NSString *)r ?: real;
}
%end

// ---------------------------------------------------------------------------
//  Плитка Connectivity в Control Center.
// ---------------------------------------------------------------------------

%hook CCUIConnectivityManager
- (NSString *)wifiName {
    NSString *real = %orig;
    id r = WFCGuardRun(@"CCUIConnectivityManager.wifiName",
                       ^id{ return WFCWireSSID(real, @"CCUIConnectivityManager.wifiName"); });
    return (NSString *)r ?: real;
}
%end

%end // WFCStatusDomainHooks

// ---------------------------------------------------------------------------
//  Экспорт установки: %init должен находиться в файле с %group
//  (ограничение Logos, см. WFCPreferencesHooks.xm).
// ---------------------------------------------------------------------------
#ifdef __cplusplus
extern "C" {
#endif

void WFCInstallStatusDomainHooks(void) {
    WFCGuardRunVoid(@"init.StatusDomain", ^{ %init(WFCStatusDomainHooks); });
}

#ifdef __cplusplus
}
#endif

// Logos требует явный конструктор при нескольких группах в файле.
%ctor {
    (void)0;
}
