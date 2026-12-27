//
//  WFCLog.m
//

#import "WFCLog.h"
#import "WFCEnv.h"
#import <pthread.h>
#import <fcntl.h>
#import <unistd.h>
#import <sys/stat.h>
#import <stdio.h>
#import <unistd.h>

// proc_name() объявлена в libproc.h (не входит в публичный SDK)
extern int proc_name(int pid, void *buffer, unsigned int buffersize);

static os_log_t g_oslog = NULL;
static int g_logFd = -1;
static NSDateFormatter *g_df = nil;
static pthread_mutex_t g_mtx = PTHREAD_MUTEX_INITIALIZER;
static BOOL g_diagnostic = NO;
static NSString *g_procName = nil;
static unsigned long g_maxBytes = 512 * 1024;   // 512 KB, ротация в .1

static NSString *WFCProcName(void) {
    if (g_procName) return g_procName;
    char buf[256] = {0};
    // proc_name() может вернуть 0 без заполнения буфера → fallback на argv[0]
    int n = proc_name(getpid(), buf, sizeof(buf) - 1);
    if (n <= 0 || buf[0] == '\0') {
        NSString *ip = NSProcessInfo.processInfo.processName;
        if (!ip.length) ip = NSProcessInfo.processInfo.arguments.firstObject.lastPathComponent;
        g_procName = ip.length ? ip : @"?";
    } else {
        g_procName = [NSString stringWithUTF8String:buf] ?: @"?";
    }
    return g_procName;
}

// ВСЁ ЧЕРЕЗ POSIX.
// NSFileHandle/NSFileManager в sandbox-процессах (Preferences) работают
// с container-маппингом и могут молча не открыть rootfs-путь — тогда
// лог просто исчезал. open(2)/O_APPEND работает всегда.
static BOOL WFCOpenLogLocked(void) {
    if (g_logFd >= 0) return YES;

    NSString *path = [WFCEnvLogDir() stringByAppendingPathComponent:@"WifiControl.log"];
    const char *cpath = path.fileSystemRepresentation;
    if (!cpath) return NO;

    // гарантируем каталог
    NSString *dir = path.stringByDeletingLastPathComponent;
    const char *cdir = dir.fileSystemRepresentation;
    if (cdir) mkdir(cdir, 0755);

    // ротация: слишком большой → переименовать
    struct stat st;
    if (stat(cpath, &st) == 0 && (unsigned long long)st.st_size > g_maxBytes) {
        char rot[1024];
        snprintf(rot, sizeof(rot), "%s.1", cpath);
        unlink(rot);
        rename(cpath, rot);
    }

    int fd = open(cpath, O_WRONLY | O_CREAT | O_APPEND, 0644);
    if (fd < 0) {
        // Фолбэк: /tmp доступен всегда и из любого процесса
        fd = open("/tmp/wfc.log", O_WRONLY | O_CREAT | O_APPEND, 0644);
    }
    if (fd < 0) return NO;
    g_logFd = fd;
    return YES;
}

void WFCLogInit(void) {
    pthread_mutex_lock(&g_mtx);
    if (!g_oslog) g_oslog = os_log_create("com.wifigsmgen.ios", "tweak");
    if (!g_df) {
        g_df = [NSDateFormatter new];
        g_df.dateFormat = @"yyyy-MM-dd'T'HH:mm:ss.SSSZ";
        g_df.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
        g_df.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
    }
    WFCOpenLogLocked();
    pthread_mutex_unlock(&g_mtx);

    // stderr: доступен через `ssh ... log stream --process X`
    setbuf(stderr, NULL);
}

NSString *WFCLogFilePath(void) {
    return [WFCEnvLogDir() stringByAppendingPathComponent:@"WifiControl.log"];
}

void WFCLogSetDiagnostic(BOOL on) { g_diagnostic = on; }
BOOL WFCLogDiagnostic(void)       { return g_diagnostic; }

void WFCLogLevel(int level, NSString *module, NSString *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:ap];
    va_end(ap);

    static const char *names[] = {"INFO", "WARN", "ERR "};
    const char *lvl = (level >= 0 && level <= 2) ? names[level] : "??  ";

    NSString *stamp = g_df ? [g_df stringFromDate:[NSDate date]] : @"";
    NSString *line = [NSString stringWithFormat:@"%@ [%d/%@] [%s] %@ %@\n",
                      stamp, getpid(), WFCProcName(), lvl,
                      module.length ? module : @"CORE", msg ?: @""];

    // stderr (видно через `log stream`, crash-логи)
    fputs(line.UTF8String, stderr);

    // os_log — читается через `log show --predicate 'subsystem == "com.wifigsmgen.ios"'`
    if (g_oslog) os_log(g_oslog, "%{public}s", line.UTF8String);

    // файл — читается через `ssh ... 'tail -f /var/mobile/Library/Logs/WifiControl.log'`
    pthread_mutex_lock(&g_mtx);
    if (WFCOpenLogLocked()) {
        const char *bytes = line.UTF8String;
        size_t len = strlen(bytes);
        ssize_t w = write(g_logFd, bytes, len);
        if (w < 0) {
            // диск/права — попробуем заново на следующей записи
            close(g_logFd);
            g_logFd = -1;
        }
    }
    pthread_mutex_unlock(&g_mtx);
}
