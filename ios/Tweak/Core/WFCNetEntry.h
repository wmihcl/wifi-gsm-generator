//
//  WFCNetEntry.h
//  Одна запись сети (для currentNetwork и для scan list).
//
//  Модель сознательно плоская: NSSecureCoding + JSON-сериализация вручную,
//  чтобы контролировать round-trip (тест TestConfigRoundTrip).
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, WFCSecurityType) {
    WFCSecurityTypeOpen   = 0,
    WFCSecurityTypeWEP    = 1,
    WFCSecurityTypeWPA    = 2,
    WFCSecurityTypeWPA2   = 3,
    WFCSecurityTypeWPA3   = 4,
    WFCSecurityTypeWPA23  = 5,
};

@interface WFCNetEntry : NSObject <NSSecureCoding, NSCopying>

@property (nonatomic, copy)   NSString *ssid;
/// "aa:bb:cc:dd:ee:ff" в нижнем регистре
@property (nonatomic, copy)   NSString *bssid;
@property (nonatomic, assign) WFCSecurityType security;
/// -100..0
@property (nonatomic, assign) NSInteger rssi;
/// канал (1..165), 0 = неизвестен
@property (nonatomic, assign) NSInteger channel;
/// источник: "manual" | "wigle" | "generated"
@property (nonatomic, copy)   NSString *source;

+ (instancetype)entryWithSSID:(NSString *)ssid
                        bssid:(nullable NSString *)bssid
                     security:(WFCSecurityType)security;

+ (instancetype)fromDictionary:(NSDictionary *)dict;
- (NSDictionary *)toDictionary;

+ (NSString *)securityName:(WFCSecurityType)type;
+ (WFCSecurityType)securityFromName:(NSString *)name;

@end

NS_ASSUME_NONNULL_END
