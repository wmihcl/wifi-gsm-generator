//
//  TestRunner
//
#import <Foundation/Foundation.h>
#import "WFCTest.h"
#import "../Tweak/Core/WFCLog.h"
#import "../Tweak/Core/WFCEnv.h"

// Определения счётчиков из WFCTest.h (extern-объявления)
int g_wfcPass = 0;
int g_wfcFail = 0;

extern void WFCTestConfigRoundTrip(void);
extern void WFCTestGuard(void);
extern void WFCTestMirror(void);
extern void WFCTestCFPrefs(void);
extern void WFCTestNetPlan(void);
extern void WFCTestParseQuick(void);
extern void WFCTestTweakLoad(void);
extern void WFCTestRecordFactory(void);

int main(int argc, char **argv) {
    @autoreleasepool {
        WFCLogInit();
        fprintf(stdout, "WifiControl test runner\n");
        fprintf(stdout, "proc=%d arch=%s\n",
                getpid(),
#if defined(__arm64e__)
                "arm64e"
#else
                "arm64"
#endif
        );
        fprintf(stdout, "log=%s\nmirror=%s\n",
                WFCLogFilePath().UTF8String,
                WFCEnvMirrorPath().UTF8String);

        WFCTestRecordFactory();
        WFCTestTweakLoad();
        WFCTestParseQuick();
        WFCTestNetPlan();
        WFCTestCFPrefs();
        WFCTestConfigRoundTrip();
        WFCTestGuard();
        WFCTestMirror();

        return WFCTestSummary();
    }
}
