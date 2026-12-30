//
//  AppDelegate.h
//  RongCloud
//
//  Created by Liv on 14/10/31.
//  Copyright (c) 2014年 RongCloud. All rights reserved.
//

#import <RongIMKit/RongIMKit.h>
#import <UIKit/UIKit.h>

@interface AppDelegate : UIResponder <UIApplicationDelegate, RCIMConnectionStatusDelegate, RCIMReceiveMessageDelegate, RCIMMessageInterceptor>

@property (strong, nonatomic) UIWindow *window;
- (void)stopIMRecovery;

#if defined(DEBUG) && !TARGET_OS_SIMULATOR
- (void)showDoraemon;
#endif

@end
