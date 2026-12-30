#import <Foundation/Foundation.h>
#import <RongIMKit/RongIMKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface RCDIMConnectionErrorHandler : NSObject
@property (nonatomic, weak, nullable) UIWindow *window;
- (void)beginConnection;
- (void)stopRecovery;
- (void)handleConnectionError:(RCConnectErrorCode)errorCode;
- (void)handleConnectionStatus:(RCConnectionStatus)status;
@end

NS_ASSUME_NONNULL_END
