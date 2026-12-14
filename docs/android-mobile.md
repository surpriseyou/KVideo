# Android 手机 APK

这是手机触屏版，不是既有的 Android TV APK。手机 APK 通过 Android System WebView 打开你的 KVideo 服务，保留手机布局、搜索、片库和播放器。它不捆绑 Next.js 服务，也不内置片源。现有的 TV 工程和工作流不变。

## 从 GitHub 下载

1. 打开个人 fork 的 **Actions → Android 手机 APK**，选择成功的运行。
2. 在 **Artifacts** 下载 `kvideo-android-mobile-debug-*`，解压得到 `KVideo-Android-debug.apk` 和 SHA-256 校验文件。产物保留 14 天。
3. 在 Android 8.0 或更新版本的手机上侧载。第一次启动填入你信任的 KVideo **HTTPS** 地址；顶部「服务器」可修改。必须使用对手机可达、证书受信任的部署。电脑的 `localhost` 或普通 HTTP 局域网地址不可用。
4. 当前为调试签名，不发布到 Releases 或应用商店。不同运行的临时签名可能不同；如果无法覆盖安装，卸载再装会清掉该应用的本地记录，请先备份。网页浏览器、APK 和电视端不会自动共享本地记录。

在 fork 启用 Actions 后，符合路径过滤的 `feat/mobile-first-flow` 或 `main` 推送会自动构建。手动运行按钮要求工作流已存在于 fork 的默认分支。

## Windows 一键打包

1. 首次准备：安装 JDK 17，在 Android Studio 的 SDK Manager 安装 Android SDK Platform 36 和 Build-Tools 36.0.0。SDK 默认从 `%LOCALAPPDATA%\Android\Sdk` 查找；若装在别处，请设置 `ANDROID_HOME`。
2. 双击 `android-mobile/build-apk.cmd`。脚本会生成调试 APK、校验签名，并输出到 `android-mobile/dist/KVideo-Android-debug.apk`，同目录有 `SHA256SUMS.txt`。首次下载 Gradle 和依赖需要联网。
3. 在 PowerShell 或其他自动化中可运行 `.\android-mobile\build-apk.cmd --no-pause`，结束时不等待按键；只有脚本成功结束才使用输出。

这是与 CI 相同用途的调试包，不会启动 KVideo 服务，不会改变 HTTPS 要求，也不保证能覆盖安装使用不同调试签名的 APK。

### 直接使用 Gradle（macOS/Linux）

安装相同 JDK 和 SDK，并设置 `ANDROID_HOME`：

```bash
cd android-mobile
./gradlew :app:lintDebug :app:assembleDebug
```

原始 APK 在 `android-mobile/app/build/outputs/apk/debug/app-debug.apk`。

## 真机验收

- 首次打开、保存与重新打开服务器；断网或服务出错后可重试；不接受无效证书。
- 用有授权的 HLS 样片走一遍搜索、选集、播放、全屏、横竖屏、系统返回与后台恢复。
- 重启应用后检查进度是否可续播；再单独验收真实配置源，以及可选的账号同步。
- 浏览器版 PWA 的安装和离线行为另见 [手机 Web/PWA 验收](mobile-web-qa.md)。APK 不提供离线影片下载。
