//
//  WFCNetworkGuard.h
//  ЗАЩИТНЫЙ СЛОЙ (БАГ2) — iOS-аналог Android SecurityException
//  «Insufficient permissions to request a specific SSID».
//
//  ПРОБЛЕМА:
//   Приложение читает SSID через getSSID() → получает наш ФЕЙК
//   («WiFiControlTest»). Потом строит запрос «подключись к сети X»
//   с этим SSID. Система (где SSID остался РЕАЛЬНЫМ) отклоняет запрос:
//   такой сети нет → приложение падает / ловит ошибку и умирает.
//   На Android это был бутлуп (11 падений подряд).
//
//  РЕШЕНИЕ:
//   Перехватываем места, где SSID уходит ПАРАМЕТРОМ в сетевой фреймворк,
//   и подменяем его на РЕАЛЬНЫЙ SSID, если наш фейк не совпадает с реальным.
//   Т.е. подмена работает «наружу» (UI) и снимается «внутрь» (запросы).
//
//  Функция WFCNetworkGuardRealSSIDFromFake() — ядро: по фейку находит
//  реальный SSID, который система знает.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Если @c candidate — это наш подменённый SSID, вернуть РЕАЛЬНЫЙ SSID,
/// которым система оперирует. Иначе вернуть @c candidate как есть.
///
/// ВАЖНО: реальный SSID берём из системного источника, который мы НЕ
/// подменяем напрямую (CNCopyCurrentNetworkInfo снимаем только «наружу»,
/// а здесь читаем через реальный syscall-путь: preferences wifid).
FOUNDATION_EXPORT NSString *_Nullable WFCNetworkGuardResolveSSID(NSString *_Nullable candidate);

/// Подменяет SSID в строке-параметре, если это наш фейк.
/// Возвращает @c original, если подмены не требуется.
FOUNDATION_EXPORT NSString *_Nullable WFCNetworkGuardFixSSIDParam(NSString *_Nullable original,
                                                                 NSString *origin);

/// Включён ли защитный слой (WFCLayerGuard + мастер-переключатель).
FOUNDATION_EXPORT BOOL WFCNetworkGuardIsActive(void);

/// Сбросить кеш «фейк → реальный».
FOUNDATION_EXPORT void WFCNetworkGuardResetCache(void);

NS_ASSUME_NONNULL_END
