//
//  WFCConfig.m
//

#import "WFCConfig.h"
#import "WFCLog.h"

const NSInteger WFCNetCeiling    = 20;
const NSInteger WFCTowerCeiling  = 30;

@implementation WFCConfig

#pragma mark - ctor

+ (instancetype)defaultConfig {
    WFCConfig *c = [self new];
    c.enabled             = NO;
    c.diagnostic          = NO;
    c.layers              = WFCLayerClient;     // system off by default
    c.spoofCurrent        = NO;
    c.currentSSID         = @"";
    c.currentBSSID        = @"";
    c.currentSecurity     = WFCSecurityTypeWPA2;
    c.spoofExtraNetworks  = NO;
    c.hideRealNetworks    = NO;
    c.extraNetworks       = @[];
    c.wigleName           = @"";
    c.wigleToken          = @"";
    c.ocidToken           = @"";
    c.lastLat             = 0;
    c.lastLon             = 0;
    c.allowGeneratorFallback = YES;
    c.spoofTowers         = NO;
    c.towerCells          = @[];
    return c;
}

+ (BOOL)supportsSecureCoding { return YES; }

#pragma mark - normalize

/// Нормализация BSSID: "AA-BB-CC-DD-EE-FF" / "aabb.ccdd.eeff" → "aa:bb:cc:dd:ee:ff"
static NSString *WFCNormalizeBSSID(NSString *raw) {
    if (!raw.length) return @"";
    NSMutableString *hex = [NSMutableString string];
    for (NSUInteger i = 0; i < raw.length; i++) {
        unichar ch = [raw characterAtIndex:i];
        if ((ch >= '0' && ch <= '9') ||
            (ch >= 'a' && ch <= 'f') ||
            (ch >= 'A' && ch <= 'F')) {
            [hex appendFormat:@"%C", ch];
        }
    }
    if (hex.length != 12) return raw.lowercaseString;
    NSMutableArray *parts = [NSMutableArray arrayWithCapacity:6];
    for (NSUInteger i = 0; i < 12; i += 2) {
        [parts addObject:[hex substringWithRange:NSMakeRange(i, 2)].lowercaseString];
    }
    return [parts componentsJoinedByString:@":"];
}

- (void)normalize {
    self.currentSSID  = [self.currentSSID stringByTrimmingCharactersInSet:
                         [NSCharacterSet whitespaceAndNewlineCharacterSet]] ?: @"";
    self.currentBSSID = WFCNormalizeBSSID(self.currentBSSID);

    // потолок сетей (БАГ8 — clamp, а не "дополнить до 20")
    NSMutableArray<WFCNetEntry *> *nets = [NSMutableArray array];
    NSInteger limit = MIN((NSInteger)self.extraNetworks.count, WFCNetCeiling);
    for (NSInteger i = 0; i < limit; i++) {
        WFCNetEntry *src = self.extraNetworks[(NSUInteger)i];
        if (![src isKindOfClass:[WFCNetEntry class]]) continue;
        WFCNetEntry *copy = [src copy];
        copy.ssid  = [copy.ssid stringByTrimmingCharactersInSet:
                      [NSCharacterSet whitespaceAndNewlineCharacterSet]] ?: @"";
        copy.bssid = WFCNormalizeBSSID(copy.bssid);
        [nets addObject:copy];
    }
    self.extraNetworks = nets;

    NSArray<NSDictionary *> *cells = self.towerCells ?: @[];
    if ((NSInteger)cells.count > WFCTowerCeiling) {
        self.towerCells = [cells subarrayWithRange:NSMakeRange(0, (NSUInteger)WFCTowerCeiling)];
    }

    self.wigleName  = self.wigleName  ?: @"";
    self.wigleToken = self.wigleToken ?: @"";
    self.ocidToken  = self.ocidToken  ?: @"";
}

#pragma mark - getters

- (BOOL)layerEnabled:(WFCLayerMask)m { return (self.layers & m) != 0; }
- (BOOL)hasWigleCredentials { return self.wigleName.length > 0 && self.wigleToken.length > 0; }
- (BOOL)hasOcidToken        { return self.ocidToken.length > 0; }

#pragma mark - copy

- (id)copyWithZone:(NSZone *)zone {
    WFCConfig *c = [[[self class] allocWithZone:zone] init];
    c.enabled            = _enabled;
    c.diagnostic         = _diagnostic;
    c.layers             = _layers;
    c.spoofCurrent       = _spoofCurrent;
    c.currentSSID        = _currentSSID;
    c.currentBSSID       = _currentBSSID;
    c.currentSecurity    = _currentSecurity;
    c.spoofExtraNetworks = _spoofExtraNetworks;
    c.hideRealNetworks   = _hideRealNetworks;
    c.extraNetworks      = _extraNetworks;
    c.wigleName          = _wigleName;
    c.wigleToken         = _wigleToken;
    c.ocidToken          = _ocidToken;
    c.lastLat            = _lastLat;
    c.lastLon            = _lastLon;
    c.allowGeneratorFallback = _allowGeneratorFallback;
    c.spoofTowers        = _spoofTowers;
    c.towerCells         = _towerCells;
    return c;
}

#pragma mark - Coding

- (instancetype)initWithCoder:(NSCoder *)coder {
    if ((self = [super init])) {
        _enabled           = [coder decodeBoolForKey:@"enabled"];
        _diagnostic        = [coder decodeBoolForKey:@"diagnostic"];
        _layers            = (NSUInteger)[coder decodeIntegerForKey:@"layers"];
        _spoofCurrent      = [coder decodeBoolForKey:@"spoofCurrent"];
        _currentSSID       = [[coder decodeObjectOfClass:[NSString class] forKey:@"currentSSID"] copy] ?: @"";
        _currentBSSID      = [[coder decodeObjectOfClass:[NSString class] forKey:@"currentBSSID"] copy] ?: @"";
        _currentSecurity   = (WFCSecurityType)[coder decodeIntegerForKey:@"currentSecurity"];
        _spoofExtraNetworks= [coder decodeBoolForKey:@"spoofExtraNetworks"];
        _hideRealNetworks  = [coder decodeBoolForKey:@"hideRealNetworks"];

        NSSet *classes = [NSSet setWithObjects:[NSArray class], [WFCNetEntry class], nil];
        _extraNetworks = [coder decodeObjectOfClasses:classes forKey:@"extraNetworks"] ?: @[];

        _wigleName         = [[coder decodeObjectOfClass:[NSString class] forKey:@"wigleName"] copy] ?: @"";
        _wigleToken        = [[coder decodeObjectOfClass:[NSString class] forKey:@"wigleToken"] copy] ?: @"";
        _ocidToken         = [[coder decodeObjectOfClass:[NSString class] forKey:@"ocidToken"] copy] ?: @"";
        _lastLat           = [coder decodeDoubleForKey:@"lastLat"];
        _lastLon           = [coder decodeDoubleForKey:@"lastLon"];
        _allowGeneratorFallback = [coder decodeBoolForKey:@"allowGeneratorFallback"];

        _spoofTowers       = [coder decodeBoolForKey:@"spoofTowers"];
        NSSet *dclasses = [NSSet setWithObjects:[NSArray class], [NSDictionary class], [NSString class], [NSNumber class], nil];
        _towerCells        = [coder decodeObjectOfClasses:dclasses forKey:@"towerCells"] ?: @[];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeBool:_enabled forKey:@"enabled"];
    [coder encodeBool:_diagnostic forKey:@"diagnostic"];
    [coder encodeInteger:(NSInteger)_layers forKey:@"layers"];
    [coder encodeBool:_spoofCurrent forKey:@"spoofCurrent"];
    [coder encodeObject:_currentSSID forKey:@"currentSSID"];
    [coder encodeObject:_currentBSSID forKey:@"currentBSSID"];
    [coder encodeInteger:_currentSecurity forKey:@"currentSecurity"];
    [coder encodeBool:_spoofExtraNetworks forKey:@"spoofExtraNetworks"];
    [coder encodeBool:_hideRealNetworks forKey:@"hideRealNetworks"];
    [coder encodeObject:_extraNetworks forKey:@"extraNetworks"];
    [coder encodeObject:_wigleName forKey:@"wigleName"];
    [coder encodeObject:_wigleToken forKey:@"wigleToken"];
    [coder encodeObject:_ocidToken forKey:@"ocidToken"];
    [coder encodeDouble:_lastLat forKey:@"lastLat"];
    [coder encodeDouble:_lastLon forKey:@"lastLon"];
    [coder encodeBool:_allowGeneratorFallback forKey:@"allowGeneratorFallback"];
    [coder encodeBool:_spoofTowers forKey:@"spoofTowers"];
    [coder encodeObject:_towerCells forKey:@"towerCells"];
}

#pragma mark - JSON

+ (nullable instancetype)fromDictionary:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return nil;
    WFCConfig *c = [self defaultConfig];

#define BOOL_OR(key, dflt) ([dict[key] respondsToSelector:@selector(boolValue)] ? [dict[key] boolValue] : (dflt))
#define STR_OR(key, dflt)  ([dict[key] isKindOfClass:[NSString class]] ? dict[key] : (dflt))
#define NUM_OR(key, dflt)  ([dict[key] respondsToSelector:@selector(integerValue)] ? [dict[key] integerValue] : (dflt))
#define DBL_OR(key, dflt)  ([dict[key] respondsToSelector:@selector(doubleValue)] ? [dict[key] doubleValue] : (dflt))

    c.enabled            = BOOL_OR(@"enabled", NO);
    c.diagnostic         = BOOL_OR(@"diagnostic", NO);
    c.layers             = (NSUInteger)NUM_OR(@"layers", WFCLayerClient);
    c.spoofCurrent       = BOOL_OR(@"spoofCurrent", NO);
    c.currentSSID        = STR_OR(@"currentSSID", @"");
    c.currentBSSID       = STR_OR(@"currentBSSID", @"");
    c.currentSecurity    = (WFCSecurityType)NUM_OR(@"currentSecurity", WFCSecurityTypeWPA2);
    c.spoofExtraNetworks = BOOL_OR(@"spoofExtraNetworks", NO);
    c.hideRealNetworks   = BOOL_OR(@"hideRealNetworks", NO);

    id nets = dict[@"extraNetworks"];
    if ([nets isKindOfClass:[NSArray class]]) {
        NSMutableArray *parsed = [NSMutableArray array];
        for (id n in nets) {
            WFCNetEntry *e = [WFCNetEntry fromDictionary:n];
            if (e) [parsed addObject:e];
        }
        c.extraNetworks = parsed;
    }

    c.wigleName          = STR_OR(@"wigleName", @"");
    c.wigleToken         = STR_OR(@"wigleToken", @"");
    c.ocidToken          = STR_OR(@"ocidToken", @"");
    c.lastLat            = DBL_OR(@"lastLat", 0);
    c.lastLon            = DBL_OR(@"lastLon", 0);
    c.allowGeneratorFallback = BOOL_OR(@"allowGeneratorFallback", YES);
    c.spoofTowers        = BOOL_OR(@"spoofTowers", NO);

    id towers = dict[@"towerCells"];
    if ([towers isKindOfClass:[NSArray class]]) {
        NSMutableArray *parsed = [NSMutableArray array];
        for (id t in towers) if ([t isKindOfClass:[NSDictionary class]]) [parsed addObject:t];
        c.towerCells = parsed;
    }

#undef BOOL_OR
#undef STR_OR
#undef NUM_OR
#undef DBL_OR

    [c normalize];
    return c;
}

- (NSDictionary *)toDictionary {
    NSMutableArray *nets = [NSMutableArray arrayWithCapacity:self.extraNetworks.count];
    for (WFCNetEntry *e in self.extraNetworks) [nets addObject:[e toDictionary]];

    return @{
        @"version":             @1,
        @"enabled":             @(_enabled),
        @"diagnostic":          @(_diagnostic),
        @"layers":              @(_layers),
        @"spoofCurrent":        @(_spoofCurrent),
        @"currentSSID":         _currentSSID ?: @"",
        @"currentBSSID":        _currentBSSID ?: @"",
        @"currentSecurity":     @(_currentSecurity),
        @"spoofExtraNetworks":  @(_spoofExtraNetworks),
        @"hideRealNetworks":    @(_hideRealNetworks),
        @"extraNetworks":       nets,
        @"wigleName":           _wigleName ?: @"",
        @"wigleToken":          _wigleToken ?: @"",
        @"ocidToken":           _ocidToken ?: @"",
        @"lastLat":             @(_lastLat),
        @"lastLon":             @(_lastLon),
        @"allowGeneratorFallback": @(_allowGeneratorFallback),
        @"spoofTowers":         @(_spoofTowers),
        @"towerCells":          _towerCells ?: @[],
    };
}

+ (nullable instancetype)fromJSONData:(NSData *)data error:(NSError **)error {
    if (!data.length) {
        if (error) *error = [NSError errorWithDomain:@"WFCConfig" code:1 userInfo:@{NSLocalizedDescriptionKey: @"empty JSON"}];
        return nil;
    }
    id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:error];
    if (![obj isKindOfClass:[NSDictionary class]]) {
        if (error && !*error) *error = [NSError errorWithDomain:@"WFCConfig" code:2 userInfo:@{NSLocalizedDescriptionKey: @"root is not dictionary"}];
        return nil;
    }
    return [self fromDictionary:obj];
}

- (nullable NSData *)JSONDataWithError:(NSError **)error {
    [self normalize];
    return [NSJSONSerialization dataWithJSONObject:[self toDictionary]
                                           options:(NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys)
                                             error:error];
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<WFCConfig enabled=%d spoofCur=%d ssid=%@ nets=%lu towers=%lu layers=%lu>",
            _enabled, _spoofCurrent, _currentSSID,
            (unsigned long)_extraNetworks.count,
            (unsigned long)_towerCells.count,
            (unsigned long)_layers];
}

@end
