# KVideo iPhone 版

这是独立的 iPhone 工程（iOS 17+），不是 `apple-tv/`。iPhone 壳用 WKWebView 加载 KVideo 的手机网页，不包含服务器或片源。首次打开从「服务器」填地址，同一可信 Wi-Fi 下可填电脑的 `http://192.168.1.23:3000`（换成电脑自己的私有 IPv4 地址）。公网或域名用可信 HTTPS；无效证书不会放行。电脑的服务端启动见 [局域网调试](android-mobile.md#同一个-wi-fi-下调试-android-和-iphone)。

## GitHub Actions 产物

匹配 iPhone 工程或工作流文件的分支推送会触发 **iPhone 构建**。当工作流还不在默认分支时，优先用对应分支的推送触发，而不是依赖 Actions 的手动运行按钮。

- **没有签名配置**：运行地址测试并产出 `kvideo-ios-simulator-*`。其中 `KVideo-iOS-Simulator.zip` 解压得到模拟器的 `.app`，只能用于匹配架构的 iOS 模拟器，不能装到 iPhone。
- **打开 Ad Hoc 签名**：另外产出 `kvideo-ios-adhoc-ipa-*`，其中有已签名的 IPA 和 SHA-256 文件。该 IPA 只适用于描述文件登记过的设备，下载后可按 [Apple 的说明](https://developer.apple.com/documentation/xcode/distributing-apps-to-your-development-devices) 使用 Mac 安装。不会自动发布到 TestFlight、App Store 或 GitHub Releases。

## 开启真机 IPA

在 Apple Developer 后台，为你的显式 App ID 登记要测试的 iPhone，创建 Apple Distribution 证书及配套的 iOS Ad Hoc 描述文件。工作流从描述文件读取 Team ID 和 Bundle ID；使用你有权管理的 App ID。证书需导出含私钥且设有密码的 `.p12`。

在 fork 的 **Settings → Secrets and variables → Actions** 中添加：

| 类型 | 名称 | 内容 |
| --- | --- | --- |
| Secret | `IOS_CERTIFICATE_P12_BASE64` | 含私钥的签名证书 `.p12`，Base64 编码 |
| Secret | `IOS_CERTIFICATE_PASSWORD` | 导出 `.p12` 时设置的密码 |
| Secret | `IOS_PROVISIONING_PROFILE_BASE64` | iOS Ad Hoc `.mobileprovision`，Base64 编码 |
| Variable | `IOS_AD_HOC_SIGNING` | `true` |

不要把证书或密码提交到代码或发到聊天。配置后，在 Actions 对本分支最新的成功构建选择重新运行全部作业，或推送相关变更触发构建。没有变量时 IPA 作业会跳过；变量打开但缺少材料时构建会报错，不会把未签名产物标成可安装的 IPA。

## 在 Mac 上调试

用 Xcode 打开 `ios-mobile/KVideoMobile.xcodeproj`，选 `KVideoMobile` 和一个 iPhone 模拟器。要在自己的 iPhone 上通过 Xcode 调试，可在本地选择自己的 Signing Team；不要为了本地签名将证书或描述文件提交到仓库。完成真机安装后，再测服务器地址、播放、旋转和续播。
