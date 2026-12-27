//
//  WFCEnv.m — roothide-безопасное разрешение путей.
//
//  Все операции — чистый POSIX (stat/mkdir/open). Никаких NSFileManager /
//  stringByResolvingSymlinksInPath: в roothide-процессах Foundation-операции
//  над /var/jb могут уходить в цикл (symlink /var/jb -> /), и процесс
//  убивается jetsam по watchdog.
//

#import "WFCEnv.h"
#import "WFCLog.h"
#import <sys/stat.h>
#import <string.h>
#import <unistd.h>
#import <fcntl.h>
#import <errno.h>

extern int proc_name(int pid, void *buffer, unsigned int buffersize);

static NSString *g_mirrorDir = nil;
static NSString *g_logDir    = nil;
static NSString *g_cacheDir  = nil;
static BOOL      g_resolved  = NO;

/// Порядок кандидатов (важно): jbroot первым, т.к. он есть у ВСЕХ
/// процессов bootstrap (Preferences/SpringBoard). Rootfs-путь отдаём
/// вторым — его в крайнем случае использует UI-приложение.
/**
 * ВАЖНО (проверено на iOS 17.5.1 / roothide):
 * Preferences и SpringBoard НЕ видят /var/mobile/Library/WifiControl —
 * sandbox разрешает им только подкаталоги, известные roothide
 * (/var/mobile/Library/RootHide и /var/mobile/Library/Preferences).
 * Поэтому зеркало живёт в /var/mobile/Library/RootHide/WifiControl —
 * это каталог, который roothide делает читаемым всем процессам.
 *
 * Порядок:
 *  1) /var/mobile/Library/RootHide — читается ВСЕМИ (включая Preferences)
 *  2) /var/jb/var/mobile/Library   — jbroot-резерв для bootstrap-процессов
 *  3) /tmp                          — аварийный fallback
 */
static const char *kWFCBaseCandidates[] = {
    "/var/mobile/Library/RootHide",
    "/var/jb/var/mobile/Library",
    "/var/mobile/Library",
    NULL
};

#pragma mark - POSIX helpers

static BOOL WFCDirExists(const char *p) {
    struct stat st;
    return p && stat(p, &st) == 0 && S_ISDIR(st.st_mode);
}

/// mkdir -p (0755). Рекурсия по '/'.
static BOOL WFCMakeDirsC(const char *path) {
    if (!path || !*path) return NO;
    char buf[1024];
    size_t len = strlen(path);
    if (len >= sizeof(buf)) return NO;
    memcpy(buf, path, len + 1);

    for (size_t i = 1; i < len; i++) {
        if (buf[i] != '/') continue;
        buf[i] = '\0';
        if (!WFCDirExists(buf)) mkdir(buf, 0755);
        buf[i] = '/';
    }
    if (!WFCDirExists(buf)) mkdir(buf, 0755);
    return WFCDirExists(buf);
}

/// Проверка реальной записи: open(O_CREAT) пробой.
static BOOL WFCIsWritableC(const char *dir) {
    if (!WFCDirExists(dir)) return NO;
    char probe[1100];
    snprintf(probe, sizeof(probe), "%s/.wfc-probe", dir);
    int fd = open(probe, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (fd < 0) return NO;
    close(fd);
    unlink(probe);
    return YES;
}

/// Ищет первый базовый корень, где каталог <subdir> можно создать и писать.
/// Возвращает malloc-строку (освобождать free()) или NULL.
static char *WFCFirstWritableBase(const char *subdir) {
    for (int i = 0; kWFCBaseCandidates[i]; i++) {
        char path[1100];
        snprintf(path, sizeof(path), "%s/%s", kWFCBaseCandidates[i], subdir);
        if (!WFCMakeDirsC(path)) continue;
        if (WFCIsWritableC(path)) return strdup(path);
    }
    return NULL;
}

#pragma mark - jbroot candidates (для диагностики)

NSArray<NSString *> *WFCEnvCandidates(void) {
    NSMutableArray *out = [NSMutableArray array];
    for (int i = 0; kWFCBaseCandidates[i]; i++) {
        [out addObject:@(kWFCBaseCandidates[i])];
    }
    return out;
}

#pragma mark - resolution

static void WFCResolveOnce(void) {
    if (g_resolved) return;

    char *mirror = WFCFirstWritableBase("WifiControl");
    char *logs   = WFCFirstWritableBase("Logs");

    if (!mirror) {
        // /tmp — последний шанс (через reboot не переживёт).
        if (WFCMakeDirsC("/tmp/WifiControl") && WFCIsWritableC("/tmp/WifiControl")) {
            mirror = strdup("/tmp/WifiControl");
        }
    }
    if (!logs) {
        if (WFCMakeDirsC("/tmp") && WFCIsWritableC("/tmp")) logs = strdup("/tmp");
    }

    g_mirrorDir = mirror ? @(mirror) : @"/tmp/WifiControl";
    g_logDir    = logs   ? @(logs)   : @"/tmp";
    free(mirror);
    free(logs);

    char cachePath[1100];
    snprintf(cachePath, sizeof(cachePath), "%s/cache", g_mirrorDir.UTF8String);
    WFCMakeDirsC(cachePath);
    g_cacheDir = @(cachePath);

    g_resolved = YES;
}

void WFCEnvResetCache(void) {
    g_resolved = NO;
    g_mirrorDir = nil;
    g_logDir = nil;
    g_cacheDir = nil;
}

NSString *WFCEnvLogDir(void)      { WFCResolveOnce(); return g_logDir ?: @"/tmp"; }
NSString *WFCEnvMirrorPath(void)  { WFCResolveOnce(); return g_mirrorDir ?: @"/tmp/WifiControl"; }
NSString *WFCEnvMainPath(void)    { return WFCEnvMirrorPath(); }
NSString *WFCEnvCachePath(void)   { WFCResolveOnce(); return g_cacheDir ?: @"/tmp"; }
