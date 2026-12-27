//
//  TestGuard.m
//  БАГ3: fail-safe после 3 подряд исключений; никакой Cats → блок исполняется.
//

#import "WFCTest.h"
#import "../Tweak/Core/WFCGuard.h"

void WFCTestGuard(void) {
    WFC_SUITE("Guard");

    WFCGuardReset();
    WFC_TEST("not latched initially", WFCGuardIsLatched() == NO);
    WFC_TEST("count 0 initially", WFCGuardExceptionCount() == 0);

    // 1. Успешный блок возвращает значение, латч не взводится
    id ok = WFCGuardRun(@"ok", ^id{ return @"value"; });
    WFC_TEST("success returns value", [ok isEqualToString:@"value"]);
    WFC_TEST("success keeps unlatched", WFCGuardIsLatched() == NO);

    // 2. Одиночное исключение
    id r1 = WFCGuardRun(@"fail1", ^id{
        @throw [NSException exceptionWithName:@"T" reason:@"1" userInfo:nil];
    });
    WFC_TEST("exception returns nil", r1 == nil);
    WFC_TEST("count after 1 failure == 1", WFCGuardExceptionCount() == 1);
    WFC_TEST("not latched after 1", WFCGuardIsLatched() == NO);

    // 3. Второе
    WFCGuardRun(@"fail2", ^id{ @throw [NSException exceptionWithName:@"T" reason:@"2" userInfo:nil]; });
    WFC_TEST("count == 2", WFCGuardExceptionCount() == 2);
    WFC_TEST("not latched after 2", WFCGuardIsLatched() == NO);

    // 4. Третье — латч
    WFCGuardRun(@"fail3", ^id{ @throw [NSException exceptionWithName:@"T" reason:@"3" userInfo:nil]; });
    WFC_TEST("count == 3", WFCGuardExceptionCount() == 3);
    WFC_TEST("latched after 3", WFCGuardIsLatched() == YES);

    // 5. При латче блок НЕ исполняется даже если он корректный
    __block int executions = 0;
    id r2 = WFCGuardRun(@"afterlatch", ^id{ executions++; return @"x"; });
    WFC_TEST("latched block not executed", executions == 0);
    WFC_TEST("latched returns nil", r2 == nil);

    // 6. Вступление в силу работает как реальный safe-state:
    //    после латча можно проверить, что void-guard тоже не исполняется.
    __block int vexec = 0;
    BOOL v = WFCGuardRunVoid(@"void", ^{ vexec++; });
    WFC_TEST("latched void not executed", vexec == 0);
    WFC_TEST("latched void returns NO", v == NO);

    // 7. Reset снимает латч (для симуляции respring)
    WFCGuardReset();
    WFC_TEST("reset unlatches", WFCGuardIsLatched() == NO);
    id r3 = WFCGuardRun(@"afterreset", ^id{ return @(42); });
    WFC_TEST("works after reset", [r3 integerValue] == 42);

    // 8. nil block не падает (nil передаём через переменную — обход nonnull-атрибута)
    WFCGuardBlock nilBlock = nil;
    void (^nilVoidBlock)(void) = nil;
    WFC_TEST("nil block returns nil", WFCGuardRun(@"nilblock", nilBlock) == nil);
    WFC_TEST("nil void block returns NO", WFCGuardRunVoid(@"nilvoid", nilVoidBlock) == NO);
}
