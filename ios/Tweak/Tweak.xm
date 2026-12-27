//
//  Tweak.xm — точка входа.
//
//  Порядок работы %ctor:
//    1. Логгер + probe окружения (какие классы реально есть в процессе).
//    2. Слой 0: ВСЕГДА ставится CaptiveNetwork (CNCopyCurrentNetworkInfo) —
//       это системный C-API, он есть везде и не ломает ничего.
//    3. Слой 1 (клиентский): WiFiKit-группа ставится, если включён мастер-
//       переключатель и в процессе есть хоть один WF*-класс.
//
//  Правила безопасности:
//    * %ctor не бросает исключений наружу.
//    * Если guard уже латчил (3 исключения) — группы не ставятся.
//    * Группа ставится даже при enabled=NO для Captive, но WFCWire* внутри
//      проверяет cfg.enabled → подмены не будет, а хуки готовы к работе
//      после изменения конфига без respring (только reload Preferences).
//

#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <substrate.h>
#import <dispatch/dispatch.h>

#import "Core/WFCLog.h"
#import "Core/WFCEnv.h"
#import "Core/WFCConfigStore.h"
#import "Core/WFCGuard.h"
#import "Core/WFCWire.h"

#ifdef __cplusplus
extern "C" void WFCProbeDumpEnvironment(void);
extern "C" void WFCProbePlantCommonBugs(void);
extern "C" void WFCProbePlantAllSSIDBugs(void);
extern "C" void WFCProbeDumpStorageOf(const char *className);
#else
void WFCInstallModernHooks(void);
void WFCProbeDumpEnvironment(void);
void WFCProbePlantCommonBugs(void);
void WFCProbePlantAllSSIDBugs(void);
void WFCProbeDumpStorageOf(const char *className);
#endif

// --------------------------------------------------------------
//  Группы объявлены и заполнены в Hooks/WFCPreferencesHooks.xm
//  (Logos требует %group в том же файле, что и его тело).
//  Оттуда наружу экспортируются две C-функции установки.
// --------------------------------------------------------------
#ifdef __cplusplus
extern "C" {
#endif
void WFCInstallModernHooks(void);
void WFCInstallPreferencesHooks(void);
void WFCInstallCaptiveHooks(void);
void WFCInstallStatusDomainHooks(void);
void WFCInstallScanListHooks(void);
void WFCInstallNetworkGuardHooks(void);
#ifdef __cplusplus
}
#endif

// -------------------------------------------------------------- helper
static BOOL WFCAnyClassExists(NSArray<NSString *> *names) {
    for (NSString *n in names) {
        if (objc_getClass(n.UTF8String) != NULL) return YES;
    }
    return NO;
}

// -------------------------------------------------------------- ctor
// Явный C-конструктор: гарантирует попадание в __mod_init_func.
// В этом наборе Theos/Logos %ctor регистрировался как локальный C++
// символ (_logosLocalCtor_*) и НЕ попадал в секцию инициализаторов —
// dylib загружался, но %ctor никогда не вызывался.
// НЕ static: иначе компилятор/линкер может выкинуть конструктор,
// и он не попадёт в __mod_init_func.
void WFCBootstrap(void);

__attribute__((constructor))
static void WFCConstructorEntry(void) {
    WFCBootstrap();
}

// Держит символ «живым» для линкера: без ссылки на него
// __mod_init_func может быть выброшен.
void *WFCKeepConstructor(void) { return (void *)&WFCConstructorEntry; }

void WFCBootstrap(void) {
    @autoreleasepool {
        @try {
            WFCLogInit();

            NSString *proc = NSProcessInfo.processInfo.processName ?: @"?";
            WFCLog(@"==== TWEAK_LOADED pid=%d proc=%@ arch=%s ====",
                   getpid(), proc,
#if defined(__arm64e__)
                   "arm64e"
#else
                   "arm64"
#endif
                   );

            WFCLog(@"ENV mirror=%@ log=%@ candidates=%@",
                   WFCEnvMirrorPath(), WFCLogFilePath(), WFCEnvCandidates());

            // Карта окружения — только в диагностическом режиме.
            // ВАЖНО: в SpringBoard %ctor выполняется ДО готовности UI —
            // перебор классов там дёргает UIKit (mainScreen) и падает.
            // Поэтому в SB откладываем probe на после старта.
            if (NO && WFCConfigCurrent().diagnostic) {
                if ([proc isEqualToString:@"SpringBoard"]) {
                    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(8ull * NSEC_PER_SEC)),
                                   dispatch_get_main_queue(), ^{
                        WFCProbeDumpEnvironment();
                        WFCProbePlantCommonBugs();
                        WFCProbePlantAllSSIDBugs();
                    });
                } else {
                    WFCProbeDumpEnvironment();
                    WFCProbePlantCommonBugs();
                        WFCProbePlantAllSSIDBugs();
                }
            }

            // --- Runtime process gate: with the filter now covering every UI app
            // (Classes=UIApplication) the tweak also lands in system daemons. Only
            // UI apps, SpringBoard and Preferences may install hooks.
            NSString *bid = [NSBundle mainBundle].bundleIdentifier ?: @"";
            BOOL isSB      = [bid isEqualToString:@"com.apple.springboard"];
            BOOL isPrefs   = [bid isEqualToString:@"com.apple.Preferences"];
            BOOL isWifiApp = [bid rangeOfString:@"wifi" options:NSCaseInsensitiveSearch].location != NSNotFound;
            BOOL isUserApp = bid.length > 0 && ![bid hasPrefix:@"com.apple."];
            if (!(isSB || isPrefs || isWifiApp || isUserApp)) {
                WFCLog(@"SKIP proc=%@ bid=%@ (not a UI app)", proc, bid);
                return;
            }

            WFCConfig *cfg = WFCConfigCurrent();
            WFCLogSetDiagnostic(cfg.diagnostic);
            WFCLog(@"CONFIG %@", cfg);

            if (WFCGuardIsLatched()) {
                WFCLogErr(@"CTOR_SKIP — guard already latched");
                return;
            }

            // --- Слой «системный API» (CNCopyCurrentNetworkInfo).
            // Ставим всегда: это единственный источник для сторонних приложений.
            WFCInstallCaptiveHooks();
            WFCLog(@"GROUP_INSTALLED Captive (CNCopyCurrentNetworkInfo)");

            // --- Современный iOS (14+ … 26): NEHotspotNetwork.fetchCurrent +
            // все WF*/CWF*-классы, найденные в процессе (имена меняются между
            // версиями iOS — сканируем рантайм, а не фиксированный список).
            WFCInstallModernHooks();
            WFCLog(@"GROUP_INSTALLED Modern (NEHotspotNetwork + dynamic WF/CWF)");

            // --- Клиентский слой WiFiKit. Ставим, даже если enabled=NO:
            // WFCWire* сам проверит cfg.enabled, так что хуки «дремлют».
            if (WFCAnyClassExists(@[@"WFNetworkScanRecord",
                                    @"WFCurrentNetworkScanRecord",
                                    @"WFInterface",
                                    @"WFNetworkListController"])) {
                WFCInstallPreferencesHooks();

            // --- Слой «Control Center»: домен состояния Wi-Fi (StatusKit).
            // Ставим всегда — хуки «дремлют» при enabled=NO (WFCWire*).
            if (WFCAnyClassExists(@[@"STWifiStatusDomainData"])) WFCInstallStatusDomainHooks();
            WFCLog(@"GROUP_INSTALLED StatusDomain (CC / STWifiStatusDomainData)");

            // --- Слой «Список сетей»: потолок 0..20 + скрытие реальных.
            WFCInstallScanListHooks();
            WFCLog(@"GROUP_INSTALLED ScanList (WFNetworkListController.networks)");

            // --- Защитный слой (БАГ2): SSID как параметр сетевого запроса.
            WFCInstallNetworkGuardHooks();
            WFCLog(@"GROUP_INSTALLED NetworkGuard (NEHotspotConfiguration)");
                WFCLog(@"GROUP_INSTALLED WiFiKit (Preferences UI)");
            } else {
                WFCLog(@"GROUP_IDLE WiFiKit — в этом процессе нет WF*-классов");
            }

            WFCLog(@"CTOR_DONE enabled=%d spoofCurrent=%d ssid=%@",
                   cfg.enabled, cfg.spoofCurrent, cfg.currentSSID);
        } @catch (NSException *e) {
            WFCLogErr(@"CTOR_THROW %@: %@", e.name, e.reason);
        }
    }
}
