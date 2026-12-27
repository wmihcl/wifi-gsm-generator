#import "WFCTest.h"
#import "../Tweak/Core/WFCConfigStore.h"
#import "../Tweak/Core/WFCEnv.h"
#import "../Tweak/Core/WFCConfig.h"
void WFCTestParseQuick(void) {
    WFC_SUITE("ParseQuick");
    NSData *d = WFCReadFile([WFCEnvMirrorPath() stringByAppendingPathComponent:@"mirror.json"]);
    fprintf(stdout, "  path=%s bytes=%lu\n", [WFCEnvMirrorPath() stringByAppendingPathComponent:@"mirror.json"].UTF8String, (unsigned long)d.length);
    NSError *e = nil;
    WFCConfig *c = [WFCConfig fromJSONData:d error:&e];
    fprintf(stdout, "  parsed=%d err=%s nets=%lu spoofExtra=%d hideReal=%d\n",
            c != nil, e.description.UTF8String ?: "-",
            (unsigned long)c.extraNetworks.count, c.spoofExtraNetworks, c.hideRealNetworks);
    WFC_TEST("diag", YES);
}
