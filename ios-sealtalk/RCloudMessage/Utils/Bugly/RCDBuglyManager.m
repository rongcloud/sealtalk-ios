//
//  RCDBuglyManager.m
//  SealTalk
//
//  Created by 孙浩 on 2019/3/8.
//  Copyright © 2019 RongCloud. All rights reserved.
//

#import "RCDBuglyManager.h"
#if !TARGET_OS_SIMULATOR
#import <Bugly/Bugly.h>
#endif

@implementation RCDBuglyManager

+ (void)startWithAppId:(NSString *)appId {
#if !TARGET_OS_SIMULATOR
    BuglyConfig *config = [[BuglyConfig alloc] init];
    config.reportLogLevel = BuglyLogLevelWarn;
    config.blockMonitorEnable = YES;
    config.blockMonitorTimeout = 2;
    config.unexpectedTerminatingDetectionEnable = YES;
    [Bugly startWithAppId:appId config:config];
#endif
}

+ (void)setUserIdentifier:(NSString *)userId {
#if !TARGET_OS_SIMULATOR
    [Bugly setUserIdentifier:userId];
#endif
}

@end
