//
//  TestRecordFactory.m
//  Проверяет, что созданные WFNetworkScanRecord переживают NSSet.
//  Именно здесь падал Preferences: [NSSet setWithSet:<networks>].
//

#import "WFCTest.h"
#import "../Tweak/Core/WFCScanRecordFactory.h"
#import "../Tweak/Core/WFCNetEntry.h"
#import <objc/runtime.h>

void WFCTestRecordFactory(void) {
    WFC_SUITE("RecordFactory — NSSet-совместимость");

    BOOL avail = WFCScanRecordFactoryAvailable();
    fprintf(stdout, "  factory available = %d\n", (int)avail);
    WFC_TEST("фабрика доступна", avail);
    if (!avail) return;

    WFCNetEntry *e = [WFCNetEntry entryWithSSID:@"TestNet_1"
                                          bssid:@"02:00:00:00:00:0A"
                                       security:WFCSecurityTypeWPA2];
    id rec = WFCScanRecordMakeFromEntry(e);
    fprintf(stdout, "  record = %p\n", rec);
    WFC_TEST("запись создана", rec != nil);
    if (!rec) return;

    // 1) ssid действительно тот, что задавали
    NSString *ssid = [rec valueForKey:@"ssid"];
    fprintf(stdout, "  ssid = %s\n", ssid.UTF8String ?: "(nil)");
    WFC_TEST("ssid установлен", [ssid isEqualToString:@"TestNet_1"]);

    // 2) bssid
    NSString *bssid = [rec valueForKey:@"bssid"];
    WFC_TEST("bssid установлен", [bssid isEqualToString:@"02:00:00:00:00:0A"]);

    // 3) hash не бросает
    @try {
        NSUInteger h = [rec hash];
        fprintf(stdout, "  hash = %lu\n", (unsigned long)h);
        WFC_TEST("hash не бросает", YES);
    } @catch (NSException *ex) {
        fprintf(stdout, "  hash THREW %s: %s\n",
                ex.name.UTF8String, ex.reason.UTF8String ?: "-");
        WFC_TEST("hash не бросает", NO);
    }

    // 4) isEqual:self
    @try {
        BOOL eq = [rec isEqual:rec];
        WFC_TEST("isEqual:self == YES", eq);
    } @catch (NSException *ex) {
        fprintf(stdout, "  isEqual THREW %s: %s\n",
                ex.name.UTF8String, ex.reason.UTF8String ?: "-");
        WFC_TEST("isEqual:self == YES", NO);
    }

    // 5) ГЛАВНОЕ: NSSet setWithSet: (то, что делает Preferences)
    NSArray *one = @[rec];
    @try {
        NSSet *s = [NSSet setWithSet:(NSSet *)one];
        fprintf(stdout, "  setWithSet count = %lu\n", (unsigned long)s.count);
        WFC_TEST("NSSet setWithSet: не бросает", YES);
    } @catch (NSException *ex) {
        fprintf(stdout, "  setWithSet THREW %s: %s\n",
                ex.name.UTF8String, ex.reason.UTF8String ?: "-");
        WFC_TEST("NSSet setWithSet: не бросает", NO);
    }

    // 6) несколько записей вместе
    NSMutableArray *many = [NSMutableArray array];
    for (int i = 0; i < 3; i++) {
        WFCNetEntry *x = [WFCNetEntry entryWithSSID:[NSString stringWithFormat:@"N%d", i]
                                              bssid:@"02:00:00:00:00:11"
                                           security:WFCSecurityTypeOpen];
        id r = WFCScanRecordMakeFromEntry(x);
        if (r) [many addObject:r];
    }
    fprintf(stdout, "  many count = %lu\n", (unsigned long)many.count);
    @try {
        NSSet *s = [NSSet setWithSet:(NSSet *)many];
        fprintf(stdout, "  setWithSet(3) count = %lu\n", (unsigned long)s.count);
        WFC_TEST("NSSet(3 записи) не бросает", YES);
    } @catch (NSException *ex) {
        fprintf(stdout, "  setWithSet(3) THREW %s: %s\n",
                ex.name.UTF8String, ex.reason.UTF8String ?: "-");
        WFC_TEST("NSSet(3 записи) не бросает", NO);
    }

    // 7) сортировка (Preferences сортирует по ssid)
    @try {
        NSArray *sorted = [many sortedArrayUsingSelector:@selector(compare:)];
        fprintf(stdout, "  sorted count = %lu\n", (unsigned long)sorted.count);
        WFC_TEST("сортировка не бросает", YES);
    } @catch (NSException *ex) {
        fprintf(stdout, "  sort THREW %s: %s\n",
                ex.name.UTF8String, ex.reason.UTF8String ?: "-");
        WFC_TEST("сортировка не бросает", NO);
    }
}
