//
//  WFCGuard.m
//

#import "WFCGuard.h"
#import "WFCLog.h"
#import <pthread.h>

#define WFC_GUARD_MAX_FAILURES 3

static int g_failCount = 0;
static BOOL g_latched = NO;
static pthread_mutex_t g_mtx = PTHREAD_MUTEX_INITIALIZER;

BOOL WFCGuardIsLatched(void) {
    pthread_mutex_lock(&g_mtx);
    BOOL v = g_latched;
    pthread_mutex_unlock(&g_mtx);
    return v;
}

int WFCGuardExceptionCount(void) {
    pthread_mutex_lock(&g_mtx);
    int v = g_failCount;
    pthread_mutex_unlock(&g_mtx);
    return v;
}

void WFCGuardReset(void) {
    pthread_mutex_lock(&g_mtx);
    g_failCount = 0;
    g_latched = NO;
    pthread_mutex_unlock(&g_mtx);
}

static BOOL WFCGuardRecordFailure(NSString *name, NSException *e) {
    pthread_mutex_lock(&g_mtx);
    g_failCount++;
    int n = g_failCount;
    BOOL latchNow = NO;
    if (n >= WFC_GUARD_MAX_FAILURES && !g_latched) {
        g_latched = YES;
        latchNow = YES;
    }
    pthread_mutex_unlock(&g_mtx);

    WFCLogErr(@"GUARD_THROW %@ #%d %@: %@", name,
              n, e.name ?: @"(nil)", e.reason ?: @"(nil)");
    if (latchNow) {
        WFCLogErr(@"GUARD_LATCHED — модуль выключен в pid=%d (%@) до перезапуска процесса",
                  getpid(), name);
    }
    return latchNow;
}

id _Nullable WFCGuardRun(NSString *name, WFCGuardBlock block) {
    if (!block) return nil;
    if (WFCGuardIsLatched()) return nil;

    @try {
        return block();
    } @catch (NSException *e) {
        WFCGuardRecordFailure(name, e);
        return nil;
    } @catch (...) {
        WFCGuardRecordFailure(name, [NSException exceptionWithName:@"Unknown" reason:@"non-NSException" userInfo:nil]);
        return nil;
    }
}

BOOL WFCGuardRunVoid(NSString *name, void (^block)(void)) {
    if (!block) return NO;
    if (WFCGuardIsLatched()) return NO;

    @try {
        block();
        return YES;
    } @catch (NSException *e) {
        WFCGuardRecordFailure(name, e);
        return NO;
    }
}
