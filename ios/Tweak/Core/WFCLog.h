//
//  WFCLog.h
//  Wi-Fi Control — логгер (файл + os_log + stderr)
//
//  Требование БАГ1/БАГ4: диагностический режим [DIAG] и лог расхождений
//  зеркала/основного файла. Логирование НИКОГДА не бросает исключений —
//  если запись не удалась, просто уходим в stderr.
//
//  Формат строки:
//    <ISO8601> [<pid>/<proc>] [<LEVEL>] <module> <msg>
//

#import <Foundation/Foundation.h>
#import <os/log.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT void WFCLogInit(void);
FOUNDATION_EXPORT NSString *WFCLogFilePath(void);

/// Включает/выключает DIAG-строки (флаг диагностики из конфига тянет WFCConfigStore).
FOUNDATION_EXPORT void WFCLogSetDiagnostic(BOOL on);
FOUNDATION_EXPORT BOOL WFCLogDiagnostic(void);

#define WFCLog(fmt, ...)     WFCLogLevel(0, @"CORE", fmt, ##__VA_ARGS__)
#define WFCLogWarn(fmt, ...) WFCLogLevel(1, @"CORE", fmt, ##__VA_ARGS__)
#define WFCLogErr(fmt, ...)  WFCLogLevel(2, @"CORE", fmt, ##__VA_ARGS__)
#define WFCDiag(tag, fmt, ...)  do { if (WFCLogDiagnostic()) WFCLogLevel(0, tag, @"[DIAG] " fmt, ##__VA_ARGS__); } while (0)

/// Уровни: 0=info, 1=warn, 2=error
FOUNDATION_EXPORT void WFCLogLevel(int level, NSString *module, NSString *fmt, ...) NS_FORMAT_FUNCTION(3,4);

NS_ASSUME_NONNULL_END
