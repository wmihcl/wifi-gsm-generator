//
//  WFCPreferencesHooks.xm
//

#import <Foundation/Foundation.h>
#import "../Core/WFCWire.h"
#import "../Core/WFCGuard.h"
#import "../Core/WFCLog.h"
#import <dlfcn.h>

// ---------------------------------------------------------------------------
//  WiFiKit (Preferences)
// ---------------------------------------------------------------------------

%group WFCPreferencesHooks

%hook WFNetworkScanRecord
- (NSString *)ssid {
    NSString *real = %orig;
    id r = WFCGuardRun(@"WFNetworkScanRecord.ssid",
                       ^id{ return WFCWireSSID(real, @"WFNetworkScanRecord.ssid"); });
    return (NSString *)r ?: real;
}
- (NSString *)bssid {
    NSString *real = %orig;
    id r = WFCGuardRun(@"WFNetworkScanRecord.bssid",
                       ^id{ return WFCWireBSSID(real, @"WFNetworkScanRecord.bssid"); });
    return (NSString *)r ?: real;
}
- (NSString *)networkName {
    NSString *real = %orig;
    id r = WFCGuardRun(@"WFNetworkScanRecord.networkName",
                       ^id{ return WFCWireSSID(real, @"WFNetworkScanRecord.networkName"); });
    return (NSString *)r ?: real;
}
%end

%hook WFCurrentNetworkScanRecord
- (NSString *)ssid {
    NSString *real = %orig;
    id r = WFCGuardRun(@"WFCurrentNetworkScanRecord.ssid",
                       ^id{ return WFCWireSSID(real, @"WFCurrentNetworkScanRecord.ssid"); });
    return (NSString *)r ?: real;
}
- (NSString *)bssid {
    NSString *real = %orig;
    id r = WFCGuardRun(@"WFCurrentNetworkScanRecord.bssid",
                       ^id{ return WFCWireBSSID(real, @"WFCurrentNetworkScanRecord.bssid"); });
    return (NSString *)r ?: real;
}
- (NSString *)networkName {
    NSString *real = %orig;
    id r = WFCGuardRun(@"WFCurrentNetworkScanRecord.networkName",
                       ^id{ return WFCWireSSID(real, @"WFCurrentNetworkScanRecord.networkName"); });
    return (NSString *)r ?: real;
}
%end

%hook WFNetworkProfile
- (NSString *)ssid {
    NSString *real = %orig;
    id r = WFCGuardRun(@"WFNetworkProfile.ssid",
                       ^id{ return WFCWireSSID(real, @"WFNetworkProfile.ssid"); });
    return (NSString *)r ?: real;
}
%end

%hook WFInterface
- (NSString *)ssid {
    NSString *real = %orig;
    id r = WFCGuardRun(@"WFInterface.ssid",
                       ^id{ return WFCWireSSID(real, @"WFInterface.ssid"); });
    return (NSString *)r ?: real;
}
- (NSString *)currentSSID {
    NSString *real = %orig;
    id r = WFCGuardRun(@"WFInterface.currentSSID",
                       ^id{ return WFCWireSSID(real, @"WFInterface.currentSSID"); });
    return (NSString *)r ?: real;
}
- (NSString *)bssid {
    NSString *real = %orig;
    id r = WFCGuardRun(@"WFInterface.bssid",
                       ^id{ return WFCWireBSSID(real, @"WFInterface.bssid"); });
    return (NSString *)r ?: real;
}
%end

%hook WFNetworkListController
- (NSString *)currentNetworkName {
    NSString *real = %orig;
    id r = WFCGuardRun(@"WFNetworkListController.currentNetworkName",
                       ^id{ return WFCWireSSID(real, @"WFNetworkListController.currentNetworkName"); });
    return (NSString *)r ?: real;
}
%end

%hook WFSettingsController
- (NSString *)currentNetworkName {
    NSString *real = %orig;
    id r = WFCGuardRun(@"WFSettingsController.currentNetworkName",
                       ^id{ return WFCWireSSID(real, @"WFSettingsController.currentNetworkName"); });
    return (NSString *)r ?: real;
}
%end

%end // WFCPreferencesHooks

// ---------------------------------------------------------------------------
//  CaptiveNetwork (CNCopyCurrentNetworkInfo)
//  Оригинал достаём через dlsym, чтобы не линковаться статически!
// ---------------------------------------------------------------------------

typedef CFDictionaryRef (*WFC_CNCopyCurrentNetworkInfoFn)(CFStringRef ifname);
static WFC_CNCopyCurrentNetworkInfoFn g_realCN = NULL;

__attribute__((unused)) static CFDictionaryRef WFC_CNCopyCurrentNetworkInfo_hook(CFStringRef ifname) {
    if (!g_realCN) return NULL;
    CFDictionaryRef real = g_realCN(ifname);

    // ARC: нужно использовать __block для CF-типов внутри блока,
    // но WFCWireCNInfo уже возвращает CFDictionaryRef через CoreFoundation +1
    id r = WFCGuardRun(@"CNCopyCurrentNetworkInfo", ^id{
        return WFCWireCNInfo((__bridge NSDictionary *)real, @"CNCopyCurrentNetworkInfo");
    });

    if (r) {
        if (real) CFRelease(real);
        return (CFDictionaryRef)CFBridgingRetain(r);
    }
    return real;
}

// ---------------------------------------------------------------------------
// Экспорт
// ---------------------------------------------------------------------------
#ifdef __cplusplus
extern "C" {
#endif

void WFCInstallPreferencesHooks(void) {
    WFCGuardRunVoid(@"init.WiFiKit", ^{ %init(WFCPreferencesHooks); });
}

void WFCInstallCaptiveHooks(void) {
    WFCGuardRunVoid(@"init.Captive", ^{
        g_realCN = (WFC_CNCopyCurrentNetworkInfoFn)dlsym(RTLD_DEFAULT, "CNCopyCurrentNetworkInfo");
        if (!g_realCN) {
            void *sys = dlopen("/System/Library/Frameworks/SystemConfiguration.framework/SystemConfiguration", RTLD_NOW);
            if (sys) g_realCN = (WFC_CNCopyCurrentNetworkInfoFn)dlsym(sys, "CNCopyCurrentNetworkInfo");
        }
        // MSHookFunction отсутствует без libsubstrate, поэтому CaptiveNetwork пока отключён.
        // Для WiFiControl хватает подмены в WiFiKit и StatusKit.
    });
}

#ifdef __cplusplus
}
#endif
