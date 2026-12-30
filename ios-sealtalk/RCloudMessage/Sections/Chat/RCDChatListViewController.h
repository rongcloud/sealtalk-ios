//
//  RongCloud
//
//  Created by Liv on 14/10/31.
//  Copyright (c) 2014年 RongCloud. All rights reserved.
//

#import <RongIMKit/RongIMKit.h>
#import <UIKit/UIKit.h>

@interface RCDChatListViewController : RCConversationListViewController

- (void)updateBadgeValueForTabBarItem;

- (void)showMenuViewController:(UIViewController *)viewController;

/// 返回已完成业务配置、尚未呈现的聊天页面，供列表入口和会话容器创建页面时使用。
- (RCConversationViewController *)conversationViewControllerForModel:(RCConversationModel *)model;

@end
