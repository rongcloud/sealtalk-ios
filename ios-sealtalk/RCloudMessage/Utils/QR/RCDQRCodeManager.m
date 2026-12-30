//
//  QRCodeManager.m
//  SealTalk
//
//  Created by 张改红 on 2019/6/3.
//  Copyright © 2019 RongCloud. All rights reserved.
//

#import "RCDQRCodeManager.h"
#import <Photos/PHPhotoLibrary.h>
#import <AVFoundation/AVFoundation.h>
#import <CoreImage/CoreImage.h>
#import <RongIMKit/RCKitCommonDefine.h>
#import <RongIMKit/RCAlertView.h>
@implementation RCDQRCodeManager
+ (UIImage *)getQRCodeImage:(NSString *)content {
    if (content.length == 0) {
        return nil;
    }
    CIFilter *filter = [CIFilter filterWithName:@"CIQRCodeGenerator"];
    [filter setValue:[content dataUsingEncoding:NSUTF8StringEncoding] forKey:@"inputMessage"];
    [filter setValue:@"H" forKey:@"inputCorrectionLevel"];
    CIImage *outputImage = filter.outputImage;
    if (!outputImage) {
        return nil;
    }
    CGAffineTransform transform = CGAffineTransformMakeScale(10.0, 10.0);
    outputImage = [outputImage imageByApplyingTransform:transform];
    CIContext *context = [CIContext contextWithOptions:nil];
    CGImageRef imageRef = [context createCGImage:outputImage fromRect:outputImage.extent];
    UIImage *image = imageRef ? [UIImage imageWithCGImage:imageRef] : nil;
    if (imageRef) {
        CGImageRelease(imageRef);
    }
    return image;
}

+ (NSString *)decodeQRCodeImage:(UIImage *)image {
    if (!image.CGImage) {
        return nil;
    }
    CIDetector *detector = [CIDetector detectorOfType:CIDetectorTypeQRCode
                                              context:nil
                                              options:@{CIDetectorAccuracy : CIDetectorAccuracyHigh}];
    NSArray<CIFeature *> *features =
        [detector featuresInImage:[CIImage imageWithCGImage:image.CGImage]];
    for (CIFeature *feature in features) {
        if ([feature isKindOfClass:[CIQRCodeFeature class]]) {
            return ((CIQRCodeFeature *)feature).messageString;
        }
    }
    return nil;
}

/** 校验是否有相机权限 */
+ (void)rcd_checkCameraAuthorizationStatusWithGrand:(void (^)(BOOL granted))permissionGranted {
    AVAuthorizationStatus videoAuthStatus = [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo];

    switch (videoAuthStatus) {
    // 已授权
    case AVAuthorizationStatusAuthorized: {
        permissionGranted(YES);
    } break;
    // 未询问用户是否授权
    case AVAuthorizationStatusNotDetermined: {
        // 提示用户授权
        [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo
                                 completionHandler:^(BOOL granted) {
                                     permissionGranted(granted);
                                 }];
    } break;
    // 用户拒绝授权或权限受限
    case AVAuthorizationStatusRestricted:
    case AVAuthorizationStatusDenied: {
        [self showAlertController:RCLocalizedString(@"cameraAccessRight")
                      cancelTitle:RCDLocalizedString(@"confirm")];
        permissionGranted(NO);
    } break;
    default:
        break;
    }
}

/** 校验是否有相册权限 */
+ (void)rcd_checkAlbumAuthorizationStatusWithGrand:(void (^)(BOOL granted))permissionGranted {

    PHAuthorizationStatus photoAuthStatus = [PHPhotoLibrary authorizationStatus];
    switch (photoAuthStatus) {
    // 已授权
    case PHAuthorizationStatusAuthorized: {
        permissionGranted(YES);
    } break;
    // 未询问用户是否授权
    case PHAuthorizationStatusNotDetermined: {
        [PHPhotoLibrary requestAuthorization:^(PHAuthorizationStatus status) {
            permissionGranted(status == PHAuthorizationStatusAuthorized);
        }];
    } break;
    // 用户拒绝授权或权限受限
    case PHAuthorizationStatusRestricted:
    case PHAuthorizationStatusDenied: {
        [self showAlertController:RCLocalizedString(@"PhotoAccessRight")
                      cancelTitle:RCDLocalizedString(@"confirm")];
        permissionGranted(NO);
    } break;
    default:
        break;
    }
}

+ (void)showAlertController:(NSString *)title cancelTitle:(NSString *)cancelTitle {
    [RCAlertView showAlertController:title message:nil cancelTitle:cancelTitle];
}

/** 手电筒开关 */
+ (void)rcd_FlashlightOn:(BOOL)on {
    AVCaptureDevice *captureDevice = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
    if ([captureDevice hasTorch] && [captureDevice hasFlash]) {
        [captureDevice lockForConfiguration:nil];
        if (on) {
            [captureDevice setTorchMode:AVCaptureTorchModeOn];
            [captureDevice setFlashMode:AVCaptureFlashModeOn];
        } else {
            [captureDevice setTorchMode:AVCaptureTorchModeOff];
            [captureDevice setFlashMode:AVCaptureFlashModeOff];
        }
        [captureDevice unlockForConfiguration];
    }
}

@end
