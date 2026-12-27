//
//  WFCPreferencesHooks.h
//  Клиентский слой: hooks для Preferences.app
//
//  Стратегия (БАГ1): хуки ставятся ОТДЕЛЬНО на каждый класс, реализация обёрнута
//  через WFCGuardRun(...). Классы, которых нет на данной прошивке,
//  молча регистрируются через objc_getClass() проверку — хуки не падают.
//
//  Список плагинов Windows/Preferences для Wi-Fi на iOS 17.5.x:
//    WiFiKitUI.framework:
//        WFScanRecord          - ssid, - bssid
//        WFNetworkRow          - networkName, - subtitle
//        WFCurrentNetworkView  - displayName
//        WFNetworkListController - currentNetworkName
//    WiFiSettingsKit.framework:
//        WFNetworkCell, WFNetworkInfoView
//    Preferences.framework:
//        ps_wifi*-классы контроллера Wi-Fi странички (PSWifi*)
//    CoreWLAN (не подключён в Preferences, но используется в сторонних):
//        CWInterface - ssid, - bssid
//    CaptiveNetwork (C):
//        CNCopyCurrentNetworkInfo
//
//  Шаги проверки (см. README, раздел 4) — сначала логируем, потом подменяем.
//

#import <Foundation/Foundation.h>

FOUNDATION_EXPORT void WFCPreferencesHooksInstall(void);

/// Диагностика: снимает «слепок» текущий — есть ли класс в runtime.
FOUNDATION_EXPORT NSDictionary<NSString *, NSNumber *> *WFCPreferencesHookProbe(void);
