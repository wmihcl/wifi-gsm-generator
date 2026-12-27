//
//  WFCNetPlan.m
//

#import "WFCNetPlan.h"

NSInteger WFCNetPlanScanCount(NSInteger foundCount) {
    if (foundCount <= 0) return 0;          // 0 найдено → 0 сетей
    if (foundCount == 1) return 0;          // 1 найдена → только плашка
    // остальные: минус подключённая, но не больше потолка
    NSInteger n = foundCount - 1;
    if (n > WFCNetCeiling) n = WFCNetCeiling;
    return n;
}

BOOL WFCNetPlanShouldShowReal(id entry, id connectedEntry, BOOL hideReal) {
    if (!entry) return NO;
    if (hideReal) return NO;

    // текущую сеть в списке не показываем — она уже в шапке экрана
    if (connectedEntry) {
        if (entry == connectedEntry) return NO;
        @try {
            id eSSID = [entry respondsToSelector:@selector(ssid)] ? [entry valueForKey:@"ssid"] : nil;
            id cSSID = [connectedEntry respondsToSelector:@selector(ssid)] ? [connectedEntry valueForKey:@"ssid"] : nil;
            if (eSSID && cSSID && [eSSID isEqual:cSSID]) {
                id eB = [entry respondsToSelector:@selector(bssid)] ? [entry valueForKey:@"bssid"] : nil;
                id cB = [connectedEntry respondsToSelector:@selector(bssid)] ? [connectedEntry valueForKey:@"bssid"] : nil;
                if (!eB || !cB || [eB isEqual:cB]) return NO;
            }
        } @catch (__unused NSException *e) { /* сравнивать не смогли — оставляем */ }
    }
    return YES;
}

NSArray *_Nullable WFCNetPlanScanList(NSArray *_Nullable realEntries,
                                      id _Nullable connectedEntry,
                                      NSArray<WFCNetEntry *> *_Nullable extra,
                                      BOOL hideReal) {
    NSMutableArray *out = [NSMutableArray array];

    // 1) пользовательские сети идут первыми (их видно сразу)
    if (extra.count) {
        NSInteger limit = MIN((NSInteger)extra.count, WFCNetCeiling);
        for (NSInteger i = 0; i < limit; i++) [out addObject:extra[(NSUInteger)i]];
    }

    // 2) реальные — если не скрыты
    if (!hideReal && realEntries.count) {
        for (NSInteger i = 0; i < (NSInteger)realEntries.count; i++) {
            id e = realEntries[(NSUInteger)i];
            if (!WFCNetPlanShouldShowReal(e, connectedEntry, hideReal)) continue;
            [out addObject:e];
            if ((NSInteger)out.count >= WFCNetCeiling) break;
        }
    }

    // 3) потолок
    if ((NSInteger)out.count > WFCNetCeiling) {
        return [out subarrayWithRange:NSMakeRange(0, (NSUInteger)WFCNetCeiling)];
    }
    return out;
}

#pragma mark - Фильтрация «на месте» (без чужих объектов)

NSArray *_Nullable WFCNetPlanFilterReal(NSArray *_Nullable realEntries,
                                        id _Nullable connectedEntry,
                                        BOOL hideReal) {
    if (!realEntries.count) return realEntries;

    NSMutableArray *out = [NSMutableArray arrayWithCapacity:realEntries.count];
    for (NSInteger i = 0; i < (NSInteger)realEntries.count; i++) {
        id e = realEntries[(NSUInteger)i];
        if (!WFCNetPlanShouldShowReal(e, connectedEntry, hideReal)) continue;
        [out addObject:e];
        if ((NSInteger)out.count >= WFCNetCeiling) break;
    }
    return out;
}
