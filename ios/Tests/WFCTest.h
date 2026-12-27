//
//  WFCTest.h
//  Минимальный тест-фреймворк: PASS/FAIL построчно.
//
//  Счётчики ОБЪЯВЛЕНЫ extern, определены в main.m — иначе каждый
//  translation unit получал бы свою копию (static) и summary врал.
//

#import <Foundation/Foundation.h>

FOUNDATION_EXPORT int g_wfcPass;
FOUNDATION_EXPORT int g_wfcFail;

#define WFC_TEST(name, cond) do {                                   \
    if (cond) { g_wfcPass++;                                        \
        fprintf(stdout, "  PASS  %s\n", name); }                    \
    else { g_wfcFail++;                                             \
        fprintf(stdout, "  FAIL  %s   (%s:%d)\n", name, __FILE__, __LINE__); } \
    fflush(stdout);                                                 \
} while (0)

#define WFC_SUITE(name) fprintf(stdout, "\n== %s ==\n", name); fflush(stdout)

static inline int WFCTestSummary(void) {
    fprintf(stdout, "\n----------------------------------------\n");
    fprintf(stdout, "TOTAL: %d passed, %d failed\n", g_wfcPass, g_wfcFail);
    fflush(stdout);
    return g_wfcFail == 0 ? 0 : 1;
}
