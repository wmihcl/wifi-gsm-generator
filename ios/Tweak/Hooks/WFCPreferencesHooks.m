#line 1 "Hooks/WFCPreferencesHooks.xm"




#import <Foundation/Foundation.h>
#import "../Core/WFCWire.h"
#import "../Core/WFCGuard.h"
#import "../Core/WFCLog.h"
#import <dlfcn.h>






#include <substrate.h>
#if defined(__clang__)
#if __has_feature(objc_arc)
#define _LOGOS_SELF_TYPE_NORMAL __unsafe_unretained
#define _LOGOS_SELF_TYPE_INIT __attribute__((ns_consumed))
#define _LOGOS_SELF_CONST const
#define _LOGOS_RETURN_RETAINED __attribute__((ns_returns_retained))
#else
#define _LOGOS_SELF_TYPE_NORMAL
#define _LOGOS_SELF_TYPE_INIT
#define _LOGOS_SELF_CONST
#define _LOGOS_RETURN_RETAINED
#endif
#else
#define _LOGOS_SELF_TYPE_NORMAL
#define _LOGOS_SELF_TYPE_INIT
#define _LOGOS_SELF_CONST
#define _LOGOS_RETURN_RETAINED
#endif

__asm__(".linker_option \"-framework\", \"CydiaSubstrate\"");

@class WFInterface; @class WFNetworkListController; @class WFNetworkScanRecord; @class WFCurrentNetworkScanRecord; @class WFNetworkProfile; @class WFSettingsController; 


#line 15 "Hooks/WFCPreferencesHooks.xm"
static NSString * (*_logos_orig$WFCPreferencesHooks$WFNetworkScanRecord$ssid)(_LOGOS_SELF_TYPE_NORMAL WFNetworkScanRecord* _LOGOS_SELF_CONST, SEL); static NSString * _logos_method$WFCPreferencesHooks$WFNetworkScanRecord$ssid(_LOGOS_SELF_TYPE_NORMAL WFNetworkScanRecord* _LOGOS_SELF_CONST, SEL); static NSString * (*_logos_orig$WFCPreferencesHooks$WFNetworkScanRecord$bssid)(_LOGOS_SELF_TYPE_NORMAL WFNetworkScanRecord* _LOGOS_SELF_CONST, SEL); static NSString * _logos_method$WFCPreferencesHooks$WFNetworkScanRecord$bssid(_LOGOS_SELF_TYPE_NORMAL WFNetworkScanRecord* _LOGOS_SELF_CONST, SEL); static NSString * (*_logos_orig$WFCPreferencesHooks$WFNetworkScanRecord$networkName)(_LOGOS_SELF_TYPE_NORMAL WFNetworkScanRecord* _LOGOS_SELF_CONST, SEL); static NSString * _logos_method$WFCPreferencesHooks$WFNetworkScanRecord$networkName(_LOGOS_SELF_TYPE_NORMAL WFNetworkScanRecord* _LOGOS_SELF_CONST, SEL); static NSString * (*_logos_orig$WFCPreferencesHooks$WFCurrentNetworkScanRecord$ssid)(_LOGOS_SELF_TYPE_NORMAL WFCurrentNetworkScanRecord* _LOGOS_SELF_CONST, SEL); static NSString * _logos_method$WFCPreferencesHooks$WFCurrentNetworkScanRecord$ssid(_LOGOS_SELF_TYPE_NORMAL WFCurrentNetworkScanRecord* _LOGOS_SELF_CONST, SEL); static NSString * (*_logos_orig$WFCPreferencesHooks$WFCurrentNetworkScanRecord$bssid)(_LOGOS_SELF_TYPE_NORMAL WFCurrentNetworkScanRecord* _LOGOS_SELF_CONST, SEL); static NSString * _logos_method$WFCPreferencesHooks$WFCurrentNetworkScanRecord$bssid(_LOGOS_SELF_TYPE_NORMAL WFCurrentNetworkScanRecord* _LOGOS_SELF_CONST, SEL); static NSString * (*_logos_orig$WFCPreferencesHooks$WFCurrentNetworkScanRecord$networkName)(_LOGOS_SELF_TYPE_NORMAL WFCurrentNetworkScanRecord* _LOGOS_SELF_CONST, SEL); static NSString * _logos_method$WFCPreferencesHooks$WFCurrentNetworkScanRecord$networkName(_LOGOS_SELF_TYPE_NORMAL WFCurrentNetworkScanRecord* _LOGOS_SELF_CONST, SEL); static NSString * (*_logos_orig$WFCPreferencesHooks$WFNetworkProfile$ssid)(_LOGOS_SELF_TYPE_NORMAL WFNetworkProfile* _LOGOS_SELF_CONST, SEL); static NSString * _logos_method$WFCPreferencesHooks$WFNetworkProfile$ssid(_LOGOS_SELF_TYPE_NORMAL WFNetworkProfile* _LOGOS_SELF_CONST, SEL); static NSString * (*_logos_orig$WFCPreferencesHooks$WFInterface$ssid)(_LOGOS_SELF_TYPE_NORMAL WFInterface* _LOGOS_SELF_CONST, SEL); static NSString * _logos_method$WFCPreferencesHooks$WFInterface$ssid(_LOGOS_SELF_TYPE_NORMAL WFInterface* _LOGOS_SELF_CONST, SEL); static NSString * (*_logos_orig$WFCPreferencesHooks$WFInterface$currentSSID)(_LOGOS_SELF_TYPE_NORMAL WFInterface* _LOGOS_SELF_CONST, SEL); static NSString * _logos_method$WFCPreferencesHooks$WFInterface$currentSSID(_LOGOS_SELF_TYPE_NORMAL WFInterface* _LOGOS_SELF_CONST, SEL); static NSString * (*_logos_orig$WFCPreferencesHooks$WFInterface$bssid)(_LOGOS_SELF_TYPE_NORMAL WFInterface* _LOGOS_SELF_CONST, SEL); static NSString * _logos_method$WFCPreferencesHooks$WFInterface$bssid(_LOGOS_SELF_TYPE_NORMAL WFInterface* _LOGOS_SELF_CONST, SEL); static NSString * (*_logos_orig$WFCPreferencesHooks$WFNetworkListController$currentNetworkName)(_LOGOS_SELF_TYPE_NORMAL WFNetworkListController* _LOGOS_SELF_CONST, SEL); static NSString * _logos_method$WFCPreferencesHooks$WFNetworkListController$currentNetworkName(_LOGOS_SELF_TYPE_NORMAL WFNetworkListController* _LOGOS_SELF_CONST, SEL); static NSString * (*_logos_orig$WFCPreferencesHooks$WFSettingsController$currentNetworkName)(_LOGOS_SELF_TYPE_NORMAL WFSettingsController* _LOGOS_SELF_CONST, SEL); static NSString * _logos_method$WFCPreferencesHooks$WFSettingsController$currentNetworkName(_LOGOS_SELF_TYPE_NORMAL WFSettingsController* _LOGOS_SELF_CONST, SEL); 


static NSString * _logos_method$WFCPreferencesHooks$WFNetworkScanRecord$ssid(_LOGOS_SELF_TYPE_NORMAL WFNetworkScanRecord* _LOGOS_SELF_CONST __unused self, SEL __unused _cmd) {
    NSString *real = _logos_orig$WFCPreferencesHooks$WFNetworkScanRecord$ssid(self, _cmd);
    id r = WFCGuardRun(@"WFNetworkScanRecord.ssid",
                       ^id{ return WFCWireSSID(real, @"WFNetworkScanRecord.ssid"); });
    return (NSString *)r ?: real;
}
static NSString * _logos_method$WFCPreferencesHooks$WFNetworkScanRecord$bssid(_LOGOS_SELF_TYPE_NORMAL WFNetworkScanRecord* _LOGOS_SELF_CONST __unused self, SEL __unused _cmd) {
    NSString *real = _logos_orig$WFCPreferencesHooks$WFNetworkScanRecord$bssid(self, _cmd);
    id r = WFCGuardRun(@"WFNetworkScanRecord.bssid",
                       ^id{ return WFCWireBSSID(real, @"WFNetworkScanRecord.bssid"); });
    return (NSString *)r ?: real;
}
static NSString * _logos_method$WFCPreferencesHooks$WFNetworkScanRecord$networkName(_LOGOS_SELF_TYPE_NORMAL WFNetworkScanRecord* _LOGOS_SELF_CONST __unused self, SEL __unused _cmd) {
    NSString *real = _logos_orig$WFCPreferencesHooks$WFNetworkScanRecord$networkName(self, _cmd);
    id r = WFCGuardRun(@"WFNetworkScanRecord.networkName",
                       ^id{ return WFCWireSSID(real, @"WFNetworkScanRecord.networkName"); });
    return (NSString *)r ?: real;
}



static NSString * _logos_method$WFCPreferencesHooks$WFCurrentNetworkScanRecord$ssid(_LOGOS_SELF_TYPE_NORMAL WFCurrentNetworkScanRecord* _LOGOS_SELF_CONST __unused self, SEL __unused _cmd) {
    NSString *real = _logos_orig$WFCPreferencesHooks$WFCurrentNetworkScanRecord$ssid(self, _cmd);
    id r = WFCGuardRun(@"WFCurrentNetworkScanRecord.ssid",
                       ^id{ return WFCWireSSID(real, @"WFCurrentNetworkScanRecord.ssid"); });
    return (NSString *)r ?: real;
}
static NSString * _logos_method$WFCPreferencesHooks$WFCurrentNetworkScanRecord$bssid(_LOGOS_SELF_TYPE_NORMAL WFCurrentNetworkScanRecord* _LOGOS_SELF_CONST __unused self, SEL __unused _cmd) {
    NSString *real = _logos_orig$WFCPreferencesHooks$WFCurrentNetworkScanRecord$bssid(self, _cmd);
    id r = WFCGuardRun(@"WFCurrentNetworkScanRecord.bssid",
                       ^id{ return WFCWireBSSID(real, @"WFCurrentNetworkScanRecord.bssid"); });
    return (NSString *)r ?: real;
}
static NSString * _logos_method$WFCPreferencesHooks$WFCurrentNetworkScanRecord$networkName(_LOGOS_SELF_TYPE_NORMAL WFCurrentNetworkScanRecord* _LOGOS_SELF_CONST __unused self, SEL __unused _cmd) {
    NSString *real = _logos_orig$WFCPreferencesHooks$WFCurrentNetworkScanRecord$networkName(self, _cmd);
    id r = WFCGuardRun(@"WFCurrentNetworkScanRecord.networkName",
                       ^id{ return WFCWireSSID(real, @"WFCurrentNetworkScanRecord.networkName"); });
    return (NSString *)r ?: real;
}



static NSString * _logos_method$WFCPreferencesHooks$WFNetworkProfile$ssid(_LOGOS_SELF_TYPE_NORMAL WFNetworkProfile* _LOGOS_SELF_CONST __unused self, SEL __unused _cmd) {
    NSString *real = _logos_orig$WFCPreferencesHooks$WFNetworkProfile$ssid(self, _cmd);
    id r = WFCGuardRun(@"WFNetworkProfile.ssid",
                       ^id{ return WFCWireSSID(real, @"WFNetworkProfile.ssid"); });
    return (NSString *)r ?: real;
}



static NSString * _logos_method$WFCPreferencesHooks$WFInterface$ssid(_LOGOS_SELF_TYPE_NORMAL WFInterface* _LOGOS_SELF_CONST __unused self, SEL __unused _cmd) {
    NSString *real = _logos_orig$WFCPreferencesHooks$WFInterface$ssid(self, _cmd);
    id r = WFCGuardRun(@"WFInterface.ssid",
                       ^id{ return WFCWireSSID(real, @"WFInterface.ssid"); });
    return (NSString *)r ?: real;
}
static NSString * _logos_method$WFCPreferencesHooks$WFInterface$currentSSID(_LOGOS_SELF_TYPE_NORMAL WFInterface* _LOGOS_SELF_CONST __unused self, SEL __unused _cmd) {
    NSString *real = _logos_orig$WFCPreferencesHooks$WFInterface$currentSSID(self, _cmd);
    id r = WFCGuardRun(@"WFInterface.currentSSID",
                       ^id{ return WFCWireSSID(real, @"WFInterface.currentSSID"); });
    return (NSString *)r ?: real;
}
static NSString * _logos_method$WFCPreferencesHooks$WFInterface$bssid(_LOGOS_SELF_TYPE_NORMAL WFInterface* _LOGOS_SELF_CONST __unused self, SEL __unused _cmd) {
    NSString *real = _logos_orig$WFCPreferencesHooks$WFInterface$bssid(self, _cmd);
    id r = WFCGuardRun(@"WFInterface.bssid",
                       ^id{ return WFCWireBSSID(real, @"WFInterface.bssid"); });
    return (NSString *)r ?: real;
}



static NSString * _logos_method$WFCPreferencesHooks$WFNetworkListController$currentNetworkName(_LOGOS_SELF_TYPE_NORMAL WFNetworkListController* _LOGOS_SELF_CONST __unused self, SEL __unused _cmd) {
    NSString *real = _logos_orig$WFCPreferencesHooks$WFNetworkListController$currentNetworkName(self, _cmd);
    id r = WFCGuardRun(@"WFNetworkListController.currentNetworkName",
                       ^id{ return WFCWireSSID(real, @"WFNetworkListController.currentNetworkName"); });
    return (NSString *)r ?: real;
}



static NSString * _logos_method$WFCPreferencesHooks$WFSettingsController$currentNetworkName(_LOGOS_SELF_TYPE_NORMAL WFSettingsController* _LOGOS_SELF_CONST __unused self, SEL __unused _cmd) {
    NSString *real = _logos_orig$WFCPreferencesHooks$WFSettingsController$currentNetworkName(self, _cmd);
    id r = WFCGuardRun(@"WFSettingsController.currentNetworkName",
                       ^id{ return WFCWireSSID(real, @"WFSettingsController.currentNetworkName"); });
    return (NSString *)r ?: real;
}


 






typedef CFDictionaryRef (*WFC_CNCopyCurrentNetworkInfoFn)(CFStringRef ifname);
static WFC_CNCopyCurrentNetworkInfoFn g_realCN = NULL;

__attribute__((unused)) static CFDictionaryRef WFC_CNCopyCurrentNetworkInfo_hook(CFStringRef ifname) {
    if (!g_realCN) return NULL;
    CFDictionaryRef real = g_realCN(ifname);

    
    
    id r = WFCGuardRun(@"CNCopyCurrentNetworkInfo", ^id{
        return WFCWireCNInfo((__bridge NSDictionary *)real, @"CNCopyCurrentNetworkInfo");
    });

    if (r) {
        if (real) CFRelease(real);
        return (CFDictionaryRef)CFBridgingRetain(r);
    }
    return real;
}




#ifdef __cplusplus
extern "C" {
#endif

void WFCInstallPreferencesHooks(void) {
    WFCGuardRunVoid(@"init.WiFiKit", ^{ {Class _logos_class$WFCPreferencesHooks$WFNetworkScanRecord = objc_getClass("WFNetworkScanRecord"); { MSHookMessageEx(_logos_class$WFCPreferencesHooks$WFNetworkScanRecord, @selector(ssid), (IMP)&_logos_method$WFCPreferencesHooks$WFNetworkScanRecord$ssid, (IMP*)&_logos_orig$WFCPreferencesHooks$WFNetworkScanRecord$ssid);}{ MSHookMessageEx(_logos_class$WFCPreferencesHooks$WFNetworkScanRecord, @selector(bssid), (IMP)&_logos_method$WFCPreferencesHooks$WFNetworkScanRecord$bssid, (IMP*)&_logos_orig$WFCPreferencesHooks$WFNetworkScanRecord$bssid);}{ MSHookMessageEx(_logos_class$WFCPreferencesHooks$WFNetworkScanRecord, @selector(networkName), (IMP)&_logos_method$WFCPreferencesHooks$WFNetworkScanRecord$networkName, (IMP*)&_logos_orig$WFCPreferencesHooks$WFNetworkScanRecord$networkName);}Class _logos_class$WFCPreferencesHooks$WFCurrentNetworkScanRecord = objc_getClass("WFCurrentNetworkScanRecord"); { MSHookMessageEx(_logos_class$WFCPreferencesHooks$WFCurrentNetworkScanRecord, @selector(ssid), (IMP)&_logos_method$WFCPreferencesHooks$WFCurrentNetworkScanRecord$ssid, (IMP*)&_logos_orig$WFCPreferencesHooks$WFCurrentNetworkScanRecord$ssid);}{ MSHookMessageEx(_logos_class$WFCPreferencesHooks$WFCurrentNetworkScanRecord, @selector(bssid), (IMP)&_logos_method$WFCPreferencesHooks$WFCurrentNetworkScanRecord$bssid, (IMP*)&_logos_orig$WFCPreferencesHooks$WFCurrentNetworkScanRecord$bssid);}{ MSHookMessageEx(_logos_class$WFCPreferencesHooks$WFCurrentNetworkScanRecord, @selector(networkName), (IMP)&_logos_method$WFCPreferencesHooks$WFCurrentNetworkScanRecord$networkName, (IMP*)&_logos_orig$WFCPreferencesHooks$WFCurrentNetworkScanRecord$networkName);}Class _logos_class$WFCPreferencesHooks$WFNetworkProfile = objc_getClass("WFNetworkProfile"); { MSHookMessageEx(_logos_class$WFCPreferencesHooks$WFNetworkProfile, @selector(ssid), (IMP)&_logos_method$WFCPreferencesHooks$WFNetworkProfile$ssid, (IMP*)&_logos_orig$WFCPreferencesHooks$WFNetworkProfile$ssid);}Class _logos_class$WFCPreferencesHooks$WFInterface = objc_getClass("WFInterface"); { MSHookMessageEx(_logos_class$WFCPreferencesHooks$WFInterface, @selector(ssid), (IMP)&_logos_method$WFCPreferencesHooks$WFInterface$ssid, (IMP*)&_logos_orig$WFCPreferencesHooks$WFInterface$ssid);}{ MSHookMessageEx(_logos_class$WFCPreferencesHooks$WFInterface, @selector(currentSSID), (IMP)&_logos_method$WFCPreferencesHooks$WFInterface$currentSSID, (IMP*)&_logos_orig$WFCPreferencesHooks$WFInterface$currentSSID);}{ MSHookMessageEx(_logos_class$WFCPreferencesHooks$WFInterface, @selector(bssid), (IMP)&_logos_method$WFCPreferencesHooks$WFInterface$bssid, (IMP*)&_logos_orig$WFCPreferencesHooks$WFInterface$bssid);}Class _logos_class$WFCPreferencesHooks$WFNetworkListController = objc_getClass("WFNetworkListController"); { MSHookMessageEx(_logos_class$WFCPreferencesHooks$WFNetworkListController, @selector(currentNetworkName), (IMP)&_logos_method$WFCPreferencesHooks$WFNetworkListController$currentNetworkName, (IMP*)&_logos_orig$WFCPreferencesHooks$WFNetworkListController$currentNetworkName);}Class _logos_class$WFCPreferencesHooks$WFSettingsController = objc_getClass("WFSettingsController"); { MSHookMessageEx(_logos_class$WFCPreferencesHooks$WFSettingsController, @selector(currentNetworkName), (IMP)&_logos_method$WFCPreferencesHooks$WFSettingsController$currentNetworkName, (IMP*)&_logos_orig$WFCPreferencesHooks$WFSettingsController$currentNetworkName);}} });
}

void WFCInstallCaptiveHooks(void) {
    WFCGuardRunVoid(@"init.Captive", ^{
        void *sym = dlsym(RTLD_DEFAULT, "CNCopyCurrentNetworkInfo");
        if (!sym) {
            void *sys = dlopen("/System/Library/Frameworks/SystemConfiguration.framework/SystemConfiguration", RTLD_NOW);
            if (sys) sym = dlsym(sys, "CNCopyCurrentNetworkInfo");
        }
        if (!sym) {
            WFCLogWarn(@"CaptiveNetwork: CNCopyCurrentNetworkInfo symbol not found");
            return;
        }
        MSHookFunction(sym, (void *)WFC_CNCopyCurrentNetworkInfo_hook, (void **)&g_realCN);
        WFCLog(@"HOOK CNCopyCurrentNetworkInfo @ %p", sym);
    });
}

#ifdef __cplusplus
}
#endif
