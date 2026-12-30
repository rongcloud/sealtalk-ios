# SealTalk 模拟器构建适配

本文记录当前 `RCIMSDK.xcworkspace` 使用 Xcode 27 构建 SealTalk 模拟器版本所需的配置。模拟器版本用于验证 IMKit 与 SealTalk 的 IM 功能；通话、讯飞语音输入和部分诊断 SDK 不在这套构建中验证。`ios-sealtalk/framework/` 是各 SDK 的构建产物副本目录，仍保持在 `.gitignore` 中。

## 修改清单

| 位置 | 怎么修改 | 为什么修改 |
| --- | --- | --- |
| `ios-imsdk` 中的 13 个组件 `*.xcodeproj/project.pbxproj`、`protocol-cpp/protocol_cpp.xcodeproj/project.pbxproj` | 为模拟器 SDK 设置 `IPHONEOS_DEPLOYMENT_TARGET = 15.0` 和 `ONLY_ACTIVE_ARCH = YES`。涉及 `chatroom`、`contactcard`、`customerservice`、`discussion`、`imkit`、`imlib`、`imlibcore`、`location`、`locationkit`、`publicservice`、`sight`、`sticker`、`translation`。 | 让联编组件使用 Xcode 27 可接受的模拟器部署目标，并只构建当前模拟器架构。真机的部署目标由原有配置控制。 |
| `ios-sealtalk/Podfile` | 将 Pods 的平台和生成的 Pod targets 部署目标设为 iOS 15；使用 `SEALTALK_SIMULATOR=1` 时不安装 Bugly、UMAPM、UMCCommon、UMDevice、DoraemonKit。 | 旧 Pod 目标与 Xcode 27 模拟器构建要求不匹配；DoraemonKit 的 `DoraemonLoadAnalyze.framework` 包含真机 arm64 二进制，不能作为 arm64 模拟器二进制链接。 |
| `ios-sealtalk/Podfile` 的 `post_install` | 在生成的 AFNetworking 源文件中移除 `<netinet6/in6.h>` 导入，保留 `<netinet/in.h>` 提供的类型。 | Xcode 27 SDK 不再将前者作为可直接导入的公开头文件。补丁作用于安装后的 Pods，重新 `pod install` 时会重做。 |
| `ios-sealtalk/RCloudMessage.xcodeproj/project.pbxproj` | 将 SealTalk 及相关 target 的部署目标调整到 iOS 15，取消模拟器排除 arm64；保留通话、RTC、讯飞和数美库的链接，以及通话和 RTC 动态库的嵌入，并补入当前 IM 构建需要的系统框架。 | 使 Apple Silicon 模拟器可以按原生 arm64 构建纯 IM 宿主，同时保留真机所需的依赖。讯飞和数美为静态库，只链接，不嵌入。 |
| `ios-sealtalk/RCloudMessage.xcodeproj/project.pbxproj` 的 SealTalk 全部构建配置 | 设置 `EXCLUDED_SOURCE_FILE_NAMES[sdk=iphonesimulator*]`，列出 `RongCallKit.framework`、`RongCallLib.framework`、`RongRTCLib.framework`、`RongiFlyKit.framework`、`iflyMSC.framework`、`libSmAntiFraud.a`，以及 `RongCallKit.bundle`、`RongCallKit.strings`、`RongCloudiFly.bundle`。 | 仅在模拟器构建时排除相关链接、嵌入和资源复制，避免链接真机二进制或要求未启用组件的产物存在；真机仍使用这些库和资源。 |
| `ios-sealtalk/before_build.sh` | 根据 `PLATFORM_NAME` 等环境变量选择 `iphonesimulator.sdk` 或 `iphoneos.sdk` 下的 IM 组件产物；模拟器跳过讯飞和通话组件复制，真机从对应平台产物复制。复制时检查必需的 framework 是否存在，并在真机导出时才按需剔除旧架构。 | 防止误用其他平台的二进制；模拟器不依赖已排除组件的构建产物。脚本不会改变 Xcode 的文件引用，因此仍需要上一行的排除规则。 |
| `ios-sealtalk/RCloudMessage/Supporting Files/Info.plist`、`RCloudMessage/AppDelegate.m`、`AppDelegate.h` | 配置单 Scene 入口，Scene 连接时绑定当前窗口；在 `TARGET_OS_SIMULATOR` 条件下不引用或初始化通话、RTC、讯飞、DoraemonKit、友盟等未参与模拟器构建的功能。 | 保证宿主在模拟器启动，并避免编译或运行时访问已排除的组件。Scene 还为运行中窗口尺寸变化提供宿主生命周期。 |
| `ios-sealtalk/RCloudMessage/Sections/Contact/Person/RCDPersonDetailViewController.m`、`Sections/Debug/RCDDebugTableViewController.m`、`Sections/Login/RCDLoginViewController.m`、`Services/IM/RCDRCIMDataSource.h`、`Utils/Bugly/RCDBuglyManager.m`、`Utils/SMHelper/RCDSMSDKDelegate.h`、`Utils/SMHelper/RCDSMSDKHelper.m`、`Sections/Me/ProxySetting/RCDProxySettingControllerViewController.m`、`UserProfile/ViewModel/RCUViewModelManager.m` | 对这些页面、声明和服务中的通话、DoraemonKit、友盟、Bugly、防诈等调用添加模拟器编译条件或无操作路径。 | 这些调用点也会参与 SealTalk 编译；仅排除 AppDelegate 中的引用仍会遇到缺失头文件、符号或真机专有功能。 |

## 使用方式

在 `ios-sealtalk` 目录安装模拟器依赖：

```sh
SEALTALK_SIMULATOR=1 pod install
```

然后打开 `ios-imsdk/RCIMSDK.xcworkspace`，选择 `SealTalk` scheme 和 iOS 模拟器运行。`SEALTALK_SIMULATOR` 控制的是 **Pod 安装结果**，不是 Xcode Run 环境变量；切换回完整依赖时需要重新执行普通的 `pod install`。`Pods/` 和 `Podfile.lock` 在本仓库中被忽略，故新 worktree 需要自行安装依赖。

模拟器纯 IM 构建不应要求 `ios-sealtalk/framework/RongCallKit/` 或 `ios-sealtalk/framework/RongiFlyKit/` 已存在。若需要检查资源排除是否有效，可使用新的 DerivedData 目录构建，并检查 SealTalk.app 中没有上述三个资源。真机通话、语音输入及相关诊断组件需要另行进行完整集成和构建验证；模拟器构建通过不代表它们可用。
