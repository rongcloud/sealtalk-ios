//
//  RCDNavigationViewController.m
//  RCloudMessage
//
//  Created by Jue on 16/7/25.
//  Copyright © 2016年 RongCloud. All rights reserved.
//

#import "RCDNavigationViewController.h"
#import "RCDCommonDefine.h"
#import "RCDUtilities.h"
#import "RCDSemanticContext.h"
#import "RCDChatViewController.h"
#import "RCNDMainTabBarViewController.h"
#import "UITabBar+badge.h"
#import <RongIMKit/RongIMKit.h>
@interface RCDNavigationViewController ()

@end

@interface RCDConversationActionNavigationController ()
@property (nonatomic, weak) RCConversationContainerViewController *conversationContainer;
@end

@implementation RCDConversationActionNavigationController

- (instancetype)initWithRootViewController:(UIViewController *)rootViewController
                    conversationContainer:(RCConversationContainerViewController *)conversationContainer {
    self = [super initWithRootViewController:rootViewController];
    if (self) {
        _conversationContainer = conversationContainer;
        self.modalPresentationStyle = UIModalPresentationFullScreen;
    }
    return self;
}

- (void)closeAction {
    [self.view endEditing:YES];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (UIViewController *)popViewControllerAnimated:(BOOL)animated {
    if (self.viewControllers.count == 1) {
        [self.view endEditing:YES];
        [self dismissViewControllerAnimated:animated completion:nil];
        return nil;
    }
    return [super popViewControllerAnimated:animated];
}

- (BOOL)showConversationIfNeeded:(UIViewController *)viewController animated:(BOOL)animated {
    if (![viewController isKindOfClass:[RCConversationViewController class]] || !self.conversationContainer) {
        return NO;
    }
    RCConversationContainerViewController *container = self.conversationContainer;
    [self.view endEditing:YES];
    // 选人或建群完成后由原会话容器接管详情，保留横竖屏切换和列表返回路径。
    [self dismissViewControllerAnimated:animated completion:^{
        [container presentConversationViewController:(RCConversationViewController *)viewController animated:NO];
    }];
    return YES;
}

- (void)pushViewController:(UIViewController *)viewController animated:(BOOL)animated {
    if (![self showConversationIfNeeded:viewController animated:animated]) {
        [super pushViewController:viewController animated:animated];
    }
}

- (void)setViewControllers:(NSArray<UIViewController *> *)viewControllers animated:(BOOL)animated {
    if (![self showConversationIfNeeded:viewControllers.lastObject animated:animated]) {
        [super setViewControllers:viewControllers animated:animated];
    }
}

- (void)navigationController:(UINavigationController *)navigationController
     willShowViewController:(UIViewController *)viewController
                   animated:(BOOL)animated {
    [super navigationController:navigationController willShowViewController:viewController animated:animated];
    if (viewController == self.viewControllers.firstObject && viewController.navigationItem.leftBarButtonItems.count == 0) {
        UIImage *image = RCDynamicImage(@"navigation_bar_btn_back_img", @"navigator_btn_back");
        viewController.navigationItem.leftBarButtonItems =
            [RCKitUtility getLeftNavigationItems:image title:@"" target:self action:@selector(closeAction)];
    }
}

@end

@implementation RCDNavigationViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    if ([RCDSemanticContext isRTL]) {
        self.view.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
        self.navigationBar.semanticContentAttribute = UISemanticContentAttributeForceRightToLeft;
    }
//    self.view.backgroundColor = RCDynamicColor(@"auxiliary_background_1_color", @"0xFFFFFF", @"0x000000");
//  
//    // 设置导航栏透明
//    [self setupTransparentNavigationBar];

    __weak RCDNavigationViewController *weakSelf = self;

    if ([self respondsToSelector:@selector(interactivePopGestureRecognizer)]) {
        self.interactivePopGestureRecognizer.delegate = weakSelf;

        self.delegate = weakSelf;

        self.interactivePopGestureRecognizer.enabled = YES;
    }
}

- (void)setupTransparentNavigationBar {
    if (@available(iOS 15.0, *)) {
        // iOS 15+ 使用 UINavigationBarAppearance
        UINavigationBarAppearance *appearance = [[UINavigationBarAppearance alloc] init];
        [appearance configureWithTransparentBackground]; // 透明背景
        // 如果需要完全透明（包括模糊效果也去掉）
        appearance.backgroundColor = [UIColor clearColor];
        appearance.shadowColor = [UIColor clearColor]; // 去掉底部分割线
        
        self.navigationBar.standardAppearance = appearance;
        self.navigationBar.scrollEdgeAppearance = appearance;
    } else {
        // iOS 15 以下版本
        [self.navigationBar setBackgroundImage:[[UIImage alloc] init] forBarMetrics:UIBarMetricsDefault];
        self.navigationBar.shadowImage = [[UIImage alloc] init]; // 去掉底部分割线
        self.navigationBar.translucent = YES; // 设置为半透明
        self.navigationBar.backgroundColor = [UIColor clearColor];
    }
}

- (BOOL)shouldAutorotate{
    return NO;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations{
    return UIInterfaceOrientationMaskPortrait;
}

- (void)pushViewController:(UIViewController *)viewController animated:(BOOL)animated {
    if ([self respondsToSelector:@selector(interactivePopGestureRecognizer)] && animated == YES) {
        self.interactivePopGestureRecognizer.enabled = NO;
    }
    RCConversationContainerViewController *container = [RCConversationContainerViewController containerForViewController:self];
    if (!container) {
        if (self.childViewControllers.count == 1) {
            viewController.hidesBottomBarWhenPushed = YES;
        }
    } else if ([viewController isKindOfClass:[RCDChatViewController class]]) {
#if defined(__IPHONE_18_0)
        if (@available(iOS 18.0, *)) {
            viewController.hidesBottomBarWhenPushed = NO;
        } else {
            viewController.hidesBottomBarWhenPushed = YES;
        }
#else
        viewController.hidesBottomBarWhenPushed = YES;
#endif
    } else if (self.childViewControllers.count > 0) {
        viewController.hidesBottomBarWhenPushed = !container.isExpanded;
    }
    [super pushViewController:viewController animated:animated];
}

- (NSArray *)popToRootViewControllerAnimated:(BOOL)animated {
    if ([self respondsToSelector:@selector(interactivePopGestureRecognizer)] && animated == YES) {
        self.interactivePopGestureRecognizer.enabled = NO;
    }

    return [super popToRootViewControllerAnimated:animated];
}

- (NSArray *)popToViewController:(UIViewController *)viewController animated:(BOOL)animated {
    if ([self respondsToSelector:@selector(interactivePopGestureRecognizer)]) {
        self.interactivePopGestureRecognizer.enabled = NO;
    }
    return [super popToViewController:viewController animated:animated];
}

#pragma mark UINavigationControllerDelegate
- (BOOL)shouldHideTabBarForViewController:(UIViewController *)viewController {
    RCConversationContainerViewController *container = [RCConversationContainerViewController containerForViewController:self];
    if (container) {
        return container.currentConversationViewController ? !container.isExpanded : viewController.hidesBottomBarWhenPushed;
    }
    return viewController.hidesBottomBarWhenPushed;
}

- (void)updateTabBarForViewController:(UIViewController *)viewController animated:(BOOL)animated {
#if defined(__IPHONE_18_0)
    if (@available(iOS 18.0, *)) {
        UITabBarController *tabController = self.tabBarController;
        RCConversationContainerViewController *container = [RCConversationContainerViewController containerForViewController:self];
        if (!container || !viewController || tabController.selectedViewController != container) {
            return;
        }
        BOOL hidden = [self shouldHideTabBarForViewController:viewController];
        if (tabController.isTabBarHidden != hidden) {
            [tabController setTabBarHidden:hidden animated:animated];
        }
    }
#endif
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self updateTabBarForViewController:self.topViewController animated:NO];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self updateTabBarForViewController:self.topViewController animated:NO];
}

- (void)navigationController:(UINavigationController *)navigationController
     willShowViewController:(UIViewController *)viewController
                   animated:(BOOL)animated {
    [self updateTabBarForViewController:viewController animated:animated];
}

- (void)navigationController:(UINavigationController *)navigationController
       didShowViewController:(UIViewController *)viewController
                    animated:(BOOL)animate {
    [self updateTabBarForViewController:viewController animated:NO];
    // 导航过渡期间浮动 Tab 的图标可能不可用，页面显示完成后恢复红点布局。
    [self.tabBarController.tabBar layoutBadges];
    if ([self respondsToSelector:@selector(interactivePopGestureRecognizer)]) {
        self.interactivePopGestureRecognizer.enabled = YES;
    }
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if (gestureRecognizer != self.interactivePopGestureRecognizer || self.viewControllers.count <= 1) {
        return NO;
    }
    UIViewController *top = self.topViewController;
    if (self.splitViewController.isCollapsed && [top isKindOfClass:UINavigationController.class]) {
        UINavigationController *detail = (UINavigationController *)top;
        RCConversationContainerViewController *container = [RCConversationContainerViewController containerForViewController:self];
        return detail.viewControllers.count == 1 && detail.topViewController == container.currentConversationViewController &&
            self.visibleViewController == detail.topViewController && !self.transitionCoordinator && !detail.transitionCoordinator;
    }
    return self.visibleViewController == top;
}

@end
