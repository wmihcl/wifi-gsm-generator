//
//  WFCProbe.m
//  Диагностика: карта классов + разведка структуры WFNetworkScanRecord.
//
//  Нужна, чтобы создавать НАСТОЯЩИЕ объекты WFNetworkScanRecord для
//  «своих» сетей (а не подмешивать WFCNetEntry — см. README 4.5).
//

#import "../Core/WFCLog.h"
#import <objc/runtime.h>
#import <dlfcn.h>

// forward: используется в WFCProbeDumpEnvironment и определяется ниже
#ifdef __cplusplus
extern "C"
#endif
void WFCProbeDumpStorageOf(const char *className);

static int g_bugCount = 0;
#define WFC_MAX_BUGS 512

// ------------------------------------------------------------------ карта

#ifdef __cplusplus
extern "C"
#endif
void WFCProbeDumpEnvironment(void) {
    const char *names[] = {
        "WFNetworkScanRecord", "WFCurrentNetworkScanRecord", "WFNetworkProfile",
        "WFInterface", "WFNetworkListController", "WFSettingsController",
        "STWifiStatusDomainData", "CCUIConnectivityManager",
        "PSSpecifier", "PSListController",
        "CWInterface", "CWWiFiClient",
        NULL
    };
    NSMutableArray *present = [NSMutableArray array];
    for (int i = 0; names[i]; i++)
        if (objc_getClass(names[i])) [present addObject:@(names[i])];
    WFCLog(@"PROBE classes_present=%@", present);

    NSMutableArray *impls = [NSMutableArray array];
    unsigned int n = 0;
    Class *all = objc_copyClassList(&n);
    if (all) {
        const char *sels[] = {"ssid", "bssid", "networkName", "wifiName", NULL};
        for (unsigned int i = 0; i < n && impls.count < 120; i++) {
            for (int s = 0; sels[s]; s++) {
                if (class_getInstanceMethod(all[i], sel_registerName(sels[s]))) {
                    const char *nm = class_getName(all[i]);
                    if (nm) [impls addObject:@(nm)];
                    break;
                }
            }
        }
        free(all);
    }
    WFCLog(@"PROBE ssid_impls=%@", impls);

    const char *syms[] = {
        "CNCopyCurrentNetworkInfo", "CNCopySupportedInterfaces", NULL
    };
    NSMutableArray *found = [NSMutableArray array];
    for (int i = 0; syms[i]; i++)
        if (dlsym(RTLD_DEFAULT, syms[i])) [found addObject:@(syms[i])];
    WFCLog(@"PROBE symbols=%@", found);

    WFCProbeDumpStorageOf("WFNetworkScanRecord");
}

// ------------------------------------------------------------------ разведка

#ifdef __cplusplus
extern "C"
#endif
void WFCProbeDumpStorageOf(const char *className) {
    Class c = objc_getClass(className);
    if (!c) {
        WFCLog(@"PROBE %s: НЕТ КЛАССА", className);
        return;
    }

    // --- свойства
    NSMutableArray *props = [NSMutableArray array];
    unsigned int pc = 0;
    objc_property_t *plist = class_copyPropertyList(c, &pc);
    for (unsigned int i = 0; i < pc; i++) {
        const char *nm = property_getName(plist[i]);
        const char *at = property_getAttributes(plist[i]);
        if (nm) [props addObject:[NSString stringWithFormat:@"%s(%s)", nm, at ?: "?"]];
    }
    free(plist);
    WFCLog(@"PROBE %s props(%u)=%@", className, pc, props);

    // --- ivars
    NSMutableArray *ivars = [NSMutableArray array];
    unsigned int ic = 0;
    Ivar *ilist = class_copyIvarList(c, &ic);
    for (unsigned int i = 0; i < ic; i++) {
        const char *nm = ivar_getName(ilist[i]);
        const char *tp = ivar_getTypeEncoding(ilist[i]);
        if (nm) [ivars addObject:[NSString stringWithFormat:@"%s:%s", nm, tp ?: "?"]];
    }
    free(ilist);
    WFCLog(@"PROBE %s ivars(%u)=%@", className, ic, ivars);

    // --- методы init / set*
    NSMutableArray *inits = [NSMutableArray array];
    unsigned int mc = 0;
    Method *mlist = class_copyMethodList(c, &mc);
    for (unsigned int i = 0; i < mc; i++) {
        const char *nm = sel_getName(method_getName(mlist[i]));
        if (nm && (!strncmp(nm, "init", 4) || !strncmp(nm, "set", 3))) {
            [inits addObject:@(nm)];
        }
    }
    free(mlist);
    WFCLog(@"PROBE %s init/set(%u)=%@", className, mc, inits);

    // --- superclass chain
    NSMutableArray *chain = [NSMutableArray array];
    for (Class s = class_getSuperclass(c); s && chain.count < 8; s = class_getSuperclass(s))
        [chain addObject:@(class_getName(s))];
    WFCLog(@"PROBE %s superchain=%@", className, chain);
}

// ------------------------------------------------------------------ жучки

static void WFCPlantBugOnClass(Class c, const char *selName, BOOL verbose) {
    if (g_bugCount >= WFC_MAX_BUGS) return;
    SEL sel = sel_registerName(selName);
    Method m = class_getInstanceMethod(c, sel);
    if (!m) return;

    IMP orig = method_getImplementation(m);
    const char *cn = class_getName(c);
    if (orig == NULL) return;

    BOOL isSetter = strncmp(selName, "set", 3) == 0;
    IMP replacement;
    if (isSetter) {
        replacement = imp_implementationWithBlock(^(id self, id arg) {
            WFCLogLevel(0, @"BUG", @"[DIAG] %s.%s(%@)", cn, selName, arg);
            ((void (*)(id, SEL, id))orig)(self, sel, arg);
        });
    } else {
        replacement = imp_implementationWithBlock(^id(id self) {
            id v = ((id (*)(id, SEL))orig)(self, sel);
            WFCLogLevel(0, @"BUG", @"[DIAG] %s.%s -> \"%@\"", cn, selName, v);
            return v;
        });
    }
    method_setImplementation(m, replacement);
    g_bugCount++;
    if (verbose) WFCLog(@"BUG planted %s.%s", cn, selName);
}

#ifdef __cplusplus
extern "C"
#endif
void WFCProbePlantBug(const char *className, const char *selName) {
    Class c = objc_getClass(className);
    if (!c) { WFCLog(@"BUG skip %s (no class)", className); return; }
    WFCPlantBugOnClass(c, selName, YES);
}

#ifdef __cplusplus
extern "C"
#endif
void WFCProbePlantCommonBugs(void) {
    WFCProbePlantBug("WFInterface", "currentNetwork");
    WFCProbePlantBug("STWifiStatusDomainData", "ssid");
    WFCProbePlantBug("STWifiStatusDomainData", "wifiName");
}

// Полный перебор классов процесса с геттерами SSID (только диагностика).
#ifdef __cplusplus
extern "C"
#endif
void WFCProbePlantAllSSIDBugs(void) {
    static const char *sels[] = {
        "ssid", "SSID", "bssid", "BSSID", "networkName", "wifiName",
        "wifiSSID", "currentNetworkName", "networkSSID", NULL
    };
    unsigned int n = 0;
    Class *all = objc_copyClassList(&n);
    NSMutableArray *hooked = [NSMutableArray array];
    if (all) {
        for (unsigned int i = 0; i < n; i++) {
            Class c = all[i];
            const char *cn = class_getName(c);
            if (!cn) continue;
            BOOL interesting = (!strncmp(cn, "WF", 2) || !strncmp(cn, "CC", 2) ||
                                !strncmp(cn, "ST", 2) || !strncmp(cn, "CN", 2) ||
                                !strncmp(cn, "PS", 2) || strstr(cn, "WiFi") ||
                                strstr(cn, "Wifi"));
            if (!interesting) continue;
            for (int s = 0; sels[s]; s++) {
                if (class_getInstanceMethod(c, sel_registerName(sels[s]))) {
                    WFCPlantBugOnClass(c, sels[s], NO);
                    [hooked addObject:@(cn)];
                    break;
                }
            }
            if (g_bugCount >= WFC_MAX_BUGS) break;
        }
        free(all);
    }
    WFCLog(@"BUG all-ssid planted=%d classes=%@", g_bugCount, hooked);
}

#ifdef __cplusplus
extern "C"
#endif
void WFCProbePlantOne(const char *className, const char *selName) {
    WFCProbePlantBug(className, selName);
}
