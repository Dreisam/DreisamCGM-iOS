//
//  AppDelegate.m
//  DreisamCGMDemo
//
//  Created by List on 2025/12/16.
//

#import "AppDelegate.h"
#import <UserNotifications/UserNotifications.h> 

#define LocalNotiReqIdentifer    @"LocalNotiReqIdentifer2"


@interface AppDelegate ()<UNUserNotificationCenterDelegate>
@property (nonatomic, strong) NSString *logFilePath;
@end

@implementation AppDelegate


- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    // Override point for customization after application launch.
    
    [self launchWriteLogToFile];
    
    return YES;
}
 


- (void)launchWriteLogToFile{
#if !DEBUG
    NSString *documentDirectory = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) objectAtIndex:0];
    NSString *pathString = [documentDirectory stringByAppendingPathComponent:@"DreisamLibLogFile"];
    NSFileManager*fileManager = [NSFileManager defaultManager];
    if(![fileManager fileExistsAtPath:pathString]){
        [fileManager createDirectoryAtPath:pathString withIntermediateDirectories:YES attributes:nil error:nil];
    }
    
    NSString *fileName = [NSString stringWithFormat:@"LOG-%@.txt",[UIDevice currentDevice].name];
    self.logFilePath = [pathString stringByAppendingPathComponent:fileName];
    
    // Redirect log output to the file
    freopen([self.logFilePath cStringUsingEncoding:NSASCIIStringEncoding], "a+", stdout);
    freopen([self.logFilePath cStringUsingEncoding:NSASCIIStringEncoding], "a+", stderr);
#endif
     
}


- (void)sendLog{
    
#if DEBUG
    [ListHub showText:@"Sending logs is not supported in Debug builds" maskBackgroudEdit:YES];
    return;
#endif
    
    // Load the log file data
    NSData *data = [[NSData alloc] initWithContentsOfFile:self.logFilePath];
    NSURL *tempUrl = [NSURL fileURLWithPath:self.logFilePath];
  
    if (!data) {
        return;
    }

    // Create the action sheet
    UIAlertController *alertController = [UIAlertController alertControllerWithTitle:@"Choose where to send" message:@"" preferredStyle:UIAlertControllerStyleActionSheet];
    
    // Create the action buttons
    UIAlertAction *action1 = [UIAlertAction actionWithTitle:@"WeChat / Other Apps" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [self openSendView:@[tempUrl,data] zipPath:self.logFilePath];
    }];
    UIAlertAction *action2 = [UIAlertAction actionWithTitle:@"AirDrop" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [self openSendView:@[data] zipPath:self.logFilePath];
    }];
    UIAlertAction *action3 = [UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:^(UIAlertAction * _Nonnull action) {
    }];
    
    // Add the actions
    [alertController addAction:action1];
    [alertController addAction:action2];
    [alertController addAction:action3];
    
    [self.window.rootViewController presentViewController:alertController animated:YES completion:nil];
}

// Show the share sheet
- (void)openSendView:(NSArray *)activityItemsArray zipPath:(NSString *)zipPath{
    
    // Initialize the activity controller with the items to share
    UIActivityViewController *activityVC = [[UIActivityViewController alloc]initWithActivityItems:activityItemsArray applicationActivities:nil];
    activityVC.modalInPopover = YES;
    activityVC.restorationIdentifier = @"activity";
    
    // Completion callback (iOS 8.0+)
    UIActivityViewControllerCompletionWithItemsHandler itemsBlock = ^(UIActivityType __nullable activityType, BOOL completed, NSArray * __nullable returnedItems, NSError * __nullable activityError){
    };
    activityVC.completionWithItemsHandler = itemsBlock;
    // Present the controller
    [self.window.rootViewController presentViewController:activityVC animated:YES completion:nil];
    
}

@end
