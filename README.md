# sijia_page_router

在 Flutter 与原生页面之间管理路由、页面栈和结果回调。支持 Android、iOS、macOS 和 HarmonyOS。

Dart 包版本是 `1.0.0`。`pubspec.yaml` 里设置了 `publish_to: none`，目前从 Git 使用这个仓库，不发布到 pub.dev。

## 依赖

插件依赖 [sijia_base_kit](https://github.com/liusijia0525/sijia_base_kit)。示例还会依赖 [sijia_invoke](https://github.com/liusijia0525/sijia_invoke)。两个依赖均固定到 Git 标签 `1.0.0`。

环境要求：Flutter `>=3.35.7`，Dart `>=3.9.2 <4.0.0`。

## 使用

```yaml
dependencies:
  sijia_page_router:
    git:
      url: https://github.com/liusijia0525/sijia_page_router.git
      ref: 1.0.0
```

启动时调用 `SJPageRouter.initialize`，传入 Flutter 页面的打开和关闭回调。之后用 `SJPageRouter.open` 打开 `SJPageRouteRequest`。

macOS 以窗口为页面单位，说明见 [READ_MACOS_WINDOWS.md](READ_MACOS_WINDOWS.md)。

## 示例

```sh
cd example
flutter pub get
flutter run
```

HarmonyOS 的调试签名由 DevEco Studio 保存在本机。不要提交 `signingConfigs`、证书、描述文件或密钥口令。`*.har` 由 Flutter HarmonyOS 工具在本地生成，不包含在这个仓库里。

## 许可证

本项目采用 [MIT + NO CLAUDE（MITNC-1.0）](LICENSE)。

HarmonyOS 工程中来自 Hunan OpenValley Digital Industry Development Co., Ltd. 的模板文件仍适用 [Apache-2.0](third_party_licenses/Apache-2.0.txt)。详见 [NOTICE](NOTICE)。
