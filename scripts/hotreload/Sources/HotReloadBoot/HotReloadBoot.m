#import "HotReloadBoot.h"
#import <objc/message.h>

@implementation HotReloadBoot

+ (void)load {
    Class shim = NSClassFromString(@"HotReloadShim");
    if (shim) {
        ((void (*)(Class, SEL))objc_msgSend)(shim, NSSelectorFromString(@"start"));
    }
}

@end
