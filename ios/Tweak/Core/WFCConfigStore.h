//
//  WFCConfigStore.h
//  Загрузка конфига с 4-уровневым приоритетом (БАГ4):
//
//    1. ЗЕРКАЛО  <root>/var/mobile/Library/WifiControl/mirror.json
//    2. ОСНОВНОЙ <root>/var/mobile/Library/WifiControl/config.json
//    3. CFPREFERENCES com.wifigsmgen.ios / "Config" (NSData)
//    4. DEFAULT  (всё выключено)
//
//  Правила:
//   * Чтение/запись — POSIX (open/read/write), НЕ NSFileManager: в
//     sandbox-процессах (Preferences, SpringBoard) Foundation не видит
//     rootfs-путь /var/mobile/Library/WifiControl, а open(2) видит.
//   * При каждом чтении сравниваем зеркало и основной файл, расхождение
//     логируем "MIRROR_MISMATCH" (БАГ4 — видно, кто устарел).
//   * Refresh budget 250 мс: хуки в чужих процессах не блокируются на I/O.
//   * Запись (из UI-приложения) — три копии: основной JSON, зеркало,
//     CFPreferences; атомарно через .tmp + rename.
//

#import <Foundation/Foundation.h>
#import "WFCConfig.h"

NS_ASSUME_NONNULL_BEGIN

/// Актуальный конфиг для текущего процесса (кешируется по mtime).
/// Никогда не бросает исключений; при ошибке возвращает defaultConfig.
FOUNDATION_EXPORT WFCConfig *WFCConfigCurrent(void);

/// Принудительно перечитать с диска (сбрасывает кеш).
FOUNDATION_EXPORT WFCConfig *WFCConfigReload(void);

/// Откуда взят текущий конфиг: "mirror" | "main" | "cfprefs" | "default"
FOUNDATION_EXPORT NSString *WFCConfigCurrentSource(void);

/// Записать конфиг во все три места. Возвращает YES при успехе основной записи.
FOUNDATION_EXPORT BOOL WFCConfigSave(WFCConfig *cfg, NSError *_Nullable *_Nullable error);

/// Диагностика расхождения зеркала и основного файла (для теста/лога).
FOUNDATION_EXPORT NSDictionary<NSString *, id> *WFCConfigMirrorStatus(void);

/// Сбросить кеш (для тестов).
FOUNDATION_EXPORT void WFCConfigResetCache(void);

/// POSIX-чтение файла (для тестов и диагностики). nil — файл недоступен.
FOUNDATION_EXPORT NSData *_Nullable WFCReadFile(NSString *_Nullable path);

NS_ASSUME_NONNULL_END
