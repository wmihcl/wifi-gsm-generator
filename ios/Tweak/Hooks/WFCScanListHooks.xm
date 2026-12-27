//
//  WFCScanListHooks.xm
//  Слой «Список сетей»: потолок 0..20, скрытие реальных, свои сети.
//
//  ИСТОРИЯ БАГА (см. README 4.5):
//   Сначала я подмешивал в -networks свои объекты WFCNetEntry. Система
//   делает [NSSet setWithSet:<этот массив>] в
//   -[WFNetworkListController _updateViewControllerScanResults] и падала
//   с NSInvalidArgumentException → SIGABRT при входе в Wi-Fi.
//
//  ТЕПЕРЬ:
//   Свои сети создаются как НАСТОЯЩИЕ WFNetworkScanRecord
//   (WFCScanRecordFactory). Все элементы массива — одного класса,
//   поэтому NSSet/сортировка/сравнение работают штатно.
//

#import <Foundation/Foundation.h>
#import "../Core/WFCWire.h"
#import "../Core/WFCGuard.h"
#import "../Core/WFCLog.h"
#import "../Core/WFCNetPlan.h"
#import "../Core/WFCConfigStore.h"


#ifdef __cplusplus
extern "C"
#endif
void WFCProbeCheckSetSafety(NSArray *array);

#import "../Core/WFCScanRecordFactory.h"

%group WFCScanListHooks

%hook WFNetworkListController
- (id)networks {
    id real = %orig;
    
    // В iOS 17.5.1 WFNetworkListController.networks возвращает NSSet, а не NSArray!
    // Если вернуть NSArray, то [NSSet setWithSet:] упадёт: "set argument is not an NSSet".
    BOOL isSet = [real isKindOfClass:[NSSet class]];
    BOOL isArr = [real isKindOfClass:[NSArray class]];
    if (!isSet && !isArr) return real;

    __block id out = nil;
    WFCGuardRun(@"WFNetworkListController.networks", ^id{
        WFCConfig *cfg = WFCConfigCurrent();
        if (!cfg.enabled) return real;
        if (!cfg.hideRealNetworks) return real;

        id connected = nil;
        @try {
            SEL sel = NSSelectorFromString(@"currentNetwork");
            if ([(id)self respondsToSelector:sel]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
                connected = [(id)self performSelector:sel];
#pragma clang diagnostic pop
            }
        } @catch (__unused NSException *e) {}

        NSArray *realArr = isSet ? [(NSSet*)real allObjects] : (NSArray*)real;
        NSArray *filtered = WFCNetPlanFilterReal(realArr, connected, cfg.hideRealNetworks);
        out = isSet ? [NSSet setWithArray:filtered] : filtered;
        return out;
    });

    return out ?: real;
}
%end

%end // WFCScanListHooks

#ifdef __cplusplus
extern "C" {
#endif

void WFCInstallScanListHooks(void) {
    WFCGuardRunVoid(@"init.ScanList", ^{ %init(WFCScanListHooks); });
}

#ifdef __cplusplus
}
#endif

// Logos требует явный конструктор при нескольких группах в файле.
%ctor {
    (void)0;
}
