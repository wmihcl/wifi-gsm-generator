//
//  WFCNetworkGuardHooks.xm
//  ЗАЩИТНЫЙ СЛОЙ (БАГ2): снимаем подмену «внутрь» для сетевых запросов.
//
//  ХУКАЕМ ТОЛЬКО ТО, ГДЕ SSID УХОДИТ ПАРАМЕТРОМ:
//    NEHotspotConfiguration
//      - initWithSSID:
//      - initWithSSID:passphrase:
//      - initWithSSID:passphrase:isWEP:
//
//  Если приложение передаёт наш ФЕЙК (полученный из getSSID), система
//  его не найдёт и вернёт ошибку → приложение падает. Подменяем обратно
//  на РЕАЛЬНЫЙ SSID: система находит сеть, приложение счастливо.
//
//  ВАЖНО ПРО %orig:
//   %orig НЕЛЬЗЯ вызывать внутри блока-лямбды (макрос разворачивается
//   в _logos_orig... и требует переменных из области видимости метода).
//   Поэтому все хуки — прямая схема + WFCGuardRunVoid вокруг логики,
//   а %orig вызывается ВНЕ блока.
//
//  Слой активен только при включённом WFCLayerGuard — по умолчанию его
//  нет в маске, и хуки просто передают параметры как есть.
//

#import <Foundation/Foundation.h>
#import "../Core/WFCNetworkGuard.h"
#import "../Core/WFCGuard.h"
#import "../Core/WFCLog.h"

%group WFCNetworkGuardHooks

// ---- NEHotspotConfiguration -------------------------------------------------
%hook NEHotspotConfiguration
- (instancetype)initWithSSID:(NSString *)ssid {
    __block NSString *fixed = ssid;
    WFCGuardRunVoid(@"NEHotspotConfiguration.initWithSSID", ^{
        fixed = WFCNetworkGuardFixSSIDParam(ssid, @"NEHotspotConfiguration.initWithSSID");
    });
    return %orig(fixed);
}

- (instancetype)initWithSSID:(NSString *)ssid
                  passphrase:(NSString *)passphrase
                       isWEP:(BOOL)isWEP {
    __block NSString *fixed = ssid;
    WFCGuardRunVoid(@"NEHotspotConfiguration.isWEP", ^{
        fixed = WFCNetworkGuardFixSSIDParam(ssid, @"NEHotspotConfiguration(ssid:passphrase:isWEP:)");
    });
    return %orig(fixed, passphrase, isWEP);
}

- (instancetype)initWithSSID:(NSString *)ssid
                  passphrase:(NSString *)passphrase {
    __block NSString *fixed = ssid;
    WFCGuardRunVoid(@"NEHotspotConfiguration.passphrase", ^{
        fixed = WFCNetworkGuardFixSSIDParam(ssid, @"NEHotspotConfiguration(ssid:passphrase:)");
    });
    return %orig(fixed, passphrase);
}
%end

%end // WFCNetworkGuardHooks

#ifdef __cplusplus
extern "C" {
#endif

void WFCInstallNetworkGuardHooks(void) {
    WFCGuardRunVoid(@"init.NetworkGuard", ^{ %init(WFCNetworkGuardHooks); });
}

#ifdef __cplusplus
}
#endif

// Logos требует явный конструктор при нескольких группах в файле.
%ctor {
    (void)0;
}
