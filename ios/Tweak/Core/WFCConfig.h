//
//  WFCConfig.h
//  Модель конфига. Сериализуется в JSON + NSSecureCoding.
//
//  ПОТОЛОК СЕТЕЙ (БАГ8):
//   «до 20» — это ПОТОЛОК, не цель. Конфиг допускает 0..20 записей
//   в extraNetworks. Ограничение применяется при сохранении (нормализация),
//   а синтез списка — WFCNetPlan (раздел «до 20»). Здесь только clamp.
//

#import <Foundation/Foundation.h>
#import "WFCNetEntry.h"

NS_ASSUME_NONNULL_BEGIN

/// Жёсткий потолок из ТЗ. Не "20 по умолчанию", а "не больше 20".
FOUNDATION_EXPORT const NSInteger WFCNetCeiling;
/// Максимальное число вышек, которое храним в конфиге.
FOUNDATION_EXPORT const NSInteger WFCTowerCeiling;

/// Слой «системный» (хуки в wifid) — по умолчанию ВЫКЛЮЧЕН.
typedef NS_ENUM(NSInteger, WFCLayerMask) {
    WFCLayerClient     = 1 << 0,   // Preferences / SpringBoard
    WFCLayerSystem     = 1 << 1,   // wifid — OПАСНО, default off
    WFCLayerGuard      = 1 << 2,   // защитный слой NEHotspot*
    WFCLayerTelephony  = 1 << 3,   // CoreTelephony (клиентский только)
};

@interface WFCConfig : NSObject <NSSecureCoding, NSCopying>

#pragma mark - master
@property (nonatomic, assign) BOOL enabled;                  // общий выключатель
@property (nonatomic, assign) BOOL diagnostic;               // [DIAG] в логе
@property (nonatomic, assign) NSUInteger layers;             // WFCLayerMask

#pragma mark - current network
@property (nonatomic, assign) BOOL spoofCurrent;
@property (nonatomic, copy)   NSString *currentSSID;
@property (nonatomic, copy)   NSString *currentBSSID;        // "aa:bb:..."
@property (nonatomic, assign) WFCSecurityType currentSecurity;

#pragma mark - additional networks (потолок 20)
@property (nonatomic, assign) BOOL spoofExtraNetworks;
@property (nonatomic, assign) BOOL hideRealNetworks;
@property (nonatomic, copy)   NSArray<WFCNetEntry *> *extraNetworks;  // 0..20

#pragma mark - autofill / providers
@property (nonatomic, copy)   NSString *wigleName;
@property (nonatomic, copy)   NSString *wigleToken;
@property (nonatomic, copy)   NSString *ocidToken;
@property (nonatomic, assign) double lastLat;
@property (nonatomic, assign) double lastLon;
/// Режим «использовать генератор, если нет ключей» — честная деградация.
@property (nonatomic, assign) BOOL allowGeneratorFallback;

#pragma mark - towers (эмуляция вышек, только клиенты)
@property (nonatomic, assign) BOOL spoofTowers;
@property (nonatomic, copy)   NSArray<NSDictionary *> *towerCells;    // 0..WFCTowerCeiling

#pragma mark - ctor
+ (instancetype)defaultConfig;

/// Нормализация: clamp extraNetworks (<=20), BSSID в lowercase, SSID trim.
- (void)normalize;

#pragma mark - coding
+ (nullable instancetype)fromDictionary:(NSDictionary *)dict;
- (NSDictionary *)toDictionary;

/// JSON round-trip через модель.
+ (nullable instancetype)fromJSONData:(NSData *)data error:(NSError **)error;
- (nullable NSData *)JSONDataWithError:(NSError **)error;

/// Быстрые геттеры
- (BOOL)layerEnabled:(WFCLayerMask)m;
- (BOOL)hasWigleCredentials;
- (BOOL)hasOcidToken;

@end

NS_ASSUME_NONNULL_END
