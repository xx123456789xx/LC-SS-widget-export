#import "LCOrbitHost.h"
#import <objc/message.h>

@implementation LCOrbitHost
+ (id)callHostSelector:(NSString *)name {
    SEL sel=NSSelectorFromString(name);
    if(![NSUserDefaults respondsToSelector:sel]) return nil;
    return ((id(*)(id,SEL))objc_msgSend)(NSUserDefaults.class,sel);
}
+ (NSUserDefaults *)hostDefaults {
    id defaults=[self callHostSelector:@"lcUserDefaults"];
    return [defaults isKindOfClass:NSUserDefaults.class]?defaults:NSUserDefaults.standardUserDefaults;
}
+ (NSString *)appGroupPath { return [self callHostSelector:@"lcAppGroupPath"]; }
+ (NSDictionary *)guestInfo {
    NSDictionary *info=[self callHostSelector:@"guestAppInfo"];
    if(![info isKindOfClass:NSDictionary.class]) return nil;
    // LiveContainer 3.8.18+ UIAddOns: before dlopen'ing TweakLoader into the
    // host UI, LCBootstrap sets guestAppInfo to the sentinel
    // @{@"LCTweakFolder": @"UIAddOns"} so TweakLoader loads that folder.
    // That is NOT a guest: it carries no guest identity keys. Treating it as
    // a guest made isHostUI return NO in the host (bead shows, host features
    // dead) and isSupportedGuest return YES. Normalise it to nil here so
    // every caller keeps the pre-3.8.18 semantics.
    if([info[@"LCTweakFolder"] isEqualToString:@"UIAddOns"] &&
       !info[@"LCOrignalBundleIdentifier"] && !info[@"LCDataUUID"] &&
       !info[@"LCContainers"])
        return nil;
    return info;
}
+ (NSString *)guestIdentifier {
    return [self callHostSelector:@"lcGuestAppId"] ?: NSBundle.mainBundle.bundleIdentifier ?: @"unknown";
}
+ (UIWindowScene *)activeScene {
    if(@available(iOS 13.0,*)) {
        for(UIScene *scene in UIApplication.sharedApplication.connectedScenes)
            if([scene isKindOfClass:UIWindowScene.class] &&
               scene.activationState==UISceneActivationStateForegroundActive)
                return (UIWindowScene *)scene;
    }
    return nil;
}
+ (BOOL)isHostUI {
    // A Guest has guestAppInfo even when its bundle lives in the shared App
    // Group, so its absence is the only reliable "we are the LC host" signal.
    if([self guestInfo]) return NO;
    NSBundle *hostBundle=[self callHostSelector:@"lcMainBundle"];
    if(![hostBundle isKindOfClass:NSBundle.class] ||
       ![hostBundle.bundlePath isEqualToString:NSBundle.mainBundle.bundlePath]) return NO;
    // isLiveProcess is the SideStore/LiveProcess guest container; still a guest.
    SEL process=NSSelectorFromString(@"isLiveProcess");
    if(![NSUserDefaults respondsToSelector:process]) return NO;
    if(((BOOL(*)(id,SEL))objc_msgSend)(NSUserDefaults.class,process)) return NO;
    // Legacy opt-in flag. Kept for diagnostics only: a host that already has
    // the dylib injected (SideStore global tweaks, manual install) must still
    // get the host-only settings, otherwise new users never see 开启多任务.
    // Key renamed in LC 3.8.18 (LCLoadTweaksToSelf -> ...v2); UIAddOns are
    // additionally gated by LCAddOnsEnabled (default on). Diagnostics only.
    (void)[[self hostDefaults] boolForKey:@"LCLoadTweaksToSelfv2"];
    (void)[[self hostDefaults] boolForKey:@"LCLoadTweaksToSelf"];
    return YES;
}
+ (BOOL)isSupportedGuest {
    if(![self activeScene] || ![self guestInfo]) return NO;
    SEL side=NSSelectorFromString(@"isSideStore");
    SEL process=NSSelectorFromString(@"isLiveProcess");
    if(![NSUserDefaults respondsToSelector:side] ||
       ![NSUserDefaults respondsToSelector:process]) return NO;
    return !((BOOL(*)(id,SEL))objc_msgSend)(NSUserDefaults.class,side) &&
           !((BOOL(*)(id,SEL))objc_msgSend)(NSUserDefaults.class,process);
}
@end
