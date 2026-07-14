# 校讯接力

校讯接力是一款 iOS 14+ 原生 SwiftUI 应用，把家长主动导入的学校通知转换为可核验、可修订、确认后才写入系统的家庭行动卡。

核心边界：

- 图片先通过 Apple Vision 在本地识别，原图不上传。
- 只有用户逐次同意后，才向 Kimi 发送所选的最小化识别文本。
- AI 提议必须可编辑且经人工确认；未确认内容不能写入日历或提醒事项。
- Kimi 未配置、网络失败或用户拒绝云处理时，粘贴文字与手动建卡仍完整可用。

## Build

```sh
xcodebuild -project SchoolRelay.xcodeproj -scheme SchoolRelay -configuration Debug -sdk iphoneos CODE_SIGNING_ALLOWED=NO build
swift test
```

The package core intentionally uses Swift 5 language mode and has host-runnable tests. The iOS deployment target is 14.0.
