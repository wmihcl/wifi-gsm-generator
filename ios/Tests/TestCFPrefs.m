//
//  TestCFPrefs.m — диагностика чтения конфига в разных окружениях
//
#import "WFCTest.h"
#import "../Tweak/Core/WFCConfigStore.h"
#import "../Tweak/Core/WFCEnv.h"
#import <fcntl.h>
#import <unistd.h>
#import <errno.h>
#import <sys/stat.h>

void WFCTestCFPrefs(void) {
    WFC_SUITE("ReadDiag");

    fprintf(stdout, "  WFCEnvMirrorPath = %s\n", WFCEnvMirrorPath().UTF8String);

    NSString *m = [WFCEnvMirrorPath() stringByAppendingPathComponent:@"mirror.json"];
    struct stat st;
    int r = stat(m.fileSystemRepresentation, &st);
    fprintf(stdout, "  stat(%s) = %d errno=%d\n", m.UTF8String, r, r == 0 ? 0 : errno);

    int fd = open(m.fileSystemRepresentation, O_RDONLY);
    fprintf(stdout, "  open = %d errno=%d\n", fd, fd < 0 ? errno : 0);
    if (fd >= 0) close(fd);

    NSData *d = WFCReadFile(m);
    fprintf(stdout, "  WFCReadFile = %lu bytes\n", (unsigned long)d.length);

    WFCConfigResetCache();
    WFCConfig *c = WFCConfigReload();
    fprintf(stdout, "  source=%s enabled=%d ssid=%s\n",
            WFCConfigCurrentSource().UTF8String, c.enabled, c.currentSSID.UTF8String ?: "-");

    WFC_TEST("diag", YES);
}
