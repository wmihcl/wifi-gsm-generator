//
//  WFCNetSetProbe.m
//  Диагностика: воспроизводим [NSSet setWithSet:] на наших записях
//  и логируем ТОЧНУЮ причину исключения (класс, селектор).
//

#import "../Core/WFCLog.h"
#import "../Core/WFCScanRecordFactory.h"
#import <objc/runtime.h>

#ifdef __cplusplus
extern "C"
{
#endif

void WFCProbeCheckSetSafety(NSArray *array) {
    if (![array isKindOfClass:[NSArray class]] || array.count == 0) {
        WFCLog(@"SETPROBE пропуск (пусто)");
        return;
    }

    // 1) классы элементов
    NSMutableDictionary *hist = [NSMutableDictionary dictionary];
    for (id e in array) {
        NSString *cn = NSStringFromClass([e class]);
        hist[cn] = @([hist[cn] integerValue] + 1);
    }
    WFCLog(@"SETPROBE classes=%@", hist);

    // 2) hash/isEqual каждого
    for (id e in array) {
        @try {
            NSUInteger h = [e hash];
            id eq = [e isEqual:e] ? @"YES" : @"NO";
            WFCLog(@"SETPROBE %@ hash=%lu selfEqual=%@",
                   NSStringFromClass([e class]), (unsigned long)h, eq);
        } @catch (NSException *ex) {
            WFCLogErr(@"SETPROBE hash THREW %@: %@", ex.name, ex.reason);
        }
    }

    // 3) реальный setWithSet:
    @try {
        NSSet *s = [NSSet setWithSet:(NSSet *)array];
        WFCLog(@"SETPROBE setWithSet OK, count=%lu", (unsigned long)s.count);
    } @catch (NSException *ex) {
        WFCLogErr(@"SETPROBE setWithSet THREW %@: %@", ex.name, ex.reason);
    }

    // 4) по одному
    for (id e in array) {
        @try {
            [NSSet setWithObject:e];
        } @catch (NSException *ex) {
            WFCLogErr(@"SETPROBE setWithObject(%@) THREW %@: %@",
                      NSStringFromClass([e class]), ex.name, ex.reason);
        }
    }
}

#ifdef __cplusplus
}
#endif
