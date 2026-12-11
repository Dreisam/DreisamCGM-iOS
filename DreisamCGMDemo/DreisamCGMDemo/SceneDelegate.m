//
//  SceneDelegate.m
//  DreisamCGMDemo
//

#import "SceneDelegate.h"
#import "AppDelegate.h"
#import "DLoginVC.h"
#import "DHomeVC.h"
#import "DNavVC.h"

@implementation SceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    if (![scene isKindOfClass:[UIWindowScene class]]) {
        return;
    }
    UIWindowScene *windowScene = (UIWindowScene *)scene;

    UIWindow *window = [[UIWindow alloc] initWithWindowScene:windowScene];
    window.backgroundColor = UIColor.whiteColor;

    // Same launch decision as the AppDelegate before the scene migration
    NSString *userLoginId = [[NSUserDefaults standardUserDefaults] objectForKey:BLE_My_User_Login_Key];
    if (userLoginId.length>0) {
        DHomeVC *homeVC = [DHomeVC new];
        window.rootViewController = [[DNavVC alloc] initWithRootViewController:homeVC];
    }else{
        window.rootViewController = [[DNavVC alloc] initWithRootViewController:[DLoginVC new]];
    }

    // Force light mode
    if(@available(iOS 13.0,*)){
        window.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
    }

    [window makeKeyAndVisible];
    self.window = window;

    // Hand it over to AppDelegate: business code can keep using app.window.rootViewController = ...
    ((AppDelegate *)UIApplication.sharedApplication.delegate).window = window;
}

@end
