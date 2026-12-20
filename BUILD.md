# 构建说明

iOS App 只能用 macOS 上的 Xcode 编译（Apple 的限制，Linux/Windows 无 iOS SDK）。
本工程已备好三条构建路线，任选其一：

## 路线 A：云端构建（没有 Mac 也行，推荐）

工程已包含 GitHub Actions 工作流 `.github/workflows/build-ios.yml`：

1. 在 GitHub 新建仓库，把本工程全部文件推上去（注意包含隐藏目录 `.github`）
2. 打开仓库的 **Actions** 页，`Build iOS App` 会自动在 macOS 云端构建（也可手动点 Run workflow）
3. 构建完成后，在该次运行底部 **Artifacts** 下载 `SeewoCloudClass-iOS`，内含未签名 IPA 与模拟器 .app

## 路线 B：自己的 Mac 一键构建

```bash
./build.sh
```

产物在 `build/`：模拟器 `.app` + 未签名 `SeewoCloudClass-unsigned.ipa`。
或直接用 Xcode 打开 `SeewoCloudClass.xcodeproj` 按 ⌘R。

## 路线 C：装到自己的 iPhone（需要签名）

未签名 IPA 不能直接安装。任选：

- **Xcode 直装（免费）**：Mac 上打开工程，Signing & Capabilities 选自己的 Apple ID，把 Bundle ID 改成唯一的（如 `com.你的名字.cloudclass`），连上 iPhone 点运行。免费账号签名 7 天有效。
- **重签名工具**：用 AltStore / Sideloadly 以自己的 Apple ID 给未签名 IPA 重签名后安装。
- **正式分发**：加入 Apple Developer Program（$99/年）后做签名归档，上 TestFlight / App Store。

## 常见问题

- **Bundle ID 冲突**：把工程里的 `com.example.SeewoCloudClass` 改成你自己的唯一标识。
- **真机连不上后端**：手机与电脑同一 Wi-Fi，App 服务器地址填电脑局域网 IP（如 `http://192.168.1.10:8080`），不要填 127.0.0.1。
