//
//  WFCWire.h
//  Единая точка подмены (ответ на БАГ1).
//
//  Каждый хук идёт через одну из функций ниже. Это гарантирует:
//   * ровно один набор правил (enabled/spoofCurrent/spoofExtraNetworks...),
//   * диагностику [DIAG] в одном месте — видно, КТО отдал реальный SSID,
//   * fail-safe: если WFCGuardIsLatched() → ничего не подменяем.
//
//  Функции возвращают либо подменённое значение, либо nil (значит "не трогать").
//

#import <Foundation/Foundation.h>
#import "WFCConfig.h"

NS_ASSUME_NONNULL_BEGIN

/// Подмена SSID для "текущей сети".
/// @param realValue реальный SSID из хука (может быть nil/empty)
/// @param origin    имя класса/метода-источника — для [DIAG]
/// Возвращает подмену или nil, если не надо менять.
FOUNDATION_EXPORT NSString *_Nullable WFCWireSSID(NSString *_Nullable realValue, NSString *origin);

/// Подмена BSSID (в UI iOS это NSString "aa:bb:...").
FOUNDATION_EXPORT NSString *_Nullable WFCWireBSSID(NSString *_Nullable realValue, NSString *origin);

/// Подмена BSSID в NSData-форме (CoreWLAN bssid возвращает NSData).
FOUNDATION_EXPORT NSData *_Nullable WFCWireBSSIDData(NSData *_Nullable realValue, NSString *origin);

/// Подмена CFDictionary из CNCopyCurrentNetworkInfo().
/// Никогда не мутирует исходный dict (БАГ2: демон владеет оригиналом).
/// Возвращает НОВЫЙ immutable-словарь с SSID/BSSID, остальные ключи
/// копируются из realDict.
FOUNDATION_EXPORT NSDictionary *_Nullable WFCWireCNInfo(NSDictionary *_Nullable realInfo, NSString *origin);

/// Подмена словаря/объекта CurrentNetwork (WiFiKit / Preferences).
FOUNDATION_EXPORT id _Nullable WFCWireNetworkObject(id _Nullable realObj, NSString *origin);

/// "Скрыть реальную сеть?" — используется для фильтрации scan list.
FOUNDATION_EXPORT BOOL WFCShouldHideRealNetworks(void);

/// Проверка: включён ли клиентский слой и общий мастер-переключатель.
FOUNDATION_EXPORT BOOL WFCWireIsActive(void);

/// Принудительно сбросить кеш конфига, если он «просрочен» (mtime изменился).
FOUNDATION_EXPORT void WFCWireRefreshIfNeeded(void);

NS_ASSUME_NONNULL_END
