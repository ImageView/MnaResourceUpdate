//
//  AppDelegate.m
//  MnaResourceUpdate
//
//  Created by 调包侠 on 2025/3/10.
//

#import "AppDelegate.h"
#import <MnaDebuggingOnLine/MnaDebugging.h>
#import "ViewController.h"
@interface AppDelegate ()

@end

@implementation AppDelegate


- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    // Override point for customization after application launch.
    
    _window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, [UIScreen mainScreen].bounds.size.width, [UIScreen mainScreen].bounds.size.height)];
    ViewController *vc = [[ViewController alloc] init];
    _window.rootViewController = vc;
    [_window makeKeyAndVisible];
    [MnaDebugging show];
    return YES;
}


@end
