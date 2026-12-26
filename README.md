# SDKShift Preview

**这是独立的离线预览版，仅操作五个虚构的示例应用。** 它不能扫描或修改 iPhone 上已安装的 App。选择的默认版本保存在本机，示例数据在重启预览版后恢复原状。

基于 [SDKShift for Duo](https://github.com/beinglida/SDKShift-for-Duo) 的界面、图标和翻译，以及 [Angelcatcat 的版本选择器](https://github.com/Angelcatcat/SDKShift-for-Duo/commit/e8090d9)。本分支只包含预览版工程、测试和构建配置。

## 体验版本选择

1. 打开「默认 SDK」，选择「跟随系统」、`27.0.0` 或 `27.2.0`。
2. 点一个示例应用，选择版本或手动输入，点「加入变更」。也可以点「批量设置 SDK」。
3. 打开「待处理」，核对前后版本，点「模拟应用变更」。点「重置示例应用」可恢复初始数据。

## 在 Mac 上构建预览版

本项目面向 iOS 17 及以上版本，使用 Xcode 26.6。终端中运行

```sh
git clone --single-branch --branch preview https://github.com/Angelcatcat/SDKShift-for-Duo.git SDKShift-Preview
cd SDKShift-Preview
bash build-preview.sh
```

生成的未签名包和 SHA-256 校验文件位于 `dist/`。若要用自己的开发签名在 iPhone 上运行，请打开 `SDKShiftPreview.xcodeproj`，在 SDKShiftPreview 的 Signing & Capabilities 选择你的 Team 和可用的 Bundle Identifier，然后选择设备运行。

## Scope

This standalone preview simulates version changes on fictional sample apps in memory. It has no device app inventory, system modification code, or special entitlements. The unsigned IPA requires signing before installation.
