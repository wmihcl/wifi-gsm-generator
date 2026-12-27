//
//  WFCModernHooks.m
//
//  Version-agnostic layer for iOS 15 … 26.
//
//  Apple keeps renaming / re-homing the Wi-Fi classes between releases
//  (WiFiKit → WiFiKitUI, CoreWiFi, NetworkExtension …). Instead of pinning
//  an exact class list, this scans the loaded ObjC classes at install time
//  and hooks any `ssid` / `SSID` / `bssid` / `BSSID` / `networkName` /
//  `currentSSID` string getter on classes that look like Wi-Fi objects
//  (WF*, CWF*, NEHotspotNetwork). New class names on new iOS versions are
//  picked up automatically, old ones keep working.
//
//  Also hooks NEHotspotNetwork (the modern replacement of
//  CNCopyCurrentNetworkInfo for third-party apps since iOS 14).
//

#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <string.h>
#include <stdlib.h>

#import "../Core/WFCWire.h"
#import "../Core/WFCGuard.h"
#import "../Core/WFCLog.h"
#import "../Core/WFCConfigStore.h"

#ifdef __cplusplus
extern "C" {
#endif
void WFCInstallModernHooks(void);
#ifdef __cplusplus
}
#endif

static NSMutableSet<NSString *> *gHooked;   // "Class|sel"

static BOOL WFCLooksLikeWiFiClass(const char *name) {
    if (!name) return NO;
    if (strncmp(name, "WF", 2) == 0) return YES;
    if (strncmp(name, "CWF", 3) == 0) return YES;
    if (strstr(name, "WiFi") || strstr(name, "Wifi")) return YES;
    if (strstr(name, "NetworkScanRecord") || strstr(name, "NetworkProfile")) return YES;
    return NO;
}

static BOOL WFCIsStringGetter(Class cls, SEL sel) {
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return NO;
    if (method_getNumberOfArguments(m) != 2) return NO;
    char ret[32] = {0};
    method_getReturnType(m, ret, sizeof(ret));
    return ret[0] == '@';
}

/// Hook one string getter with the WFCWire replacement (keeps the previous
/// implementation as orig, so it chains with the Logos hooks from
/// WFCPreferencesHooks.m without changing behaviour).
static void WFCHookGetter(Class cls, SEL sel, NSString *origin, BOOL isBSSID) {
    if (!cls || !sel) return;
    NSString *key = [NSString stringWithFormat:@"%s|%s", class_getName(cls), sel_getName(sel)];
    if ([gHooked containsObject:key]) return;
    if (!WFCIsStringGetter(cls, sel)) return;

    Method m = class_getInstanceMethod(cls, sel);
    IMP origImp = method_getImplementation(m);
    const char *types = method_getTypeEncoding(m);

    id (^body)(id) = ^id(id me) {
        NSString *real = ((NSString *(*)(id, SEL))origImp)(me, sel);
        id r = WFCGuardRun(origin, ^id{
            return isBSSID ? WFCWireBSSID(real, origin) : WFCWireSSID(real, origin);
        });
        return (NSString *)r ?: real;
    };

    method_setImplementation(m, imp_implementationWithBlock(body));
    (void)types;
    [gHooked addObject:key];
    WFCLog(@"MODERN_HOOK %@", key);
}

void WFCInstallModernHooks(void) {
    @autoreleasepool {
        if (!gHooked) gHooked = [NSMutableSet set];

        // --- NEHotspotNetwork: modern API used by third-party apps (iOS 14+) ---
        Class ne = objc_getClass("NEHotspotNetwork");
        if (ne) {
            WFCHookGetter(ne, @selector(SSID),  @"NEHotspotNetwork.SSID",  NO);
            WFCHookGetter(ne, @selector(BSSID), @"NEHotspotNetwork.BSSID", YES);
        }

        // --- dynamic scan: every WF*/CWF* class that exposes a Wi-Fi string getter ---
        int count = objc_getClassList(NULL, 0);
        if (count <= 0) return;
        Class *classes = (Class *)malloc(sizeof(Class) * (size_t)count);
        if (!classes) return;
        count = objc_getClassList(classes, count);

        SEL sels[6] = {
            @selector(ssid), @selector(SSID),
            @selector(bssid), @selector(BSSID),
            @selector(networkName), @selector(currentSSID),
        };
        NSUInteger hooked = 0;

        for (int i = 0; i < count; i++) {
            Class c = classes[i];
            const char *name = class_getName(c);
            if (!WFCLooksLikeWiFiClass(name)) continue;
            for (int s = 0; s < 6; s++) {
                SEL sel = sels[s];
                if (!class_getInstanceMethod(c, sel)) continue;
                BOOL isBSSID = (sel == @selector(bssid) || sel == @selector(BSSID));
                WFCHookGetter(c, sel, [NSString stringWithFormat:@"dyn.%s.%s", name, sel_getName(sel)], isBSSID);
                hooked++;
            }
        }
        free(classes);
        WFCLog(@"MODERN_DONE hooked=%lu classes=%d", (unsigned long)hooked, count);
    }
}
