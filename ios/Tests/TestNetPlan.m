//
//  TestNetPlan.m
//  БАГ8: «до 20 сетей» = ПОТОЛОК, не цель.
//  Тесты ровно на границы из ТЗ: 0, 1, 5, 6, 20, 40.
//

#import "WFCTest.h"
#import "../Tweak/Core/WFCNetPlan.h"

// Простая «запись сети» для теста — только ssid/bssid, как у WFNetworkScanRecord.
@interface WFCStubNet : NSObject
@property (nonatomic, copy) NSString *ssid;
@property (nonatomic, copy) NSString *bssid;
@end
@implementation WFCStubNet @end

static NSArray *WFCMakeReal(int n) {
    NSMutableArray *a = [NSMutableArray array];
    for (int i = 0; i < n; i++) {
        WFCStubNet *s = [WFCStubNet new];
        s.ssid  = [NSString stringWithFormat:@"Real_%02d", i];
        s.bssid = [NSString stringWithFormat:@"aa:bb:cc:00:00:%02x", i];
        [a addObject:s];
    }
    return a;
}

static NSArray *WFCMakeExtra(int n) {
    NSMutableArray *a = [NSMutableArray array];
    for (int i = 0; i < n; i++) {
        [a addObject:[WFCNetEntry entryWithSSID:[NSString stringWithFormat:@"Mine_%02d", i]
                                          bssid:@"02:00:00:00:00:01"
                                       security:WFCSecurityTypeWPA2]];
    }
    return a;
}

void WFCTestNetPlan(void) {
    WFC_SUITE("NetPlan — потолок (БАГ8)");

    // ---- чистая функция счёта
    WFC_TEST("count(0)  == 0",  WFCNetPlanScanCount(0)  == 0);
    WFC_TEST("count(1)  == 0",  WFCNetPlanScanCount(1)  == 0);
    WFC_TEST("count(5)  == 4",  WFCNetPlanScanCount(5)  == 4);
    WFC_TEST("count(6)  == 5",  WFCNetPlanScanCount(6)  == 5);
    WFC_TEST("count(20) == 19", WFCNetPlanScanCount(20) == 19);
    WFC_TEST("count(21) == 20", WFCNetPlanScanCount(21) == 20);
    WFC_TEST("count(40) == 20", WFCNetPlanScanCount(40) == 20);
    WFC_TEST("count(-3) == 0",  WFCNetPlanScanCount(-3) == 0);

    WFC_SUITE("NetPlan — список реальных сетей");

    // 0 найдено → 0 сетей
    NSArray *r0 = WFCNetPlanScanList(@[], nil, @[], NO);
    WFC_TEST("0 найдено -> 0 в списке", r0.count == 0);

    // 1 найдена (и это текущая) → 0 в списке
    NSArray *r1 = WFCMakeReal(1);
    NSArray *l1 = WFCNetPlanScanList(r1, r1.firstObject, @[], NO);
    WFC_TEST("1 найдена (connected) -> 0 в списке", l1.count == 0);

    // 5 найдено, первая — текущая → 4 в списке
    NSArray *r5 = WFCMakeReal(5);
    NSArray *l5 = WFCNetPlanScanList(r5, r5.firstObject, @[], NO);
    WFC_TEST("5 найдено -> 4 в списке", l5.count == 4);

    // 6 найдено → 5
    NSArray *r6 = WFCMakeReal(6);
    NSArray *l6 = WFCNetPlanScanList(r6, r6.firstObject, @[], NO);
    WFC_TEST("6 найдено -> 5 в списке", l6.count == 5);

    // 20 → 19
    NSArray *r20 = WFCMakeReal(20);
    NSArray *l20 = WFCNetPlanScanList(r20, r20.firstObject, @[], NO);
    WFC_TEST("20 найдено -> 19 в списке", l20.count == 19);

    // 40 → обрезка до 20
    NSArray *r40 = WFCMakeReal(40);
    NSArray *l40 = WFCNetPlanScanList(r40, r40.firstObject, @[], NO);
    WFC_TEST("40 найдено -> 20 в списке (обрезка)", l40.count == 20);

    // текущая сеть не дублируется в списке
    BOOL hasConnected = NO;
    for (id e in l5) if ([e ssid] && [[e ssid] isEqualToString:@"Real_00"]) hasConnected = YES;
    WFC_TEST("подключённая не дублируется", hasConnected == NO);

    WFC_SUITE("NetPlan — скрытие реальных сетей");

    NSArray *hidden = WFCNetPlanScanList(r20, nil, @[], YES);
    WFC_TEST("hideReal: 20 реальных -> 0", hidden.count == 0);

    NSArray *mixed = WFCNetPlanScanList(r20, nil, WFCMakeExtra(3), YES);
    WFC_TEST("hideReal + 3 своих -> 3", mixed.count == 3);

    WFC_TEST("hideReal + 0 своих -> 0", WFCNetPlanScanList(r20, nil, @[], YES).count == 0);

    WFC_SUITE("NetPlan — свои сети + реальные");

    NSArray *extra3 = WFCMakeExtra(3);
    NSArray *withExtra = WFCNetPlanScanList(r5, r5.firstObject, extra3, NO);
    // 3 своих + (5-1) реальных = 7, потолок не достигнут
    WFC_TEST("3 своих + 4 реальных = 7", withExtra.count == 7);
    WFC_TEST("свои идут первыми", [[withExtra[0] ssid] isEqualToString:@"Mine_00"]);

    // свои сети тоже под потолком
    NSArray *extra40 = WFCMakeExtra(40);
    NSArray *extraCapped = WFCNetPlanScanList(@[], nil, extra40, NO);
    WFC_TEST("40 своих -> 20 (потолок)", extraCapped.count == 20);

    // реальные не пролезают сверх потолка вместе с своими
    NSArray *extra25 = WFCMakeExtra(25);
    NSArray *capped = WFCNetPlanScanList(r40, nil, extra25, NO);
    WFC_TEST("свои+реальные обрезаются до 20", capped.count == 20);

    WFC_SUITE("NetPlan — FilterReal (без чужих объектов)");

    // Ключевой инвариант: все элементы остаются того же класса, что и вход.
    // Иначе WFNetworkListController падает на [NSSet setWithSet:].
    NSArray *r10 = WFCMakeReal(10);
    NSArray *f10 = WFCNetPlanFilterReal(r10, nil, NO);
    BOOL sameClass = YES;
    for (id e in f10) if (![e isKindOfClass:[WFCStubNet class]]) sameClass = NO;
    WFC_TEST("все элементы того же класса", sameClass);

    WFC_TEST("FilterReal(10) -> 10 (потолок не превышен)", f10.count == 10);
    WFC_TEST("FilterReal(40) -> 20", WFCNetPlanFilterReal(WFCMakeReal(40), nil, NO).count == 20);
    WFC_TEST("FilterReal hideReal -> 0", WFCNetPlanFilterReal(r10, nil, YES).count == 0);

    // подключённая исключается, но классы не меняются
    NSArray *r4 = WFCMakeReal(4);
    NSArray *f4 = WFCNetPlanFilterReal(r4, r4.firstObject, NO);
    WFC_TEST("FilterReal исключает текущую", f4.count == 3);
    BOOL stillSameClass = YES;
    for (id e in f4) if (![e isKindOfClass:[WFCStubNet class]]) stillSameClass = NO;
    WFC_TEST("FilterReal сохраняет классы", stillSameClass);

    // пустой/ent nil — возвращает вход без изменений
    WFC_TEST("FilterReal(nil) -> nil/empty",
             WFCNetPlanFilterReal(nil, nil, NO).count == 0);
    WFC_TEST("FilterReal(0) -> 0", WFCNetPlanFilterReal(@[], nil, NO).count == 0);

    // nil-устойчивость
    WFC_TEST("nil realEntries", WFCNetPlanScanList(nil, nil, @[], NO).count == 0);
    WFC_TEST("nil extra", WFCNetPlanScanList(r5, nil, nil, NO).count == 5);
    WFC_TEST("nil всё", WFCNetPlanScanList(nil, nil, nil, NO).count == 0);
}
