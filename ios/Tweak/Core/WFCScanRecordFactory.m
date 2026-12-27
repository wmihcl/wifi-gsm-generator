//
//  WFCScanRecordFactory.m
//
//  Создание НАСТОЯЩИХ WFNetworkScanRecord для пользовательских сетей.
//
//  ПОЧЕМУ ТАК (разведано на iOS 17.5.1, Preferences):
//    * WFNetworkScanRecord : NSObject, 49 props / 44 ivars;
//      нужные сеттеры есть (setSsid:, setBssid:, setRssi:, setChannel:,
//      setSecurityMode:, setSecure:, setKnown:, ...);
//    * -init ЕСТЬ, но бросает исключение (класс рассчитан на
//      initWithScanResults:), поэтому используем «сырой» alloc + сеттеры;
//    * СИСТЕМА кладёт результат -networks в
//      [NSSet setWithSet:] (-[WFNetworkListController
//      _updateViewControllerScanResults]). Для этого объект обязан иметь
//      согласованные -hash / -isEqual:, иначе NSSet падает с
//      NSInvalidArgumentException (SIGABRT).
//
//  РЕШЕНИЕ: у каждого объекта через objc_setAssociatedObject ставится
//  KVC-значение ssid, а hash/isEqual заменяются на сравнение по ssid
//  (это ровно то, что делает оригинальный класс). Так NSSet счастлив,
//  а UI получает валидные записи.
//

#import "WFCScanRecordFactory.h"
#import "WFCGuard.h"
#import "WFCLog.h"
#import <objc/message.h>
#import <objc/runtime.h>

static Class WFCScanRecordClass(void) {
    static Class c = Nil;
    static BOOL looked = NO;
    if (!looked) { looked = YES; c = objc_getClass("WFNetworkScanRecord"); }
    return c;
}

BOOL WFCScanRecordFactoryAvailable(void) { return WFCScanRecordClass() != Nil; }

// ------------------------------------------------------------------ helpers

static void WFCCallSetterObject(id obj, NSString *sel, id value) {
    if (!value) return;
    SEL s = NSSelectorFromString(sel);
    if (![(id)obj respondsToSelector:s]) return;
    ((void (*)(id, SEL, id))objc_msgSend)(obj, s, value);
}

static void WFCCallSetterInteger(id obj, NSString *sel, long long value) {
    SEL s = NSSelectorFromString(sel);
    if (![(id)obj respondsToSelector:s]) return;
    ((void (*)(id, SEL, long long))objc_msgSend)(obj, s, value);
}

static void WFCCallSetterBool(id obj, NSString *sel, BOOL value) {
    SEL s = NSSelectorFromString(sel);
    if (![(id)obj respondsToSelector:s]) return;
    ((void (*)(id, SEL, BOOL))objc_msgSend)(obj, s, value);
}

/// WFCSecurityType → securityMode (CWSSecurityMode из CoreWiFi):
/// Open=0, WEP=1, WPA=2, WPA2=4, WPA3=8, WPA2/WPA3(transition)=9.
static long long WFCSecurityModeFor(WFCSecurityType type) {
    switch (type) {
        case WFCSecurityTypeOpen:  return 0;
        case WFCSecurityTypeWEP:   return 1;
        case WFCSecurityTypeWPA:   return 2;
        case WFCSecurityTypeWPA2:  return 4;
        case WFCSecurityTypeWPA3:  return 8;
        case WFCSecurityTypeWPA23: return 9;
    }
    return 4;
}

// ------------------------------------------------ hash / isEqual по ssid
// Оригинальный WFNetworkScanRecord сравнивается по ssid+bssid. Для наших
// синтетических записей достаточно ssid — это гарантирует, что NSSet
// не упадёт и не «схлопнет» разные сети в одну.

__attribute__((unused)) static NSString *WFCKeyFor(id self) {
    @try {
        id v = [self valueForKey:@"ssid"];
        if ([v isKindOfClass:[NSString class]]) return v;
    } @catch (__unused NSException *e) {}
    return @"";
}

// ВНИМАНИЕ: эти IMP — чистый C без Foundation-вызовов в diary-критичном
// пути. NSSet вызывает их из [NSSet setWithSet:], поэтому любое
// исключение здесь = SIGABRT всего процесса.
//
// SAFE-версия: hash считается по указателю, isEqual — по идентичности
// указателя. Это НИКОГДА не бросает и всегда согласовано
// (a == b  =>  hash(a) == hash(b)). Единственный минус: две разные записи
// с одним ssid не «схлопнутся» в NSSet — для нашего случая это безвредно
// (даже лучше: видны все дубли).
static NSUInteger WFCHashIMP(id self, SEL _cmd) {
    return (NSUInteger)(uintptr_t)self;
}

static BOOL WFCIsEqualIMP(id self, SEL _cmd, id other) {
    return self == other;
}

/// Подменяет hash/isEqual у КЛАССА объекта (per-class: NSSet вызывает
/// их через isa, поэтому метод должен быть у класса, а не у метакласса).
static void WFCInstallHashIsEqual(id obj) {
    // Устанавливаем ТОЛЬКО на WFNetworkScanRecord
    Class cls = object_getClass(obj); 
    if (!cls || cls == [NSObject class]) return;
    
    // ставим на класс один раз
    static Class patched = Nil;
    if (patched == cls) return;

    class_replaceMethod(cls, @selector(hash), (IMP)WFCHashIMP, "Q@:");
    class_replaceMethod(cls, @selector(isEqual:), (IMP)WFCIsEqualIMP, "B@:@");
    patched = cls;
    WFCLog(@"FACTORY hash/isEqual установлены на %s", class_getName(cls));
}

// ------------------------------------------------------------------ factory

id _Nullable WFCScanRecordMakeFromEntry(WFCNetEntry *entry) {
    if (![entry isKindOfClass:[WFCNetEntry class]]) return nil;
    Class cls = WFCScanRecordClass();
    if (!cls || !entry.ssid.length) return nil;

    __block id record = nil;
    WFCGuardRun(@"ScanRecordFactory.make", ^id{
        id obj = ((id (*)(id, SEL))objc_msgSend)((id)cls, @selector(alloc));
        if (!obj) return (id)nil;

        // -init здесь бросает исключение → работаем с «сырым» объектом.
        WFCCallSetterObject(obj, @"setSsid:", entry.ssid);
        if (entry.bssid.length) WFCCallSetterObject(obj, @"setBssid:", entry.bssid);

        long long rssi = entry.rssi;
        if (rssi == 0) rssi = -60;
        if (rssi > 0)  rssi = -rssi;
        WFCCallSetterInteger(obj, @"setRssi:", rssi);

        NSInteger ch = entry.channel > 0 ? entry.channel : 6;
        WFCCallSetterObject(obj, @"setChannel:", @(ch));

        long long mode = WFCSecurityModeFor(entry.security);
        WFCCallSetterInteger(obj, @"setSecurityMode:", mode);
        WFCCallSetterInteger(obj, @"setSecurityModeExt:", mode);
        WFCCallSetterBool(obj, @"setSecure:", entry.security != WFCSecurityTypeOpen);

        WFCCallSetterBool(obj, @"setKnown:", NO);
        WFCCallSetterBool(obj, @"setPopular:", NO);
        WFCCallSetterBool(obj, @"setHidden:", NO);
        WFCCallSetterBool(obj, @"setEnterprise:", NO);
        WFCCallSetterBool(obj, @"setAdhoc:", NO);
        WFCCallSetterBool(obj, @"setiOSHotspot:", NO);
        WFCCallSetterBool(obj, @"setCarPlay:", NO);
        WFCCallSetterBool(obj, @"setHotspot20:", NO);
        WFCCallSetterBool(obj, @"setRequiresPassword:", entry.security != WFCSecurityTypeOpen);
        WFCCallSetterBool(obj, @"setRequiresUsername:", NO);

        // КРИТИЧНО для NSSet: согласованные hash/isEqual
        WFCInstallHashIsEqual(obj);

        record = obj;
        return record;
    });

    if (record) {
        WFCDiag(@"FACTORY", @"создана запись ssid=\"%@\" bssid=%@ sec=%ld rssi=%ld",
                entry.ssid, entry.bssid, (long)entry.security, (long)entry.rssi);
    } else {
        WFCLogWarn(@"FACTORY_FAILED ssid=\"%@\" (available=%d)",
                   entry.ssid, (int)WFCScanRecordFactoryAvailable());
    }
    return record;
}

NSArray *_Nullable WFCScanRecordMakeFromEntries(NSArray<WFCNetEntry *> *_Nullable entries,
                                                NSInteger maxCount) {
    if (!entries.count || maxCount <= 0) return @[];
    if (!WFCScanRecordFactoryAvailable()) return @[];

    NSMutableArray *out = [NSMutableArray array];
    for (NSInteger i = 0; i < (NSInteger)entries.count && (NSInteger)out.count < maxCount; i++) {
        id rec = WFCScanRecordMakeFromEntry(entries[(NSUInteger)i]);
        if (rec) [out addObject:rec];
    }
    return out;
}
