//
//  TestTweakLoad.m
//  Проверяет, что WifiControl.dylib вообще грузится в процесс.
//  Если dlopen падает — инъекция в Preferences бессмысленна.
//

#import "WFCTest.h"
#import <dlfcn.h>
#import <fcntl.h>
#import <unistd.h>
#import <errno.h>
#import <string.h>
#import <glob.h>

void WFCTestTweakLoad(void) {
    WFC_SUITE("TweakLoad — загрузка dylib");

    // roothide: у каждого процесса свой jbroot. Ищем через glob по всем
    // известным точкам монтирования, а не угадываем путь.
    NSMutableArray *cands = [NSMutableArray array];
    [cands addObject:@"/var/jb/usr/lib/TweakInject/WifiControl.dylib"];
    [cands addObject:@"/usr/lib/TweakInject/WifiControl.dylib"];
    [cands addObject:@"/rootfs/var/jb/usr/lib/TweakInject/WifiControl.dylib"];
    [cands addObject:@"/private/var/jb/usr/lib/TweakInject/WifiControl.dylib"];
    // .jbroot-* каталоги приложений
    glob_t g; memset(&g, 0, sizeof(g));
    if (glob("/var/containers/Bundle/Application/.jbroot-*/usr/lib/TweakInject/WifiControl.dylib",
             0, NULL, &g) == 0) {
        for (size_t i = 0; i < g.gl_pathc; i++)
            [cands addObject:@(g.gl_pathv[i])];
    }
    globfree(&g);

    const char *paths[16]; int np = 0;
    for (NSString *c in cands) {
        if (np >= 15) break;
        paths[np++] = c.fileSystemRepresentation;
    }
    paths[np] = NULL;

    // access() в sandbox врёт — проверяем реальным open()
    const char *found = NULL;
    for (int i = 0; paths[i]; i++) {
        int fd = open(paths[i], O_RDONLY);
        fprintf(stdout, "  probe %s -> fd=%d errno=%d(%s)\n",
                paths[i], fd, errno, strerror(errno));
        if (fd >= 0) { close(fd); found = paths[i]; break; }
    }

    fprintf(stdout, "  dylib path = %s\n", found ?: "(не найден)");
    WFC_TEST("dylib читается", found != NULL);
    if (!found) return;

    void *h = dlopen(found, RTLD_NOW);
    if (!h) {
        const char *err = dlerror();
        fprintf(stdout, "  dlopen ERROR: %s\n", err ?: "(нет описания)");
        WFC_TEST("dlopen успешен", NO);
        return;
    }
    WFC_TEST("dlopen успешен", YES);

    // Проверим, что символы на месте
    void *sym = dlsym(h, "WFCConfigCurrent");
    WFC_TEST("символ WFCConfigCurrent найден", sym != NULL);

    void *sym2 = dlsym(h, "WFCInstallScanListHooks");
    WFC_TEST("символ WFCInstallScanListHooks найден", sym2 != NULL);

    void *sym3 = dlsym(h, "WFCInstallPreferencesHooks");
    WFC_TEST("символ WFCInstallPreferencesHooks найден", sym3 != NULL);

    // Оставляем загруженным: конструкторы уже отработали
}
