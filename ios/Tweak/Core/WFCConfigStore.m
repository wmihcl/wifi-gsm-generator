//
//  WFCConfigStore.m
//

#import "WFCConfigStore.h"
#import "WFCEnv.h"
#import "WFCLog.h"
#import <pthread.h>
#import <sys/stat.h>
#import <fcntl.h>
#import <unistd.h>
#import <errno.h>

static NSString *const kWFCPrefsDomain = @"com.wifigsmgen.ios";
static NSString *const kWFCPrefsKey    = @"Config";

static WFCConfig *g_current = nil;
static NSString  *g_source  = @"default";
static pthread_mutex_t g_mtx = PTHREAD_MUTEX_INITIALIZER;

static NSTimeInterval g_lastCheck = 0;
static time_t g_lastStatMain = 0;
static time_t g_lastStatMirror = 0;
static const NSTimeInterval kRefreshBudget = 0.25;

#pragma mark - helpers

static NSString *WFCMainConfigPath(void) {
    return [WFCEnvMainPath() stringByAppendingPathComponent:@"config.json"];
}
static NSString *WFCMirrorConfigPath(void) {
    return [WFCEnvMirrorPath() stringByAppendingPathComponent:@"mirror.json"];
}

static time_t WFCFileMTime(NSString *path) {
    struct stat st;
    if (stat(path.fileSystemRepresentation, &st) != 0) return 0;
    return st.st_mtime;
}

NSData *_Nullable WFCReadFile(NSString *path) {
    if (!path.length) return nil;
    // POSIX-чтение, а не NSFileManager: в sandbox-процессах (Preferences,
    // SpringBoard) NSFileManager ходит через container-маппинг и не видит
    // роотфс-путь /var/mobile/Library/WifiControl, хотя open(2) видит.
    int fd = open(path.fileSystemRepresentation, O_RDONLY);
    if (fd < 0) return nil;
    NSMutableData *out = [NSMutableData dataWithCapacity:4096];
    uint8_t buf[4096];
    ssize_t n;
    while ((n = read(fd, buf, sizeof(buf))) > 0) [out appendBytes:buf length:(NSUInteger)n];
    close(fd);
    return out.length ? [out copy] : nil;
}

/// POSIX-запись (open/write/fsync) вместо -[NSData writeToFile:].
/// В roothide NSData-запись через NSFileHandle может молча падать;
/// open(2) работает всегда (dylib запущена как root).
static BOOL WFCAtomicWrite(NSData *data, NSString *path, NSError **error) {
    if (!data || !path.length) return NO;
    [[NSFileManager defaultManager] createDirectoryAtPath:path.stringByDeletingLastPathComponent
                              withIntermediateDirectories:YES attributes:nil error:NULL];

    int fd = open(path.fileSystemRepresentation, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (fd < 0) {
        if (error) *error = [NSError errorWithDomain:NSPOSIXErrorDomain code:errno
                                            userInfo:@{NSLocalizedDescriptionKey:
                                                       [NSString stringWithFormat:@"open(%@) errno=%d", path, errno]}];
        return NO;
    }
    const uint8_t *buf = data.bytes;
    size_t total = data.length, written = 0;
    while (written < total) {
        ssize_t n = write(fd, buf + written, total - written);
        if (n <= 0) {
            if (errno == EINTR) continue;
            if (error) *error = [NSError errorWithDomain:NSPOSIXErrorDomain code:errno
                                                userInfo:@{NSLocalizedDescriptionKey:
                                                           [NSString stringWithFormat:@"write(%@) errno=%d", path, errno]}];
            close(fd);
            return NO;
        }
        written += (size_t)n;
    }
    fsync(fd);
    close(fd);
    return YES;
}

#pragma mark - public

NSString *WFCConfigCurrentSource(void) {
    pthread_mutex_lock(&g_mtx);
    NSString *s = g_source;
    pthread_mutex_unlock(&g_mtx);
    return s;
}

void WFCConfigResetCache(void) {
    pthread_mutex_lock(&g_mtx);
    g_current = nil;
    g_source = @"default";
    g_lastCheck = 0;
    g_lastStatMain = 0;
    g_lastStatMirror = 0;
    pthread_mutex_unlock(&g_mtx);
}

NSDictionary<NSString *, id> *WFCConfigMirrorStatus(void) {
    NSString *mainPath = WFCMainConfigPath();
    NSString *mirrorPath = WFCMirrorConfigPath();
    NSData *mainD = WFCReadFile(mainPath);
    NSData *mirrorD = WFCReadFile(mirrorPath);

    BOOL equal = NO;
    if (mainD && mirrorD) equal = [mainD isEqualToData:mirrorD];

    return @{
        @"mainPath":   mainPath,
        @"mirrorPath": mirrorPath,
        @"mainExists": @(mainD != nil),
        @"mirrorExists": @(mirrorD != nil),
        @"mainBytes":  @(mainD.length),
        @"mirrorBytes": @(mirrorD.length),
        @"equal":      @(equal),
        @"mainMTime":  @((double)WFCFileMTime(mainPath)),
        @"mirrorMTime": @((double)WFCFileMTime(mirrorPath)),
    };
}

static WFCConfig *WFCParseData(NSData *data, NSString *label) {
    if (!data.length) return nil;
    NSError *err = nil;
    WFCConfig *cfg = [WFCConfig fromJSONData:data error:&err];
    if (!cfg) {
        WFCLogWarn(@"CONFIG_PARSE_FAILED %@ err=%@", label, err.localizedDescription ?: @"?");
        return nil;
    }
    return cfg;
}

WFCConfig *WFCConfigReload(void) {
    WFCConfig *result = nil;
    NSString *src = @"default";

    // --- 1. mirror
    NSString *mirrorPath = WFCMirrorConfigPath();
    NSString *mainPath = WFCMainConfigPath();
    NSData *mirrorD = WFCReadFile(mirrorPath);
    NSData *mainD   = WFCReadFile(mainPath);

    // Расхождение зеркала и основного: логируем и берём зеркало (оно пишется последним)
    if (mirrorD && mainD && ![mirrorD isEqualToData:mainD]) {
        WFCLogWarn(@"MIRROR_MISMATCH mirror=%luB main=%luB mainMTime=%ld mirrorMTime=%ld",
                   (unsigned long)mirrorD.length, (unsigned long)mainD.length,
                   (long)WFCFileMTime(mainPath), (long)WFCFileMTime(mirrorPath));
    }

    if ((result = WFCParseData(mirrorD, @"mirror"))) {
        src = @"mirror";
    }
    // --- 2. main
    if (!result && (result = WFCParseData(mainD, @"main"))) {
        src = @"main";
    }
    // --- 3. CFPreferences
    if (!result) {
        CFPropertyListRef raw = CFPreferencesCopyAppValue(
            (__bridge CFStringRef)kWFCPrefsKey, (__bridge CFStringRef)kWFCPrefsDomain);
        if (raw) {
            NSObject *obj = (__bridge_transfer NSObject *)raw;
            if ([obj isKindOfClass:[NSData class]]) {
                result = WFCParseData((NSData *)obj, @"cfprefs");
            } else if ([obj isKindOfClass:[NSDictionary class]]) {
                result = [WFCConfig fromDictionary:(NSDictionary *)obj];
            }
            if (result) src = @"cfprefs";
        }
    }
    // --- 4. default
    if (!result) {
        result = [WFCConfig defaultConfig];
        src = @"default";
    }

    [result normalize];

    pthread_mutex_lock(&g_mtx);
    g_current = result;
    g_source  = src;
    g_lastStatMain   = WFCFileMTime(mainPath);
    g_lastStatMirror = WFCFileMTime(mirrorPath);
    g_lastCheck      = [NSDate timeIntervalSinceReferenceDate];
    pthread_mutex_unlock(&g_mtx);

    WFCLog(@"CONFIG_LOADED source=%@ %@ mirror=%s main=%s",
           src, result,
           mirrorPath.UTF8String, mainPath.UTF8String);
    return result;
}

WFCConfig *WFCConfigCurrent(void) {
    WFCConfig *snap = nil;
    BOOL need = NO;

    pthread_mutex_lock(&g_mtx);
    snap = g_current;
    if (!snap) {
        need = YES;
    } else {
        NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
        if (now - g_lastCheck >= kRefreshBudget) {
            // не чаще раза в 250 мс — и только если mtime реально изменился
            time_t m = WFCFileMTime(WFCMirrorConfigPath());
            time_t x = WFCFileMTime(WFCMainConfigPath());
            if (m != g_lastStatMirror || x != g_lastStatMain) need = YES;
            else {
                g_lastCheck = now;
            }
        }
    }
    pthread_mutex_unlock(&g_mtx);

    if (need || !snap) {
        return WFCConfigReload();
    }
    return snap;
}

BOOL WFCConfigSave(WFCConfig *cfg, NSError **error) {
    if (!cfg) {
        if (error) *error = [NSError errorWithDomain:@"WFCConfigStore" code:1
                                                userInfo:@{NSLocalizedDescriptionKey: @"nil config"}];
        return NO;
    }
    [cfg normalize];
    NSError *jsonErr = nil;
    NSData *json = [cfg JSONDataWithError:&jsonErr];
    if (!json) {
        if (error) *error = jsonErr;
        return NO;
    }

    BOOL okMain   = WFCAtomicWrite(json, WFCMainConfigPath(), error);
    BOOL okMirror = WFCAtomicWrite(json, WFCMirrorConfigPath(), NULL);

    CFPreferencesSetAppValue((__bridge CFStringRef)kWFCPrefsKey,
                             (__bridge CFDataRef)json,
                             (__bridge CFStringRef)kWFCPrefsDomain);
    BOOL okPrefs = CFPreferencesAppSynchronize((__bridge CFStringRef)kWFCPrefsDomain);

    WFCLog(@"CONFIG_SAVE main=%d mirror=%d prefs=%d bytes=%lu",
           okMain, okMirror, okPrefs, (unsigned long)json.length);

    // сбрасываем кеш текущего процесса, чтобы UI-приложение сразу видело значения
    WFCConfigResetCache();

    return okMain && okMirror;
}
