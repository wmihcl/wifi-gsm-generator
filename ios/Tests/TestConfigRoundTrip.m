//
//  TestConfigRoundTrip.m
//  Round-trip JSON -> object -> JSON через модель конфига.
//  Также проверяем БАГ8 здесь (clamp сетей), т.к. это чистая модель.
//

#import "WFCTest.h"
#import "../Tweak/Core/WFCConfig.h"
#import "../Tweak/Core/WFCNetEntry.h"

static WFCConfig *WFCMakeRichConfig(void) {
    WFCConfig *c = [WFCConfig defaultConfig];
    c.enabled = YES;
    c.diagnostic = YES;
    c.layers = WFCLayerClient | WFCLayerGuard;
    c.spoofCurrent = YES;
    c.currentSSID = @"CafeGuest";
    c.currentBSSID = @"02:AB:cd:EF:00:11";        // намеренно грязный формат
    c.currentSecurity = WFCSecurityTypeWPA3;
    c.spoofExtraNetworks = YES;
    c.hideRealNetworks = YES;

    NSMutableArray *nets = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        WFCNetEntry *e = [WFCNetEntry entryWithSSID:[NSString stringWithFormat:@"Extra_%d", i]
                                               bssid:[NSString stringWithFormat:@"02:00:00:00:00:%02X", i]
                                            security:WFCSecurityTypeWPA2];
        e.rssi = -55 - i;
        e.channel = 11;
        e.source = @"generated";
        [nets addObject:e];
    }
    c.extraNetworks = nets;

    c.wigleName = @"user";
    c.wigleToken = @"tok";
    c.ocidToken = @"ocid";
    c.lastLat = 37.6173;
    c.lastLon = -122.4194;
    c.spoofTowers = YES;
    c.towerCells = @[ @{@"mcc": @310, @"mnc": @260, @"lac": @1234, @"cid": @5678, @"radio": @"LTE"} ];
    return c;
}

void WFCTestConfigRoundTrip(void) {
    WFC_SUITE("ConfigRoundTrip");

    WFCConfig *src = WFCMakeRichConfig();
    [src normalize];

    // нормализация BSSID
    WFC_TEST("normalize BSSID lowercase colon",
             [src.currentBSSID isEqualToString:@"02:ab:cd:ef:00:11"]);

    NSError *err = nil;
    NSData *json = [src JSONDataWithError:&err];
    WFC_TEST("JSON encode", json.length > 0 && err == nil);

    WFCConfig *dst = [WFCConfig fromJSONData:json error:&err];
    WFC_TEST("JSON decode", dst != nil && err == nil);

    WFC_TEST("roundtrip enabled", dst.enabled == src.enabled);
    WFC_TEST("roundtrip diagnostic", dst.diagnostic == src.diagnostic);
    WFC_TEST("roundtrip layers", dst.layers == src.layers);
    WFC_TEST("roundtrip currentSSID", [dst.currentSSID isEqualToString:src.currentSSID]);
    WFC_TEST("roundtrip currentBSSID", [dst.currentBSSID isEqualToString:src.currentBSSID]);
    WFC_TEST("roundtrip currentSecurity", dst.currentSecurity == src.currentSecurity);
    WFC_TEST("roundtrip hideReal", dst.hideRealNetworks == src.hideRealNetworks);
    WFC_TEST("roundtrip extra count", dst.extraNetworks.count == 5);
    WFC_TEST("roundtrip wigleName", [dst.wigleName isEqualToString:@"user"]);
    WFC_TEST("roundtrip ocidToken", [dst.ocidToken isEqualToString:@"ocid"]);
    WFC_TEST("roundtrip lat", fabs(dst.lastLat - src.lastLat) < 1e-9);
    WFC_TEST("roundtrip lon", fabs(dst.lastLon - src.lastLon) < 1e-9);
    WFC_TEST("roundtrip towers", dst.towerCells.count == 1);

    // JSON должен быть стабилен (сортированные ключи → байт-в-байт)
    NSData *json2 = [dst JSONDataWithError:&err];
    WFC_TEST("JSON idempotent", [json isEqualToData:json2]);

    // ---- БАГ8: потолок сетей (clamp, не "дополнить")
    WFCConfig *big = [WFCConfig defaultConfig];
    NSMutableArray *many = [NSMutableArray array];
    for (int i = 0; i < 40; i++)
        [many addObject:[WFCNetEntry entryWithSSID:[NSString stringWithFormat:@"N%d", i]
                                             bssid:@"02:00:00:00:00:01"
                                          security:WFCSecurityTypeOpen]];
    big.extraNetworks = many;
    [big normalize];
    WFC_TEST("40 networks clamped to 20", big.extraNetworks.count == 20);
    WFC_TEST("first 20 preserved", [big.extraNetworks.firstObject.ssid isEqualToString:@"N0"] &&
                                    [big.extraNetworks.lastObject.ssid isEqualToString:@"N19"]);

    WFCConfig *empty = [WFCConfig defaultConfig];
    [empty normalize];
    WFC_TEST("0 networks stays 0", empty.extraNetworks.count == 0);

    // сеть с пустым SSID допустима на уровне модели, но нормализуется
    WFCConfig *one = [WFCConfig defaultConfig];
    one.extraNetworks = @[ [WFCNetEntry entryWithSSID:@" " bssid:@"" security:WFCSecurityTypeOpen] ];
    [one normalize];
    WFC_TEST("1 network trimmed SSID", one.extraNetworks.count == 1 &&
                                        [one.extraNetworks[0].ssid isEqualToString:@""]);

    // BSSID garbage → сохраняется как lowercase (для ручных значений «как есть»)
    WFCNetEntry *weird = [WFCNetEntry entryWithSSID:@"x" bssid:@"NOT-A-MAC" security:WFCSecurityTypeOpen];
    WFC_TEST("bssid garbage tolerated", weird.bssid.length > 0);
}
