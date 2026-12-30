#import "RCDIMConnectionErrorHandler.h"
#import "RCDCommonString.h"
#import "RCDIMService.h"
#import "RCDLoginManager.h"
#import "RCDNavigationViewController.h"
#import "RCNDLoginViewController.h"

@interface RCDIMConnectionErrorHandler ()
@property (nonatomic, assign) BOOL isRefreshingToken;
@property (nonatomic, assign) BOOL hasConnectedSession;
@property (nonatomic, copy) NSString *pendingToken;
@property (nonatomic, assign) NSUInteger requestID;
@property (nonatomic, assign) NSInteger refreshAttempts;
@property (nonatomic, assign) BOOL stopped;
@property (nonatomic, weak) UIAlertController *activeAlert;
@property (nonatomic, assign) BOOL showingTimeout;
@end

@implementation RCDIMConnectionErrorHandler

- (void)resetRecovery {
    self.requestID += 1;
    self.isRefreshingToken = NO;
    self.hasConnectedSession = NO;
    self.pendingToken = nil;
    self.refreshAttempts = 0;
}

- (void)beginConnection {
    [self resetRecovery];
    self.stopped = NO;
    [self.activeAlert dismissViewControllerAnimated:NO completion:nil];
    self.activeAlert = nil;
}

- (void)stopRecovery {
    [self resetRecovery];
    self.stopped = YES;
    if (self.showingTimeout) {
        [self.activeAlert dismissViewControllerAnimated:NO completion:nil];
        self.activeAlert = nil;
    }
}

- (void)handleConnectionError:(RCConnectErrorCode)errorCode {
    rcd_dispatch_main_async_safe(^{
        if (self.stopped) {
            return;
        }
        if (errorCode == RC_CONN_TOKEN_INCORRECT || errorCode == RC_CONN_TOKEN_EXPIRE) {
            if (!self.isRefreshingToken) {
                [self refreshToken];
            }
        } else if (errorCode == RC_CONNECT_TIMEOUT) {
            [self showAlert:RCDLocalizedString(@"connection_timeout") allowsRetry:YES];
        } else {
            NSString *message = errorCode == RC_CONN_USER_BLOCKED
                ? RCDLocalizedString(@"connection_account_banned")
                : RCDLocalizedString(@"connection_login_failed");
            [self logoutWithMessage:message];
        }
    });
}

- (void)handleConnectionStatus:(RCConnectionStatus)status {
    rcd_dispatch_main_async_safe(^{
        if (status == ConnectionStatus_SignOut) {
            [self stopRecovery];
            return;
        }
        if (self.stopped) {
            return;
        }
        switch (status) {
            case ConnectionStatus_Connected:
                self.hasConnectedSession = YES;
                break;
            case ConnectionStatus_TOKEN_INCORRECT:
                [self handleConnectionError:RC_CONN_TOKEN_INCORRECT];
                break;
            case ConnectionStatus_Timeout:
                [self handleConnectionError:RC_CONNECT_TIMEOUT];
                break;
            case ConnectionStatus_KICKED_OFFLINE_BY_OTHER_CLIENT:
                [self logoutWithMessage:RCDLocalizedString(@"accout_kicked")];
                break;
            case ConnectionStatus_DISCONN_EXCEPTION:
                [self logoutWithMessage:RCDLocalizedString(@"connection_account_banned")];
                break;
            case ConnectionStatus_USER_ABANDON:
                [self logoutWithMessage:RCDLocalizedString(@"Your_account_has_been_logout")];
                break;
            default:
                break;
        }
    });
}

- (void)refreshToken {
    if (self.refreshAttempts >= 3) {
        [self logoutWithMessage:RCDLocalizedString(self.hasConnectedSession
            ? @"connection_session_invalid" : @"connection_login_failed")];
        return;
    }
    self.isRefreshingToken = YES;
    self.refreshAttempts += 1;
    NSUInteger requestID = ++self.requestID;
    [RCDLoginManager getToken:^(BOOL success, NSString *token, NSString *userId) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (self.stopped || requestID != self.requestID) {
                return;
            }
            if (!success || token.length == 0) {
                [self refreshToken];
            } else {
                [self connectWithToken:token];
            }
        });
    }];
}

- (void)connectWithToken:(NSString *)token {
    self.isRefreshingToken = YES;
    self.pendingToken = token;
    NSUInteger requestID = ++self.requestID;
    [[RCDIMService sharedService] connectWithToken:token dbOpened:^(RCDBErrorCode code) {}
        success:^(NSString *userId) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (self.stopped || requestID != self.requestID) {
                    return;
                }
                self.isRefreshingToken = NO;
                self.hasConnectedSession = YES;
                self.pendingToken = nil;
                self.refreshAttempts = 0;
                [DEFAULTS setObject:token forKey:RCDIMTokenKey];
                [RCDNotificationServiceDefaults setObject:token forKey:RCDIMTokenKey];
                [DEFAULTS synchronize];
            });
        } error:^(RCConnectErrorCode errorCode) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (self.stopped || requestID != self.requestID) {
                    return;
                }
                if (errorCode == RC_CONN_TOKEN_INCORRECT || errorCode == RC_CONN_TOKEN_EXPIRE) {
                    [self refreshToken];
                } else {
                    self.isRefreshingToken = NO;
                    [self handleConnectionError:errorCode];
                }
            });
        }];
}

- (void)logoutWithMessage:(NSString *)message {
    [self stopRecovery];
    [[RCIM sharedRCIM] logout];
    [DEFAULTS removeObjectForKey:RCDIMTokenKey];
    [RCDNotificationServiceDefaults removeObjectForKey:RCDIMTokenKey];
    [DEFAULTS synchronize];
    [self showAlert:message allowsRetry:NO];
}

- (void)showAlert:(NSString *)message allowsRetry:(BOOL)allowsRetry {
    if (self.activeAlert && self.showingTimeout == allowsRetry) {
        return;
    }
    UIViewController *presenter = self.window.rootViewController;
    while (presenter.presentedViewController) {
        presenter = presenter.presentedViewController;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:nil message:message
        preferredStyle:UIAlertControllerStyleAlert];
    self.activeAlert = alert;
    self.showingTimeout = allowsRetry;
    if (allowsRetry) {
        [alert addAction:[UIAlertAction actionWithTitle:RCDLocalizedString(@"connection_retry")
            style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
                self.activeAlert = nil;
                if (self.stopped || self.isRefreshingToken) {
                    return;
                }
                NSString *token = self.pendingToken ?: [DEFAULTS objectForKey:RCDIMTokenKey];
                if (token.length > 0) {
                    [self connectWithToken:token];
                } else {
                    [self logoutWithMessage:RCDLocalizedString(@"connection_login_failed")];
                }
            }]];
    }
    [alert addAction:[UIAlertAction actionWithTitle:RCDLocalizedString(allowsRetry ? @"cancel" : @"i_know")
        style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
            self.activeAlert = nil;
            if (!allowsRetry) {
                RCNDLoginViewController *loginVC = [[RCNDLoginViewController alloc] init];
                self.window.rootViewController = [[RCDNavigationViewController alloc] initWithRootViewController:loginVC];
            }
        }]];
    if ([presenter isKindOfClass:[UIAlertController class]]) {
        UIViewController *parent = presenter.presentingViewController;
        [presenter dismissViewControllerAnimated:NO completion:^{
            if (self.activeAlert == alert) {
                [parent presentViewController:alert animated:YES completion:nil];
            }
        }];
    } else {
        [presenter presentViewController:alert animated:YES completion:nil];
    }
}

@end
