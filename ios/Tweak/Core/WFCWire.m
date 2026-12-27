//
//  WFCWire.m
//

#import "WFCWire.h"
#import "WFCConfigStore.h"
#import "WFCGuard.h"
#import "WFCLog.h"

BOOL WFCWireIsActive(void) {
    if (WFCGuardIsLatched()) return NO;
    WFCConfig *c = WFCConfigCurrent();
    return c.enabled && c.spoofCurrent;
}

BOOL WFCShouldHideRealNetworks(void) {
    if (WFCGuardIsLatched()) return NO;
    WFCConfig *c = WFCConfigCurrent();
    return c.enabled && c.hideRealNetworks;
}

void WFCWireRefreshIfNeeded(void) {
    (void)WFCConfigCurrent();      // проверяет mtime и перечитывает при изменении
}

static void WFCDiagLeak(NSString *origin, NSString *real, NSString *fake) {
    if (WFCLogDiagnostic()) {
        WFCLogLevel(0, @"WIRE", @"[DIAG] %@ real=\"%@\" => \"%@\"",
                    origin ?: @"?", real ?: @"(nil)", fake ?: @"(nil)");
    }
}

NSString *_Nullable WFCWireSSID(NSString *_Nullable realValue, NSString *origin) {
    if (WFCGuardIsLatched()) return nil;
    WFCConfig *c = WFCConfigCurrent();
    if (!c.enabled || !c.spoofCurrent) return nil;
    if (c.currentSSID.length == 0)   return nil;

    // Если реальный SSID пуст — iOS обычно скрывает строку.
    // Мы всё равно отдаём подмену: экран "Wi-Fi" должен показать фейк.
    WFCDiagLeak(origin, realValue, c.currentSSID);
    return c.currentSSID;
}

NSString *_Nullable WFCWireBSSID(NSString *_Nullable realValue, NSString *origin) {
    if (WFCGuardIsLatched()) return nil;
    WFCConfig *c = WFCConfigCurrent();
    if (!c.enabled || !c.spoofCurrent) return nil;
    if (c.currentBSSID.length == 0) return nil;

    WFCDiagLeak(origin, realValue, c.currentBSSID);
    return c.currentBSSID;
}

static NSData *_Nullable WFCBSSIDStringToData(NSString *bssid) {
    if (bssid.length != 17) return nil;
    unsigned int bytes[6] = {0};
    int n = sscanf(bssid.UTF8String, "%2X:%2X:%2X:%2X:%2X:%2X",
                   &bytes[0], &bytes[1], &bytes[2], &bytes[3], &bytes[4], &bytes[5]);
    if (n != 6) return nil;
    uint8_t buf[6] = {(uint8_t)bytes[0], (uint8_t)bytes[1], (uint8_t)bytes[2],
                      (uint8_t)bytes[3], (uint8_t)bytes[4], (uint8_t)bytes[5]};
    return [NSData dataWithBytes:buf length:6];
}

NSData *_Nullable WFCWireBSSIDData(NSData *_Nullable realValue, NSString *origin) {
    if (WFCGuardIsLatched()) return nil;
    WFCConfig *c = WFCConfigCurrent();
    if (!c.enabled || !c.spoofCurrent || c.currentBSSID.length == 0) return nil;

    NSData *fake = WFCBSSIDStringToData(c.currentBSSID);
    if (!fake) {
        WFCLogWarn(@"BSSID_INVALID %@", c.currentBSSID);
        return nil;
    }
    if (WFCLogDiagnostic()) {
        WFCLogLevel(0, @"WIRE", @"[DIAG] %@ realData(%luB) => %@",
                    origin ?: @"?", (unsigned long)realValue.length, c.currentBSSID);
    }
    return fake;
}

NSDictionary *_Nullable WFCWireCNInfo(NSDictionary *_Nullable realInfo, NSString *origin) {
    if (WFCGuardIsLatched()) return nil;
    WFCConfig *c = WFCConfigCurrent();
    if (!c.enabled || !c.spoofCurrent) return nil;

    // БАГ2: НИКОГДА не мутируем original. Строим новый immutable dict.
    NSMutableDictionary *dst = [NSMutableDictionary dictionary];

    // копируем ВСЕ ключи исходника (это могут быть CFStringRef-ключи)
    if ([realInfo isKindOfClass:[NSDictionary class]]) {
        for (id k in realInfo) {
            id v = realInfo[k];
            if (k && v) dst[[k copy]] = [v copy];
        }
    }

    // ключи CaptiveNetwork: SSID, BSSID, SSIDDATA
    if (c.currentSSID.length) {
        dst[@"SSID"] = [c.currentSSID copy];
        dst[@"SSIDDATA"] = [c.currentSSID dataUsingEncoding:NSUTF8StringEncoding];
    }
    if (c.currentBSSID.length) {
        dst[@"BSSID"] = [c.currentBSSID copy];
    }

    WFCDiagLeak(origin, realInfo[@"SSID"], c.currentSSID);
    return [dst copy];
}

id _Nullable WFCWireNetworkObject(id _Nullable realObj, NSString *origin) {
    if (WFCGuardIsLatched()) return nil;
    WFCConfig *c = WFCConfigCurrent();
    if (!c.enabled || !c.spoofCurrent) return nil;
    if (!realObj) return nil;

    // Словарь: копируем, подменяем ssid/bssid
    if ([realObj isKindOfClass:[NSDictionary class]]) {
        NSMutableDictionary *m = [realObj mutableCopy];
        if (c.currentSSID.length && m[@"ssid"]) m[@"ssid"] = c.currentSSID;
        if (c.currentBSSID.length && m[@"bssid"]) m[@"bssid"] = c.currentBSSID;
        WFCDiagLeak(origin, realObj[@"ssid"], c.currentSSID);
        return [m copy];
    }
    return nil;
}
