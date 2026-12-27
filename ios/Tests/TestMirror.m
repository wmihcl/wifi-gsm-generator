//
//  TestMirror.m
//  БАГ4: зеркало + основной файл + CFPreferences; приоритет и расхождение.
//
//  Тест полностью самодостаточен: работает на том пути, который выбрал
//  WFCEnv на ЭТОМ устройстве, и восстанавливает исходное состояние.
//

#import "WFCTest.h"
#import "../Tweak/Core/WFCConfig.h"
#import "../Tweak/Core/WFCConfigStore.h"
#import "../Tweak/Core/WFCEnv.h"
#import <fcntl.h>
#import <unistd.h>

static NSData *WFCReadRaw(NSString *p) { return [NSData dataWithContentsOfFile:p]; }
static BOOL WFCWriteRaw(NSData *d, NSString *p) {
    int fd = open(p.fileSystemRepresentation, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (fd < 0) return NO;
    write(fd, d.bytes, d.length);
    fsync(fd);
    close(fd);
    return YES;
}
static BOOL WFCExists(NSString *p) { return access(p.fileSystemRepresentation, F_OK) == 0; }

void WFCTestMirror(void) {
    WFC_SUITE("ConfigStore / Mirror");

    // ---- 0. Где мы вообще пишем?
    fprintf(stdout, "  mirrorDir=%s\n", WFCEnvMirrorPath().UTF8String);
    fprintf(stdout, "  logDir=%s\n", WFCEnvLogDir().UTF8String);

    NSString *mainPath   = [WFCEnvMainPath()   stringByAppendingPathComponent:@"config.json"];
    NSString *mirrorPath = [WFCEnvMirrorPath() stringByAppendingPathComponent:@"mirror.json"];

    NSData *oldMain   = WFCReadRaw(mainPath);
    NSData *oldMirror = WFCReadRaw(mirrorPath);

    WFCConfigResetCache();

    // 1. Пишем конфиг
    WFCConfig *c = [WFCConfig defaultConfig];
    c.enabled = YES;
    c.spoofCurrent = YES;
    c.currentSSID = @"MirrorTest";
    c.currentBSSID = @"02:00:00:00:00:AA";
    NSError *err = nil;
    BOOL saved = WFCConfigSave(c, &err);
    if (!saved) fprintf(stdout, "  save err=%s\n", err.description.UTF8String ?: "-");
    WFC_TEST("save returns YES", saved == YES);
    WFC_TEST("main file written", WFCExists(mainPath) && WFCReadRaw(mainPath).length > 0);
    WFC_TEST("mirror file written", WFCExists(mirrorPath) && WFCReadRaw(mirrorPath).length > 0);

    // 2. Читаем: приоритет — зеркало
    WFCConfig *loaded = WFCConfigReload();
    WFC_TEST("reload got config", loaded != nil);
    WFC_TEST("reload sees saved SSID", [loaded.currentSSID isEqualToString:@"MirrorTest"]);
    WFC_TEST("source is mirror", [WFCConfigCurrentSource() isEqualToString:@"mirror"]);

    // 3. Метаданные зеркала (main/mirror должны совпадать по содержимому)
    NSDictionary *st = WFCConfigMirrorStatus();
    BOOL equal = [st[@"equal"] boolValue];
    BOOL bothExist = [st[@"mainExists"] boolValue] && [st[@"mirrorExists"] boolValue];
    WFC_TEST("main+mirror both exist", bothExist);
    WFC_TEST("mirror status equal == YES", equal);

    // 4. Портим основной файл, зеркало оставляем целым
    NSData *junk = [@"{\"enabled\":false,\"currentSSID\":\"JUNK\"}" dataUsingEncoding:NSUTF8StringEncoding];
    WFC_TEST("corrupt main ok", WFCWriteRaw(junk, mainPath));
    WFCConfigResetCache();
    WFCConfig *loaded2 = WFCConfigReload();
    WFC_TEST("after main corruption mirror wins",
             [loaded2.currentSSID isEqualToString:@"MirrorTest"] &&
             [WFCConfigCurrentSource() isEqualToString:@"mirror"]);
    WFC_TEST("status reports mismatch", [[WFCConfigMirrorStatus() objectForKey:@"equal"] boolValue] == NO);

    // 5. Оба битые → CFPreferences подхватывает (п.1 писал и в prefs)
    WFC_TEST("corrupt mirror ok", WFCWriteRaw(junk, mirrorPath));
    WFCConfigResetCache();
    WFCConfig *loaded3 = WFCConfigReload();
    WFC_TEST("corruption yields non-nil config", loaded3 != nil);
    BOOL srcValid = [@[@"mirror", @"main", @"cfprefs", @"default"]
                     containsObject:WFCConfigCurrentSource()];
    WFC_TEST("source is one of mirror/main/cfprefs/default", srcValid);

    // 6. Восстанавливаем исходное состояние
    if (oldMain) WFCWriteRaw(oldMain, mainPath); else unlink(mainPath.fileSystemRepresentation);
    if (oldMirror) WFCWriteRaw(oldMirror, mirrorPath); else unlink(mirrorPath.fileSystemRepresentation);
    WFCConfigResetCache();

    // ---- БАГ8: потолок сетей 0/1/5/6/20/40
    WFC_SUITE("Ceiling (0/1/5/6/20/40)");
    int counts[] = {0, 1, 5, 6, 20, 40};
    for (int i = 0; i < 6; i++) {
        int n = counts[i];
        NSMutableArray *arr = [NSMutableArray array];
        for (int k = 0; k < n; k++)
            [arr addObject:[WFCNetEntry entryWithSSID:[NSString stringWithFormat:@"S%d", k]
                                                bssid:@"02:00:00:00:00:01"
                                             security:WFCSecurityTypeWPA2]];
        WFCConfig *cfg = [WFCConfig defaultConfig];
        cfg.extraNetworks = arr;
        [cfg normalize];
        NSUInteger expected = (NSUInteger)MIN(n, 20);
        BOOL okCount = cfg.extraNetworks.count == expected;
        char label[64];
        snprintf(label, sizeof(label), "input %d -> stored %lu (expect %lu)",
                 n, (unsigned long)cfg.extraNetworks.count, (unsigned long)expected);
        WFC_TEST(label, okCount);

        // JSON round-trip не должен раздувать/терять
        NSError *e2 = nil;
        NSData *j = [cfg JSONDataWithError:&e2];
        WFCConfig *back = [WFCConfig fromJSONData:j error:&e2];
        WFC_TEST("roundtrip keeps count", back.extraNetworks.count == expected);
    }
}
