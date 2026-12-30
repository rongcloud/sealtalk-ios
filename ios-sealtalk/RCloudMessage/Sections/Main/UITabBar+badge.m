//
//  UITabBar+badge.m
//  RCloudMessage
//
//  Created by Jue on 16/7/1.
//  Copyright © 2016年 RongCloud. All rights reserved.
//

#import "UITabBar+badge.h"
#import "RCDTabBarBtn.h"
#import "UIColor+RCColor.h"
#import "RCDCommonDefine.h"
#import <objc/runtime.h>

#define RCDTabBarButtonTagFrom 888

@interface RCDTabBarBadgeContainer : UIView
@property (nonatomic, weak) UITabBar *tabBar;
@property (nonatomic, assign) BOOL layoutPending;
@property (nonatomic, assign) BOOL findingTabButtons;
@end

@implementation RCDTabBarBadgeContainer

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.findingTabButtons) {
        return nil;
    }
    UIView *hit = [super hitTest:point withEvent:event];
    return hit == self ? nil : hit;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self.tabBar layoutBadges];
}

@end

@implementation UITabBar (badge)

- (RCDTabBarBadgeContainer *)rcd_badgeContainer {
    RCDTabBarBadgeContainer *container = objc_getAssociatedObject(self, _cmd);
    if (!container) {
        container = [[RCDTabBarBadgeContainer alloc] initWithFrame:self.bounds];
        container.tabBar = self;
        objc_setAssociatedObject(self, _cmd, container, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self addSubview:container];
    }
    return container;
}

- (void)bringBadgeToFrontOnItemIndex:(int)index {
    NSInteger tag = RCDTabBarButtonTagFrom + index;
    RCDTabBarBadgeContainer *container = objc_getAssociatedObject(self, @selector(rcd_badgeContainer));
    RCDTabBarBtn *badge = [container viewWithTag:tag];
    if (badge) {
        [container bringSubviewToFront:badge];
        [container.superview bringSubviewToFront:container];
    }
}

- (void)showBadgeOnItemIndex:(int)index {
    [self showBadgeOnItemIndex:index badgeValue:0];
}

- (void)showBadgeOnItemIndex:(int)index badgeValue:(int)badgeValue {
    [self showBadgeOnItemIndex:index badgeValue:badgeValue userInteractionEnabled:YES];
}

- (void)showBadgeOnItemIndex:(int)index badgeValue:(int)badgeValue userInteractionEnabled:(BOOL)enable {
    NSInteger tag = RCDTabBarButtonTagFrom + index;
    RCDTabBarBadgeContainer *container = [self rcd_badgeContainer];
    RCDTabBarBtn *badge = [container viewWithTag:tag];
    CGFloat width = badgeValue > 0 ? 16 : 10;
    if (badgeValue >= 10 && badgeValue < 100) {
        width = 22;
    } else if (badgeValue >= 100 && badgeValue < 1000) {
        width = 30;
    }
    CGRect decideFrame = CGRectMake(0, 0, width, badgeValue > 0 ? 16 : 10);
    if (!badge) {
        badge = [[RCDTabBarBtn alloc] initWithFrame:decideFrame];
        badge.tabBar = self;
        badge.alpha = 0;
        badge.tag = tag;
        [container addSubview:badge];
        [container insertSubview:badge.samllCircleView belowSubview:badge];
        badge.samllCircleView.hidden = YES;
    }
    badge.bounds = (CGRect){CGPointZero, decideFrame.size};
    badge.layer.cornerRadius = badge.frame.size.height / 2;
    badge.hidden = NO;
    if (badgeValue) {
        badge.userInteractionEnabled = enable;
        if (badgeValue <= 99) {
            badge.unreadCount = [NSString stringWithFormat:@"%d", badgeValue];
        } else if (badgeValue > 99 && badgeValue < 1000) {
            badge.unreadCount = [NSString stringWithFormat:@"99+"];
        } else {
            badge.unreadCount = [NSString stringWithFormat:@"···"];
        }
    } else {
        badge.userInteractionEnabled = NO;
        badge.unreadCount = @"";
    }
    [self layoutBadges];
}

//隐藏小红点
- (void)hideBadgeOnItemIndex:(int)index {
    RCDTabBarBadgeContainer *container = objc_getAssociatedObject(self, @selector(rcd_badgeContainer));
    RCDTabBarBtn *badge = [container viewWithTag:RCDTabBarButtonTagFrom + index];
    badge.hidden = YES;
    badge.samllCircleView.hidden = YES;
}

- (void)layoutBadges {
    RCDTabBarBadgeContainer *container = objc_getAssociatedObject(self, @selector(rcd_badgeContainer));
    if (!container || container.layoutPending) {
        return;
    }
    container.layoutPending = YES;
    __weak UITabBar *tabBar = self;
    // 合并同一轮布局请求，并等待系统浮动 Tab 完成子视图布局。
    dispatch_async(dispatch_get_main_queue(), ^{
        container.layoutPending = NO;
        [tabBar rcd_layoutBadges];
    });
}

- (void)rcd_layoutBadges {
    RCDTabBarBadgeContainer *badgeContainer = objc_getAssociatedObject(self, @selector(rcd_badgeContainer));
    BOOL hasVisibleBadge = NO;
    for (UIView *view in badgeContainer.subviews) {
        if ([view isKindOfClass:[RCDTabBarBtn class]]) {
            // 拖拽及回弹期间不迁移容器或改变锚点，结束后由按钮请求刷新。
            if (((RCDTabBarBtn *)view).badgeInteractionActive) {
                return;
            }
            hasVisibleBadge |= !view.hidden;
        }
    }
    if (!hasVisibleBadge || !self.window) {
        return;
    }
    badgeContainer.findingTabButtons = YES;
    NSMutableArray<UIView *> *tabButtons = [NSMutableArray array];
    UIView *badgeHost = nil;
    // 红点必须在浮动按钮的玻璃合成分支之外，否则数字会被玻璃效果模糊。
    for (UIView *container = self; container && ![container isKindOfClass:[UIWindow class]];
         container = container.superview) {
        NSMutableArray<UIView *> *candidates = [NSMutableArray array];
        [self rcd_findTabButtonsInView:container hitTestRoot:container intoArray:candidates];
        if (candidates.count == self.items.count && candidates.count > 0) {
            [tabButtons addObjectsFromArray:candidates];
            badgeHost = [self commonSuperviewForViews:[candidates arrayByAddingObject:self]];
            break;
        }
    }
    badgeContainer.findingTabButtons = NO;
    if (badgeHost) {
        if (badgeContainer.superview != badgeHost) {
            [badgeHost addSubview:badgeContainer];
        }
        if (!CGRectEqualToRect(badgeContainer.frame, badgeHost.bounds)) {
            badgeContainer.frame = badgeHost.bounds;
        }
        if (badgeHost.subviews.lastObject != badgeContainer) {
            [badgeHost bringSubviewToFront:badgeContainer];
        }
    }
    [self sortTabButtons:tabButtons];
    for (NSInteger index = 0; index < self.items.count; index++) {
        RCDTabBarBtn *badge = [badgeContainer viewWithTag:RCDTabBarButtonTagFrom + index];
        if (!badge || badge.hidden) {
            continue;
        }
        UIView *icon = index < tabButtons.count ? [self badgeIconInView:tabButtons[index]] : nil;
        CGRect iconFrame = icon ? [icon convertRect:icon.bounds toView:badgeContainer] : CGRectZero;
        badge.alpha = CGRectIsEmpty(iconFrame) ? 0 : 1;
        if (CGRectIsEmpty(iconFrame)) {
            continue;
        }
        CGRect frame = badge.frame;
        frame.origin = CGPointMake(CGRectGetMaxX(iconFrame) - 6, CGRectGetMinY(iconFrame) - 4);
        if (!CGRectEqualToRect(badge.frame, frame)) {
            badge.frame = frame;
        }
        badge.samllCircleView.center = badge.center;
    }
}

- (void)sortTabButtons:(NSMutableArray<UIView *> *)tabButtons {
    if (tabButtons.count < 2) {
        return;
    }
    CGRect extent = CGRectNull;
    for (UIView *button in tabButtons) {
        extent = CGRectUnion(extent, [button convertRect:button.bounds toView:self]);
    }
    BOOL vertical = CGRectGetHeight(extent) > CGRectGetWidth(extent);
    BOOL rightToLeft = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    [tabButtons sortUsingComparator:^NSComparisonResult(UIView *left, UIView *right) {
        CGPoint leftCenter = [left.superview convertPoint:left.center toView:self];
        CGPoint rightCenter = [right.superview convertPoint:right.center toView:self];
        CGFloat leftValue = vertical ? leftCenter.y : leftCenter.x;
        CGFloat rightValue = vertical ? rightCenter.y : rightCenter.x;
        if (leftValue == rightValue) {
            return NSOrderedSame;
        }
        BOOL ascending = leftValue < rightValue;
        if (!vertical && rightToLeft) {
            ascending = !ascending;
        }
        return ascending ? NSOrderedAscending : NSOrderedDescending;
    }];
}

- (UIView *)commonSuperviewForViews:(NSArray<UIView *> *)views {
    UIView *candidate = views.firstObject.superview;
    while (candidate) {
        BOOL containsAll = YES;
        for (UIView *view in views) {
            if (view != candidate && ![view isDescendantOfView:candidate]) {
                containsAll = NO;
                break;
            }
        }
        if (containsAll) {
            return candidate;
        }
        candidate = candidate.superview;
    }
    return nil;
}

- (UIView *)badgeIconInView:(UIView *)view {
    if (view.hidden || view.alpha == 0) {
        return nil;
    }
    if ([view isKindOfClass:[UIImageView class]] && ((UIImageView *)view).image) {
        return view;
    }
    for (UIView *subview in view.subviews) {
        UIView *icon = [self badgeIconInView:subview];
        if (icon) {
            return icon;
        }
    }
    return nil;
}

- (void)rcd_findTabButtonsInView:(UIView *)view
                   hitTestRoot:(UIView *)root
                     intoArray:(NSMutableArray<UIView *> *)array {
    for (UIView *subview in view.subviews) {
        if ([subview isKindOfClass:[RCDTabBarBadgeContainer class]] || subview.hidden || subview.alpha == 0) {
            continue;
        }
        NSString *className = NSStringFromClass(subview.class);
        if ([className isEqualToString:@"UITabBarButton"] || [className isEqualToString:@"_UITabButton"]) {
            // 系统同时保留选中态副本；仅使用实际接收触摸的按钮，避免重复计入同一 Tab。
            CGPoint center = [subview convertPoint:CGPointMake(CGRectGetMidX(subview.bounds),
                                                              CGRectGetMidY(subview.bounds))
                                            toView:root];
            UIView *hit = [root hitTest:center withEvent:nil];
            if (hit == subview || [hit isDescendantOfView:subview]) {
                [array addObject:subview];
            }
        } else {
            [self rcd_findTabButtonsInView:subview hitTestRoot:root intoArray:array];
        }
    }
}
@end
