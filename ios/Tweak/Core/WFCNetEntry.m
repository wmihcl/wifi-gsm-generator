//
//  WFCNetEntry.m
//

#import "WFCNetEntry.h"

@implementation WFCNetEntry

+ (BOOL)supportsSecureCoding { return YES; }

+ (instancetype)entryWithSSID:(NSString *)ssid
                        bssid:(nullable NSString *)bssid
                     security:(WFCSecurityType)security {
    WFCNetEntry *e = [self new];
    e.ssid = ssid ?: @"";
    e.bssid = (bssid ?: @"").lowercaseString;
    e.security = security;
    e.rssi = -60;
    e.channel = 6;
    e.source = @"manual";
    return e;
}

- (id)copyWithZone:(NSZone *)zone {
    WFCNetEntry *c = [[[self class] allocWithZone:zone] init];
    c.ssid = _ssid;
    c.bssid = _bssid;
    c.security = _security;
    c.rssi = _rssi;
    c.channel = _channel;
    c.source = _source;
    return c;
}

#pragma mark - Coding

- (instancetype)initWithCoder:(NSCoder *)coder {
    if ((self = [super init])) {
        _ssid     = [[coder decodeObjectOfClass:[NSString class] forKey:@"ssid"] copy] ?: @"";
        _bssid    = [[coder decodeObjectOfClass:[NSString class] forKey:@"bssid"] copy] ?: @"";
        _security = (WFCSecurityType)[coder decodeIntegerForKey:@"security"];
        _rssi     = [coder decodeIntegerForKey:@"rssi"];
        _channel  = [coder decodeIntegerForKey:@"channel"];
        _source   = [[coder decodeObjectOfClass:[NSString class] forKey:@"source"] copy] ?: @"manual";
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:_ssid forKey:@"ssid"];
    [coder encodeObject:_bssid forKey:@"bssid"];
    [coder encodeInteger:_security forKey:@"security"];
    [coder encodeInteger:_rssi forKey:@"rssi"];
    [coder encodeInteger:_channel forKey:@"channel"];
    [coder encodeObject:_source forKey:@"source"];
}

#pragma mark - JSON

+ (instancetype)fromDictionary:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    WFCNetEntry *e = [self new];
    e.ssid     = [dict[@"ssid"] isKindOfClass:[NSString class]] ? dict[@"ssid"] : @"";
    e.bssid    = [dict[@"bssid"] isKindOfClass:[NSString class]] ? [dict[@"bssid"] lowercaseString] : @"";
    e.security = [self securityFromName:[dict[@"security"] isKindOfClass:[NSString class]] ? dict[@"security"] : @""];
    e.rssi     = [dict[@"rssi"] respondsToSelector:@selector(integerValue)]     ? [dict[@"rssi"] integerValue]     : -60;
    e.channel  = [dict[@"channel"] respondsToSelector:@selector(integerValue)]  ? [dict[@"channel"] integerValue]  : 6;
    e.source   = [dict[@"source"] isKindOfClass:[NSString class]] ? dict[@"source"] : @"manual";
    return e;
}

- (NSDictionary *)toDictionary {
    return @{
        @"ssid":     _ssid ?: @"",
        @"bssid":    _bssid ?: @"",
        @"security": [WFCNetEntry securityName:_security],
        @"rssi":     @(_rssi),
        @"channel":  @(_channel),
        @"source":   _source ?: @"manual",
    };
}

#pragma mark - security mapping

+ (NSString *)securityName:(WFCSecurityType)type {
    switch (type) {
        case WFCSecurityTypeOpen:  return @"Open";
        case WFCSecurityTypeWEP:   return @"WEP";
        case WFCSecurityTypeWPA:   return @"WPA";
        case WFCSecurityTypeWPA2:  return @"WPA2";
        case WFCSecurityTypeWPA3:  return @"WPA3";
        case WFCSecurityTypeWPA23: return @"WPA2/WPA3";
    }
    return @"WPA2";
}

+ (WFCSecurityType)securityFromName:(NSString *)name {
    NSString *u = [name uppercaseString];
    if ([u hasPrefix:@"OPEN"] || u.length == 0) return WFCSecurityTypeOpen;
    if ([u hasPrefix:@"WEP"])                    return WFCSecurityTypeWEP;
    if ([u containsString:@"WPA2/WPA3"] || [u containsString:@"WPA3/WPA2"]) return WFCSecurityTypeWPA23;
    if ([u hasPrefix:@"WPA3"])                   return WFCSecurityTypeWPA3;
    if ([u hasPrefix:@"WPA2"])                   return WFCSecurityTypeWPA2;
    if ([u hasPrefix:@"WPA"])                    return WFCSecurityTypeWPA;
    // "WPA2/WPA3" был проверен выше, но чистый "WPA2" — это WPA2
    return WFCSecurityTypeWPA2;
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<%@@%p ssid=%@ bssid=%@ sec=%@ rssi=%ld src=%@>",
            NSStringFromClass(self.class), self,
            _ssid, _bssid, [WFCNetEntry securityName:_security], (long)_rssi, _source];
}

@end
