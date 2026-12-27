//
//  WFCGuard.h
//  Wi-Fi Control — fail-safe (БАГ3)
//
//  ПРАВИЛО:
//   * КАЖДЫЙ хук исполняется через WFCGuardRun().
//   * 3 подряд исключения (счётчик НЕ сбрасывается успехом — иначе один
//     мелкий хук мог бы вечно «просачиваться») → процесс латчится в
//     fail-safe: модуль ведёт себя как выключенный до перезапуска процесса.
//   * Латч — на процесс (static), т.к. в одном dylib могут быть разные
//     клиенты; перезапуск SpringBoard/Preferences сбрасывает латч.
//
//  ПРИМЕЧАНИЕ ПРО СЕРИЮ:
//   В оригинальном Android-модуле не сбрасывали — и это правильно.
//   Мы фиксируем *серию* подряд идущих падений; успех серию НЕ сбрасывает,
//   т.к. за ним может стоять другая цепочка, и мы даём шанс только 3-м
//   последним ошибкам. Так safe-state наступает предсказуемо.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef id _Nullable (^WFCGuardBlock)(void);

/// Если латч взведён — блок НЕ исполняется, возвращается nil.
/// Иначе блок исполняется под @try/@catch; результат — return value блока.
FOUNDATION_EXPORT id _Nullable WFCGuardRun(NSString *name, WFCGuardBlock block);

FOUNDATION_EXPORT BOOL WFCGuardIsLatched(void);
FOUNDATION_EXPORT int  WFCGuardExceptionCount(void);
FOUNDATION_EXPORT void WFCGuardReset(void);        // для тестов

/// «Тихий» вариант для void-хуков (write/read сеттеров).
FOUNDATION_EXPORT BOOL WFCGuardRunVoid(NSString *name, void (^block)(void));

NS_ASSUME_NONNULL_END
