//
//  FirstViewController.m
//  RongCloud
//
//  Created by Liv on 14/10/31.
//  Copyright (c) 2014年 RongCloud. All rights reserved.
//

#import "RCDChatListViewController.h"
#import "KxMenu.h"
#import "RCDAddressBookViewController.h"
#import "RCDChatListCell.h"
#import "RCDChatViewController.h"
#import "RCDContactSelectedTableViewController.h"
#import "RCDSearchBar.h"
#import "RCDSearchViewController.h"
#import "RCDUIBarButtonItem.h"
#import <SDWebImage/UIImageView+WebCache.h>
#import "UITabBar+badge.h"
#import "RCDCommonString.h"
#import "RCDUserInfoManager.h"
#import "RCDLoginManager.h"
#import "RCDGroupNotificationMessage.h"
#import "RCDContactNotificationMessage.h"
#import "RCDScanQRCodeController.h"
#import "RCDAddFriendListViewController.h"
#import "RCDOpenClawIntroViewController.h"
#import "RCDGroupNoticeListController.h"
#import "RCDGroupConversationCell.h"
#import "RCDChatNotificationMessage.h"
#import "RCDUtilities.h"
#import "RCDNavigationViewController.h"
#import "RCDGroupManager.h"
#import "RCNDSearchViewController.h"
#import "RCNDChatListHeaderView.h"
#import "RCNDContactViewController.h"

@interface RCDChatListViewController () <UISearchBarDelegate, RCDSearchViewDelegate, RCIMClientReceiveMessageDelegate, RCSearchBarViewModelDelegate>
@property (nonatomic, strong) RCDNavigationViewController *searchNavigationController;
@property (nonatomic, strong) RCNDChatListHeaderView *headerView;
@property (nonatomic, assign) NSUInteger index;
@property (nonatomic, assign) BOOL isClick;
@property (nonatomic, copy) NSString *tabarBadge;
@property (nonatomic, strong) RCSearchBarViewModel *searchBarViewModel;
@end

@implementation RCDChatListViewController
#pragma mark - life cycle
- (id)init {
    self = [super init];
    if (self) {
        //设置要显示的会话类型
        [self setDisplayConversationTypes:@[
            @(ConversationType_PRIVATE),
            @(ConversationType_APPSERVICE),
            @(ConversationType_PUBLICSERVICE),
            @(ConversationType_GROUP),
            @(ConversationType_SYSTEM)
        ]];
        [self configTopPriorityIfNeed];
        //聚合会话类型
        [self setCollectionConversationType:@[ @(ConversationType_SYSTEM) ]];
    }
    return self;
}
- (void)configTopPriorityIfNeed {
    NSNumber *ret = [[NSUserDefaults standardUserDefaults] valueForKey: RCDDebugDisplayUserName];
    self.topPriority = [ret boolValue];;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    [self initSubviews];
    [self setTabBarStyle];
    [self registerNotification];
    [[RCCoreClient sharedCoreClient] addReceiveMessageDelegate: self];

}

- (void)viewWillLayoutSubviews{
    [super viewWillLayoutSubviews];
    //隐藏导航栏下那条线
    [self.navigationController.navigationBar setBackgroundImage:[UIImage new] forBarMetrics:UIBarMetricsDefault];
    [self.navigationController.navigationBar setShadowImage:[UIImage new]];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self updateConversationListHeaderWidth];
    [self updateBadgeValueForTabBarItem];
}

- (void)updateConversationListHeaderWidth {
    CGFloat width = CGRectGetWidth(self.conversationListTableView.bounds);
    UIView *header = self.conversationListTableView.tableHeaderView;
    CGRect headerFrame = header.frame;
    if (headerFrame.size.width != width) {
        headerFrame.size.width = width;
        header.frame = headerFrame;
        self.conversationListTableView.tableHeaderView = header;
    }
}

- (void)viewWillTransitionToSize:(CGSize)size
       withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {

    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];

    [coordinator animateAlongsideTransition:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        [self updateSubviews:size];
    }
        completion:^(id<UIViewControllerTransitionCoordinatorContext> context){

        }];
}

- (void)updateSubviews:(CGSize)size {
//    self.searchBar.frame = CGRectMake(0, 0, size.width, 44);
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.isClick = YES;
    [self setNaviItem];
    RCUserInfo *groupNotify = [[RCUserInfo alloc] initWithUserId:@"__system__" name:@"" portrait:nil];
    [[RCIM sharedRCIM] refreshUserInfoCache:groupNotify withUserId:@"__system__"];
    NSUserDefaults *std = [NSUserDefaults standardUserDefaults];
    
    BOOL disableUnkownMessage = [std boolForKey:RCDDebugDisableUnknownMessage];
    RCKitConfigCenter.message.showUnkownMessage = !disableUnkownMessage;
    
    BOOL showUnkownMessageNotification = [std boolForKey:RCDDebugShowUnkownMessageNotification];
    RCKitConfigCenter.message.showUnkownMessageNotificaiton = showUnkownMessageNotification;
    RCKitConfigCenter.message.enableQuoteV2 = [std boolForKey:RCDDebugEnableQuoteV2Key];
    RCKitConfigCenter.message.enableThreadMessage = [std boolForKey:RCDDebugEnableThreadMessageKey];
    RCKitConfigCenter.message.quoteMessageTypeWhiteList = [RCDUtilities quoteMessageTypeWhiteList];
    [self updateBadgeValueForTabBarItem];
}

- (void)dealloc {
    NSLog(@"%s", __func__);
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

#pragma mark - UISearchBarDelegate
- (void)searchBarTextDidBeginEditing:(UISearchBar *)searchBar {
    RCDSearchViewController *searchViewController = [[RCDSearchViewController alloc] init];
    searchViewController.delegate = self;
    [self showSearchViewController:searchViewController];
}

- (void)showSearchViewController:(UIViewController *)searchViewController {
    RCConversationContainerViewController *container =
        [RCConversationContainerViewController containerForViewController:self];
    if (container.isExpanded) {
        self.searchNavigationController = nil;
        [self.navigationController pushViewController:searchViewController animated:NO];
    } else {
        self.searchNavigationController = [[RCDNavigationViewController alloc] initWithRootViewController:searchViewController];
        self.searchNavigationController.modalPresentationStyle = UIModalPresentationFullScreen;
        [self presentViewController:self.searchNavigationController animated:NO completion:nil];
    }
}

#pragma mark - RCDSearchViewDelegate
- (void)searchViewControllerDidClickCancel {
    if (self.searchNavigationController) {
        [self.searchNavigationController dismissViewControllerAnimated:NO completion:nil];
    } else {
        [self.navigationController popViewControllerAnimated:NO];
    }
}

#pragma mark - SearchBar
- (BOOL)searchBarShouldBeginEditing:(UISearchBar *)searchBar {
    if ([RCIM sharedRCIM].currentDataSourceType == RCDataSourceTypeInfoManagement) {
        RCNDSearchViewModel *vm = [[RCNDSearchViewModel alloc] init];
        RCNDSearchViewController *searchViewController = [[RCNDSearchViewController alloc] initWithViewModel:vm];
        [self showSearchViewController:searchViewController];
    } else {
        RCDSearchViewController *searchViewController = [[RCDSearchViewController alloc] init];
        searchViewController.delegate = self;
        [self showSearchViewController:searchViewController];
    }
    return NO;
}

#pragma mark - UIScrollViewDelegate
- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    NSIndexPath *indexPath = [self.conversationListTableView indexPathForRowAtPoint:scrollView.contentOffset];
    self.index = indexPath.row;
}

- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView {
    //恢复conversationListTableView的自动回滚功能。
    self.conversationListTableView.contentInset = UIEdgeInsetsMake(0, 0, 0, 0);
}

#pragma mark - over method
/**
 *  点击进入会话页面
 *
 *  @param conversationModelType 会话类型
 *  @param model                 会话数据
 *  @param indexPath             indexPath description
 */
- (void)onSelectedTableRow:(RCConversationModelType)conversationModelType
         conversationModel:(RCConversationModel *)model
               atIndexPath:(NSIndexPath *)indexPath {
    RCConversationContainerViewController *container =
        [RCConversationContainerViewController containerForViewController:self];
    if (self.isClick || container.isExpanded) {
        self.isClick = NO;
        if ([model.targetId isEqualToString:RCDGroupNoticeTargetId]) {
            [self pushNoticeListVC];
            return;
        }
        if (model.conversationModelType == RC_CONVERSATION_MODEL_TYPE_PUBLIC_SERVICE ||
            conversationModelType == RC_CONVERSATION_MODEL_TYPE_NORMAL) {
            [self pushChatVC:model];
            return;
        }
        //聚合会话类型，此处自定设置。
        if (conversationModelType == RC_CONVERSATION_MODEL_TYPE_COLLECTION) {
            RCDChatListViewController *temp = [[RCDChatListViewController alloc] init];
            NSArray *array = [NSArray arrayWithObject:[NSNumber numberWithInteger:model.conversationType]];
            [temp setDisplayConversationTypes:array];
            [temp setCollectionConversationType:nil];
            temp.isEnteredToCollectionViewController = YES;
            [self.navigationController pushViewController:temp animated:YES];
        }

        //自定义会话类型
        if (conversationModelType == RC_CONVERSATION_MODEL_TYPE_CUSTOMIZATION) {
            if ([model.objectName isEqualToString:@"ST:ContactNtf"] ||
                [model.objectName isEqualToString:RCContactNotificationMessageIdentifier]) {
                [self pushAddressBook];
            }
        }
    }
}

//*********************插入自定义Cell*********************//
//插入自定义会话model
- (NSMutableArray *)willReloadTableData:(NSMutableArray *)dataSource {
    for (int i = 0; i < dataSource.count; i++) {
        RCConversationModel *model = dataSource[i];
        //筛选请求添加好友的系统消息，用于生成自定义会话类型的cell
        if ((model.conversationType == ConversationType_SYSTEM &&
             ([model.lastestMessage isMemberOfClass:[RCDContactNotificationMessage class]] ||
              [model.lastestMessage isMemberOfClass:[RCContactNotificationMessage class]])) ||
            [model.targetId isEqualToString:RCDGroupNoticeTargetId]) {
            model.conversationModelType = RC_CONVERSATION_MODEL_TYPE_CUSTOMIZATION;
        }
        if ([model.lastestMessage isKindOfClass:[RCGroupNotificationMessage class]]) {
            RCGroupNotificationMessage *groupNotification = (RCGroupNotificationMessage *)model.lastestMessage;
            if ([groupNotification.operation isEqualToString:@"Quit"]) {
                NSData *jsonData = [groupNotification.data dataUsingEncoding:NSUTF8StringEncoding];
                if (jsonData.length > 0) {
                    NSDictionary *dictionary =
                    [NSJSONSerialization JSONObjectWithData:jsonData options:NSJSONReadingMutableContainers error:nil];
                    NSDictionary *data =
                    [dictionary[@"data"] isKindOfClass:[NSDictionary class]] ? dictionary[@"data"] : nil;
                    NSString *nickName =
                    [data[@"operatorNickname"] isKindOfClass:[NSString class]] ? data[@"operatorNickname"] : nil;
                    if ([nickName isEqualToString:[RCIM sharedRCIM].currentUserInfo.name]) {
                        [[RCCoreClient sharedCoreClient] removeConversation:model.conversationType targetId:model.targetId];
                        [self refreshConversationTableViewIfNeeded];
                    }
                }
            }
        }
    }
    return dataSource;
}

//左滑删除
- (void)rcConversationListTableView:(UITableView *)tableView
                 commitEditingStyle:(UITableViewCellEditingStyle)editingStyle
                  forRowAtIndexPath:(NSIndexPath *)indexPath {
    RCConversationModel *model = self.conversationListDataSource[indexPath.row];
    if (model.conversationType == ConversationType_PRIVATE && [model.targetId isEqualToString:RCDGroupNoticeTargetId]) {
        [RCAlertView showAlertController:nil message:RCDLocalizedString(@"DeleteGroupNoticeList") actionTitles:nil cancelTitle:RCLocalizedString(@"Cancel") confirmTitle:RCLocalizedString(@"Confirm") preferredStyle:(UIAlertControllerStyleAlert) actionsBlock:nil cancelBlock:^{
            return;
        } confirmBlock:^{
            [RCDGroupManager clearGroupNoticeList:^(BOOL success) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (success) {
                        [self.conversationListDataSource removeObjectAtIndex:indexPath.row];
                        [self.conversationListTableView reloadData];
                        [[RCCoreClient sharedCoreClient] removeConversation:ConversationType_PRIVATE
                                                               targetId:RCDGroupNoticeTargetId];
                        
                        [self updateBadgeValueForTabBarItem];
                    } else {
                    }
                });
            }];
        } inViewController:self];
    }else {
        //可以从数据库删除数据
        [[RCCoreClient sharedCoreClient] removeConversation:model.conversationType targetId:model.targetId];
        [self.conversationListDataSource removeObjectAtIndex:indexPath.row];
        [self.conversationListTableView reloadData];
    }
}

//高度
- (CGFloat)rcConversationListTableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return 72.0f;
}

//自定义cell
- (RCConversationBaseCell *)rcConversationListTableView:(UITableView *)tableView
                                  cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    RCConversationModel *model = self.conversationListDataSource[indexPath.row];
    if ([model.targetId isEqualToString:RCDGroupNoticeTargetId]) {
        RCDGroupConversationCell *cell = [RCDGroupConversationCell cellWithTableView:tableView];
        [cell setDataModel:model];
        return cell;
    }
    RCDChatListCell *cell = [RCDChatListCell cellWithTableView:tableView];
    [cell setDataModel:model];
    return cell;
}
//*********************插入自定义Cell*********************//

//点击头像功能和点击cell功能同步
- (void)didTapCellPortrait:(RCConversationModel *)model {
    [self onSelectedTableRow:model.conversationModelType conversationModel:model atIndexPath:nil];
}

- (void)willDisplayConversationTableCell:(RCConversationBaseCell *)cell atIndexPath:(NSIndexPath *)indexPath {
    RCConversationModel *model = self.conversationListDataSource[indexPath.row];
    /*
    //会话有新消息通知的时候显示数字提醒，设置为NO,不显示数字只显示红点
    if (model.conversationType == ConversationType_PRIVATE) {
        ((RCConversationCell *)cell).isShowNotificationNumber = NO;
    }*/

    if (([model.lastestMessage isKindOfClass:[RCDChatNotificationMessage class]] ||
        [model.lastestMessage isKindOfClass:[RCDGroupNotificationMessage class]]) && model.draft.length == 0) {
        NSString *groupId;
        if (cell.model.conversationType == ConversationType_GROUP) {
            groupId = cell.model.targetId;
        }
        ((RCConversationCell *)cell).hideSenderName = YES;
        if ([cell.model.lastestMessage isKindOfClass:[RCDGroupNotificationMessage class]]) {
            RCDGroupNotificationMessage *message = (RCDGroupNotificationMessage *)cell.model.lastestMessage;
            ((RCConversationCell *)cell).messageContentLabel.text = [message getDigest:groupId];
        } else if ([cell.model.lastestMessage isMemberOfClass:RCDChatNotificationMessage.class]) {
            RCDChatNotificationMessage *message = (RCDChatNotificationMessage *)cell.model.lastestMessage;
            ((RCConversationCell *)cell).messageContentLabel.text = [message getDigest:groupId];
        }
    }
}

- (void)updateCellAtIndexPath:(NSIndexPath *)indexPath {
    RCConversationBaseCell *cell =
        (RCConversationBaseCell *)[self.conversationListTableView cellForRowAtIndexPath:indexPath];
    if (cell) {
        if ([cell.model.lastestMessage isKindOfClass:[RCDChatNotificationMessage class]] ||
            [cell.model.lastestMessage isKindOfClass:[RCDGroupNotificationMessage class]]) {
            NSString *groupId;
            if (cell.model.conversationType == ConversationType_GROUP) {
                groupId = cell.model.targetId;
            }
            ((RCConversationCell *)cell).hideSenderName = YES;
            if ([cell.model.lastestMessage isKindOfClass:[RCDGroupNotificationMessage class]]) {
                RCDGroupNotificationMessage *message = (RCDGroupNotificationMessage *)cell.model.lastestMessage;
                ((RCConversationCell *)cell).messageContentLabel.text = [message getDigest:groupId];
            } else if ([cell.model.lastestMessage isMemberOfClass:RCDChatNotificationMessage.class]) {
                RCDChatNotificationMessage *message = (RCDChatNotificationMessage *)cell.model.lastestMessage;
                ((RCConversationCell *)cell).messageContentLabel.text = [message getDigest:groupId];
            }
        }
    }
}

- (void)notifyUpdateUnreadMessageCount {
    [self updateBadgeValueForTabBarItem];
}

//收到消息监听
- (void)didReceiveMessageNotification:(NSNotification *)notification {
    __weak typeof(self) blockSelf_ = self;
    //处理好友请求
    RCMessage *message = notification.object;
    if ([message.content isMemberOfClass:[RCDContactNotificationMessage class]] ||
        [message.content isMemberOfClass:[RCContactNotificationMessage class]]) {
        if (message.conversationType != ConversationType_SYSTEM) {
            NSLog(@"好友消息要发系统消息！！！");
#if DEBUG
            @throw [[NSException alloc] initWithName:@"error" reason:@"好友消息要发系统消息！！！" userInfo:nil];
#endif
        }
        NSString *sourceUserId;
        if ([message.content isMemberOfClass:[RCDContactNotificationMessage class]]) {
            RCDContactNotificationMessage *_contactNotificationMsg = (RCDContactNotificationMessage *)message.content;
            sourceUserId = _contactNotificationMsg.sourceUserId;
        } else if ([message.content isMemberOfClass:[RCContactNotificationMessage class]]) {
            RCContactNotificationMessage *_contactNotificationMsg = (RCContactNotificationMessage *)message.content;
            sourceUserId = _contactNotificationMsg.sourceUserId;
        }

        if (sourceUserId == nil || sourceUserId.length == 0) {
            return;
        }
        //该接口需要替换为从消息体获取好友请求的用户信息
        [RCDUserInfoManager
            getUserInfoFromServer:sourceUserId
                         complete:^(RCUserInfo *user) {
                             RCDFriendInfo *rcduserinfo_ = [RCDFriendInfo new];
                             rcduserinfo_.name = user.name;
                             rcduserinfo_.userId = user.userId;
                             rcduserinfo_.portraitUri = user.portraitUri;

                             RCConversationModel *customModel = [RCConversationModel new];
                             customModel.conversationModelType = RC_CONVERSATION_MODEL_TYPE_CUSTOMIZATION;
                             customModel.extend = rcduserinfo_;
                             customModel.conversationType = message.conversationType;
                             customModel.targetId = message.targetId;
                             customModel.sentTime = message.sentTime;
                             customModel.receivedTime = message.receivedTime;
                             customModel.senderUserId = message.senderUserId;
                             customModel.lastestMessage = message.content;
                             //[_myDataSource insertObject:customModel atIndex:0];

                             // local cache for userInfo
                             NSDictionary *userinfoDic = @{
                                 @"username" : rcduserinfo_.name ?: @"",
                                 @"portraitUri" : rcduserinfo_.portraitUri ?: @""
                             };
                             [DEFAULTS setObject:userinfoDic forKey:sourceUserId];
                             [DEFAULTS synchronize];

                             dispatch_async(dispatch_get_main_queue(), ^{
                                 //调用父类刷新未读消息数
                                 [blockSelf_ refreshConversationTableViewWithConversationModel:customModel];
                                 [blockSelf_ notifyUpdateUnreadMessageCount];

                                 //当消息为RCDContactNotificationMessage时，没有调用super，如果是最后一条消息，可能需要刷新一下整个列表。
                                 //原因请查看super didReceiveMessageNotification的注释。
                                 NSNumber *left = [notification.userInfo objectForKey:@"left"];
                                 if (0 == left.integerValue) {
                                     [super refreshConversationTableViewIfNeeded];
                                 }
                             });
                         }];
    } else if ([message.content isKindOfClass:[RCDGroupNotificationMessage class]]) {
        RCDGroupNotificationMessage *groupNotif = (RCDGroupNotificationMessage *)message.content;
        if (![groupNotif.operation isEqualToString:RCDGroupMemberManagerRemove]) {
            [super didReceiveMessageNotification:notification];
        }
    } else {
        //调用父类刷新未读消息数
        [super didReceiveMessageNotification:notification];
    }
}

#pragma mark - target action
/**
 *  弹出层
 *
 *  @param sender sender description
 */
- (void)showMenu {
    NSArray *menuItems = @[
        [KxMenuItem menuItem:RCDLocalizedString(@"start_chatting")
                       image:[UIImage imageNamed:@"startchat_icon"]
                      target:self
                      action:@selector(pushChat:)],

        [KxMenuItem menuItem:RCDLocalizedString(@"create_groups")
                       image:[UIImage imageNamed:@"creategroup_icon"]
                      target:self
                      action:@selector(pushContactSelected:)],

        [KxMenuItem menuItem:RCDLocalizedString(@"add_contacts")
                       image:[UIImage imageNamed:@"addfriend_icon"]
                      target:self
                      action:@selector(pushAddFriend:)],

        [KxMenuItem menuItem:RCDLocalizedString(@"OpenClawMenuTitle")
                       image:[UIImage imageNamed:@"config"]
                      target:self
                      action:@selector(showOpenClawAssistant)],

        [KxMenuItem menuItem:RCDLocalizedString(@"qr_scan")
                       image:[UIImage imageNamed:@"scan"]
                      target:self
                      action:@selector(pushToQRScan)]
    ];
    UIBarButtonItem *addButtonItem = self.navigationItem.rightBarButtonItems.firstObject;
    UIView *addButton = addButtonItem.customView;
    UIWindow *window = addButton.window ?: [RCKitUtility getKeyWindow];
    CGRect targetFrame = [addButton convertRect:addButton.bounds toView:window];
    [KxMenu setTintColor:HEXCOLOR(0x000000)];
    [KxMenu setTitleFont:[UIFont systemFontOfSize:17]];
    [KxMenu showMenuInView:window
                  fromRect:targetFrame
                 menuItems:menuItems];
}

- (void)showOpenClawAssistant {
    RCDOpenClawIntroViewController *vc = [[RCDOpenClawIntroViewController alloc] init];
    [self showMenuViewController:vc];
}

- (void)showMenuViewController:(UIViewController *)viewController {
    RCConversationContainerViewController *container =
        [RCConversationContainerViewController containerForViewController:self];
    // 菜单流程独立于列表导航栈，避免单栏进入后展开时被限制在左栏。
    if (container) {
        RCDConversationActionNavigationController *navigation =
            [[RCDConversationActionNavigationController alloc] initWithRootViewController:viewController
                                                                   conversationContainer:container];
        [container presentViewController:navigation animated:YES completion:nil];
    } else {
        [self.navigationController pushViewController:viewController animated:YES];
    }
}

- (void)gotoNextConversation {
    NSUInteger i;
    //设置contentInset是为了滚动到底部的时候，避免conversationListTableView自动回滚。
    self.conversationListTableView.contentInset =
        UIEdgeInsetsMake(0, 0, self.conversationListTableView.frame.size.height, 0);
    for (i = self.index + 1; i < self.conversationListDataSource.count; i++) {
        RCConversationModel *model = self.conversationListDataSource[i];
        if (model.unreadMessageCount > 0) {
            NSIndexPath *scrollIndexPath = [NSIndexPath indexPathForRow:i inSection:0];
            self.index = i;
            [self.conversationListTableView scrollToRowAtIndexPath:scrollIndexPath
                                                  atScrollPosition:UITableViewScrollPositionTop
                                                          animated:YES];
            break;
        }
    }
    //滚动到起始位置
    if (i >= self.conversationListDataSource.count) {
        //    self.conversationListTableView.contentInset = UIEdgeInsetsMake(0, 0, 0, 0);
        for (i = 0; i < self.conversationListDataSource.count; i++) {
            RCConversationModel *model = self.conversationListDataSource[i];
            if (model.unreadMessageCount > 0) {
                NSIndexPath *scrollIndexPath = [NSIndexPath indexPathForRow:i inSection:0];
                self.index = i;
                [self.conversationListTableView scrollToRowAtIndexPath:scrollIndexPath
                                                      atScrollPosition:UITableViewScrollPositionTop
                                                              animated:YES];
                break;
            }
        }
    }
}

- (void)updateForSharedMessageInsertSuccess {
    [self refreshConversationTableViewIfNeeded];
}

- (void)refreshCell:(NSNotification *)notify {
    /*
     NSString *row = [notify object];
     RCConversationModel *model = [self.conversationListDataSource objectAtIndex:[row intValue]];
     model.unreadMessageCount = 0;
     NSIndexPath *indexPath=[NSIndexPath indexPathForRow:[row integerValue] inSection:0];
     dispatch_async(dispatch_get_main_queue(), ^{
     [self.conversationListTableView reloadRowsAtIndexPaths:[NSArray arrayWithObjects:indexPath,nil]
     withRowAnimation:UITableViewRowAnimationNone];
     });
     */
    [self refreshConversationTableViewIfNeeded];
    [self updateBadgeValueForTabBarItem];
}

#pragma mark - helper
- (void)registerNotification {
    //接收定位到未读数会话的通知
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(gotoNextConversation)
                                                 name:@"GotoNextConversation"
                                               object:nil];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(updateForSharedMessageInsertSuccess)
                                                 name:@"RCDSharedMessageInsertSuccess"
                                               object:nil];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(refreshCell:)
                                                 name:@"RefreshConversationList"
                                               object:nil];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(pushToQRScan)
                                                 name:RCDOpenQRCodeUrlNotification
                                               object:nil];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(updateBadgeValueForTabBarItem)
                                                 name:RCKitDispatchRecallMessageNotification
                                               object:nil];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(updateBadgeForTabBarItem)
                                                 name:RCDContactsRequestKey
                                               object:nil];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(didClearMessage)
                                                 name:RCDGroupClearMessageKey
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(updateBadgeForTabBarItem)
                                                 name:RCDGroupNoticeUpdateKey
                                               object:nil];
}

- (void)didClearMessage {
    [self refreshConversationTableViewIfNeeded];
    [self updateBadgeValueForTabBarItem];
}

- (void)updateBadgeValueForTabBarItem {
    __block int count = [RCDUtilities getTotalUnreadCount];
    NSString *badge;
    if (count <= 99) {
        badge = [NSString stringWithFormat:@"%d", count];
    } else if (count > 99 && count < 1000) {
        badge = [NSString stringWithFormat:@"99+"];
    } else {
        badge = [NSString stringWithFormat:@"···"];
    }
    if ([badge isEqualToString:self.tabarBadge]) {
        return;
    }else{
        self.tabarBadge = badge;
    }
    __weak typeof(self) __weakSelf = self;

    dispatch_async(dispatch_get_main_queue(), ^{
        if (count > 0) {
            [__weakSelf.tabBarController.tabBar showBadgeOnItemIndex:0 badgeValue:count];

        } else {
            [__weakSelf.tabBarController.tabBar hideBadgeOnItemIndex:0];
        }

    });
}

- (void)updateBadgeForTabBarItem {
   
}


- (void)pushNoticeListVC {
    RCDGroupNoticeListController *noticeListVC = [[RCDGroupNoticeListController alloc] init];
    [self.navigationController pushViewController:noticeListVC animated:YES];
}

/**
 *  发起聊天
 *
 *  @param sender sender description
 */
- (void)pushChat:(id)sender {
    if ([[RCIM sharedRCIM]currentDataSourceType] == RCDataSourceTypeInfoProvider) {
        RCDContactSelectedTableViewController *contactSelectedVC =
            [[RCDContactSelectedTableViewController alloc] initWithTitle:RCDLocalizedString(@"select_contact")
                                               isAllowsMultipleSelection:NO];
        [self showMenuViewController:contactSelectedVC];
    } else {
        RCNDContactViewModel *vm = [RCNDContactViewModel new];
//        vm.forwardDelegate = self;
        RCNDContactViewController *contactSelectedVC = [[RCNDContactViewController alloc] initWithViewModel:vm];
        [self showMenuViewController:contactSelectedVC];

    }
 
}
//- (void)userDidSelectedForwardViewModel:(RCNDQRForwardSelectCellViewModel *)viewModel
//                   parentViewController:(UIViewController *)controller; {
//    
//}
- (void)pushChatVC:(RCConversationModel *)model {
    RCConversationContainerViewController *container =
        [RCConversationContainerViewController containerForViewController:self];
    if (container) {
        [container showConversationModel:model animated:YES];
    } else {
        [self showConversationViewController:[self conversationViewControllerForModel:model] animated:YES];
    }
}

- (RCConversationViewController *)conversationViewControllerForModel:(RCConversationModel *)model {
    NSUserDefaults *userDefault = [NSUserDefaults standardUserDefaults];
    BOOL enable = [[userDefault valueForKey:RCDDebugDisableSystemEmoji] boolValue];
    
    RCDChatViewController *chatVC = [[RCDChatViewController alloc] init];
    chatVC.conversationType = model.conversationType;
    chatVC.targetId = model.targetId;
    chatVC.channelId = model.channelId;
    chatVC.title = model.conversationTitle;
    if (model.conversationModelType == RC_CONVERSATION_MODEL_TYPE_NORMAL) {
        chatVC.unReadMessage = model.unreadMessageCount;
        chatVC.enableNewComingMessageIcon = YES; //开启消息提醒
        chatVC.enableUnreadMessageIcon = YES;
        if (model.conversationType == ConversationType_SYSTEM) {
            chatVC.title = RCDLocalizedString(@"de_actionbar_sub_system");
        } else if (model.conversationType == ConversationType_PRIVATE) {
            chatVC.displayUserNameInCell = [[userDefault valueForKey:RCDDebugDisplayUserName] boolValue];
        }
    }
    NSInteger num = [DEFAULTS integerForKey:RCDChatroomDefalutHistoryMessageCountKey];
    if (num > 0) {
        chatVC.defaultMessageCount = [@(num) intValue];
    }

    chatVC.disableSystemEmoji = enable;
    return chatVC;
}

/**
 *  创建群组
 *
 *  @param sender sender description
 */
- (void)pushContactSelected:(id)sender {
    RCDContactSelectedTableViewController *contactSelectedVC =
        [[RCDContactSelectedTableViewController alloc] initWithTitle:RCDLocalizedString(@"select_contact")
                                           isAllowsMultipleSelection:YES];
    contactSelectedVC.groupOptionType = RCDContactSelectedGroupOptionTypeCreate;
    [self showMenuViewController:contactSelectedVC];
}

/**
 *  添加好友
 *
 *  @param sender sender description
 */
- (void)pushAddFriend:(id)sender {
    
    RCDAddFriendListViewController *addFriendListVC = [[RCDAddFriendListViewController alloc] init];
    [self showMenuViewController:addFriendListVC];
}

- (void)pushAddressBook {
    RCDAddressBookViewController *addressBookVC = [[RCDAddressBookViewController alloc] init];
    [self.navigationController pushViewController:addressBookVC animated:YES];
}

- (void)pushToQRScan {
    RCDScanQRCodeController *qrcodeVC = [[RCDScanQRCodeController alloc] init];
    [self showMenuViewController:qrcodeVC];
}

- (void)setTabBarStyle {
    return;
    [[UITabBarItem appearance]
        setTitleTextAttributes:[NSDictionary dictionaryWithObjectsAndKeys:RCDDYCOLOR(0x999999, 0xffffff),
                                                                          UITextAttributeTextColor, nil]
                      forState:UIControlStateNormal];

    [[UITabBarItem appearance]
        setTitleTextAttributes:[NSDictionary dictionaryWithObjectsAndKeys:RCDDYCOLOR(0x0099ff, 0x0099ff),
                                                                          UITextAttributeTextColor, nil]
                      forState:UIControlStateSelected];
    [[UITabBar appearance] setBarTintColor:RCDDYCOLOR(0xffffff, 0x1c1c1c)];
    [UITabBar appearance].translucent = NO;
}

- (void)initSubviews {
    self.edgesForExtendedLayout = UIRectEdgeNone;
    self.navigationController.navigationBar.translucent = NO;
    //设置tableView样式
    self.conversationListTableView.tableFooterView = [UIView new];
    self.conversationListTableView.tableHeaderView = self.headerView;
    [self.headerView configureSearchBar:self.searchBarViewModel.searchBar];
    // 设置在NavigatorBar中显示连接中的提示
    self.showConnectingStatusOnNavigatorBar = YES;
    //定位未读数会话
    self.index = 0;
}

- (void)setNaviItem {
    RCDUIBarButtonItem *rightBtn = [[RCDUIBarButtonItem alloc] initContainImage:[UIImage imageNamed:@"add"] target:self action:@selector(showMenu)];
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 270100
    if (@available(iOS 27.1, *)) {
        rightBtn.axisBehavior = UIBarButtonItemAxisBehaviorVerticalPreferred;
    }
#endif
    self.navigationItem.rightBarButtonItems = @[ rightBtn ];
    self.navigationItem.title = RCDLocalizedString(@"Messages");
}
#pragma mark - RCIMClientReceiveMessageDelegate

- (void)onReceived:(RCMessage *)message left:(int)nLeft object:(nullable id)object {
    if ([message.content isKindOfClass:[RCDGroupNotificationMessage class]]) {
        RCDGroupNotificationMessage *groupNotification = (RCDGroupNotificationMessage *)message.content;
        if ([groupNotification.operation isEqualToString:@"Dismiss"]) {
            [[RCCoreClient sharedCoreClient] removeConversation:message.conversationType
                                                       targetId:message.targetId
                                                     completion:nil];
        }

    }
}
#pragma mark - geter & setter
- (RCSearchBarViewModel *)searchBarViewModel {
    if (!_searchBarViewModel) {
        _searchBarViewModel = [RCSearchBarViewModel new];
        _searchBarViewModel.delegate = self;
    }
    return _searchBarViewModel;
}
- (RCNDChatListHeaderView *)headerView {
    if (!_headerView) {
        CGRect frame = CGRectMake(0, 0, self.conversationListTableView.frame.size.width, 68);
        _headerView = [[RCNDChatListHeaderView alloc] initWithFrame:frame];
    }
    return _headerView;
}
@end
