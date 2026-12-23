//
//  Tweak.x
//  SimpleAutoClicker
//
//  Zero-dependency injection entry point.
//  Does NOT require ElleKit, Substitute, CydiaSubstrate, or JIT.
//  Works out-of-the-box with TrollFools, LiveContainer, Sideloadly, ESign,
//  Feather, and Theos builds on iOS 14.0+.
//

#import <UIKit/UIKit.h>
#import "src/ACAutoClickerController.h"

static void ACScheduleOverlayInstall(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        // Wait briefly so the host app finishes presenting its initial window scene.
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [[ACAutoClickerController sharedController] installOverlayIfNeeded];
        });
    });
}

__attribute__((constructor))
static void SimpleAutoClickerConstructor(void) {
    @autoreleasepool {
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];

        [nc addObserverForName:UIApplicationDidBecomeActiveNotification
                        object:nil
                         queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
            ACScheduleOverlayInstall();
            [[ACAutoClickerController sharedController] installOverlayIfNeeded];
        }];

        if (@available(iOS 13.0, *)) {
            [nc addObserverForName:UISceneDidActivateNotification
                            object:nil
                             queue:[NSOperationQueue mainQueue]
                        usingBlock:^(NSNotification *note) {
                ACScheduleOverlayInstall();
                [[ACAutoClickerController sharedController] installOverlayIfNeeded];
            }];
        }
    }
}