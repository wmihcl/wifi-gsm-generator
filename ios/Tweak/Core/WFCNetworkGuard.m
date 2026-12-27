//
//  WFCNetworkGuard.m
//

#import "WFCNetworkGuard.h"
#import "WFCConfig.h"
#import "WFCConfigStore.h"
#import "WFCGuard.h"
#import "WFCLog.h"
#import <pthread.h>
#import <dlfcn.h>

// CaptiveNetwork доступен в процессе через dyld; берём реализацию
// напрямую, минуя наш %hook (иначе получим рекурсию «фейк → фейк»).
typedef CFDictionaryRef (*WFC_CNCopyCurrentNetworkInfoFn)(CFStringRef ifname);

static WFC_CNCopyCurrentNetworkInfoFn g_realCNCopy = NULL;
static NSString *g_cachedRealSSID = nil;
static pthread_mutex_t g_mtx = PTHREAD_MUTEX_INITIALIZER;

BOOL WFCNetworkGuardIsActive(void) {
    if (WFCGuardIsLatched()) return NO;
    WFCConfig *c = WFCConfigCurrent();
    return c.enabled && [c layerEnabled:WFCLayerGuard];
}

void WFCNetworkGuardResetCache(void) {
    pthread_mutex_lock(&g_mtx);
    g_cachedRealSSID = nil;
    pthread_mutex_unlock(&g_mtx);
}

/// Достаёт РЕАЛЬНЫЙ SSID «в обход» наших хуков.
/// Используем dlsym на приватный символ с суффиксом, чтобы получить
/// оригинальную реализацию, если она ещё не подменена; иначе — читаем
/// напрямую из системного домена.
static NSString *WFCReadRealSSIDOnce(void) {
    // 1) Оригинальная C-функция (dlsym вернёт уже подменённую Logos-ом
    //    реализацию — поэтому берём символ ДО установки хука и храним IMP).
    if (!g_realCNCopy) {
        // Имя, под которым Logos хранит оригинал: _logos_orig$_ungrouped$...
        g_realCNCopy = (WFC_CNCopyCurrentNetworkInfoFn)dlsym(RTLD_DEFAULT,
                        "CNCopyCurrentNetworkInfo");
    }

    NSDictionary *info = nil;
    if (g_realCNCopy) {
        CFDictionaryRef d = g_realCNCopy(CFSTR("en0"));
        if (d) {
            info = CFBridgingRelease(d);   // словарь уже immutable-копия
        }
    }
    NSString *ssid = info[@"SSID"];
    return [ssid isKindOfClass:[NSString class]] ? ssid : nil;
}

NSString *_Nullable WFCNetworkGuardResolveSSID(NSString *_Nullable candidate) {
    if (!candidate.length) return candidate;
    if (!WFCNetworkGuardIsActive()) return candidate;

    // подменяем ТОЛЬКО если кандидат совпадает с нашим фейком
    NSString *fake = WFCConfigCurrent().currentSSID;
    if (!fake.length || ![candidate isEqualToString:fake]) return candidate;

    NSString *real = nil;
    pthread_mutex_lock(&g_mtx);
    if (g_cachedRealSSID) real = g_cachedRealSSID;
    pthread_mutex_unlock(&g_mtx);

    if (!real) {
        real = WFCReadRealSSIDOnce();
        if (real.length) {
            pthread_mutex_lock(&g_mtx);
            g_cachedRealSSID = [real copy];
            pthread_mutex_unlock(&g_mtx);
        }
    }

    if (!real.length) {
        WFCDiag(@"GUARD", @"real SSID неизвестен, оставляю \"%@\"", candidate);
        return candidate;
    }
    return real;
}

NSString *_Nullable WFCNetworkGuardFixSSIDParam(NSString *_Nullable original, NSString *origin) {
    if (!original.length) return original;
    if (!WFCNetworkGuardIsActive()) return original;

    NSString *fake = WFCConfigCurrent().currentSSID;
    if (!fake.length || ![original isEqualToString:fake]) return original;

    NSString *real = WFCNetworkGuardResolveSSID(original);
    if (real && ![real isEqualToString:original]) {
        WFCLogLevel(0, @"GUARD", @"[DIAG] %@: \"%@\" -> реальный \"%@\"",
                    origin ?: @"?", original, real);
        return real;
    }
    return original;
}
