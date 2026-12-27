//
//  WFCEnv.h
//  Wi-Fi Control — roothide/rootless path resolution
//
//  ФИЛОСОФИЯ:
//   На Dopamine roothide нет статического /var/jb: путь bootstrap рандомизирован
//   (например /var/containers/Bundle/Application/.jbroot-<HEX>).
//   Внутри процесса, запущенного из bootstrap, "../" от директории этого
//   симлинка даёт ФУНКЦИОНАЛЬНЫЙ jbroot (проверено на iPhone11,8 / 17.5.1).
//
//   Но preference-хуки выполняются В ЧУЖИХ процессах (Preferences/SpringBoard),
//   которые могут быть запущены из rootfs. Поэтому:
//    1. ищем маркер-файл (preference-key WFCEnvDefaultsKey) в известных местах;
//    2. иначе — перебором глоба .jbroot-* в Application-контейнерах;
//    3. иначе — rootless-префикс /var/jb (если bootstrap статический).
//
//   Результат КЭШИРУЕТСЯ на жизнь процесса (bootstrap не меняется без respring).
//
//   ВАЖНО: выбор места записи = "самый широкий из существующих" — rootfs-путь
//   /var/mobile/Library/Logs доступен всем процессам (уже sandbox-расширение
//   roothide), jbroot-копия служит для пакета/UI-приложения.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Директория, куда хуки пишут лог и зеркало конфига.
/// Расширенный sandbox уже даёт доступ к /var/mobile/Library/Logs в rootfs,
/// поэтому выбираем её приоритетно — иначе берём jbroot-эквивалент.
FOUNDATION_EXPORT NSString *WFCEnvLogDir(void);

/// Директория с зеркалом конфига (mirror.json).
FOUNDATION_EXPORT NSString *WFCEnvMirrorPath(void);

/// Директория с основным конфигом (config.json).
FOUNDATION_EXPORT NSString *WFCEnvMainPath(void);

/// Кэш HTTP-ответов провайдеров (WiGLE/OpenCelliD).
FOUNDATION_EXPORT NSString *WFCEnvCachePath(void);

/// Существующие jbroot-кандидаты (для диагностики и fallback).
FOUNDATION_EXPORT NSArray<NSString *> *WFCEnvCandidates(void);

/// Сбросить закэшированные пути (только для тестов).
FOUNDATION_EXPORT void WFCEnvResetCache(void);

NS_ASSUME_NONNULL_END
