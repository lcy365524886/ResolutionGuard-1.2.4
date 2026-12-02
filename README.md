# ResolutionGuard 1.2.4（旧版 · 事件驱动守护）

面向 **iPhone 14 Pro / A16 / iOS 16.2 / RootHide 越狱** 的分辨率守护 tweak。
面板仅提供两个选项：**本机原生分辨率**、**iPhone 14 Pro Max 2796×1290**。

> 这是 **1.2.4 旧版**（A 版：事件驱动 + plist 文件判定 + 冷却闸门）。
> 新版 1.3.0 改为 hook 取值链路常驻守护，见独立仓库；本仓库仅作历史归档保留。

## 行为

- 选择 **iPhone 14 Pro Max**：立即写入并生效；此后在重启用户空间、注销、刷新桌面等事件后自动检测，若被还原为原生且所选仍是 14 Pro Max，会再次重设。
- 选择 **本机原生分辨率**：删除自定义配置、恢复原生，不再守护。
- 不做后台轮询、不设定时器；已是目标值时不重复写、不重启显示栈。

## 目录结构

```
ResolutionGuard-CI/
├── main.m                          # constructor：仅注入 SpringBoard，启动守护
├── Makefile                        # 主 tweak；SUBPROJECTS=Preferences；roothide scheme；arm64/arm64e fat
├── control                         # 依赖 firmware>=15.0、ellekit|mobilesubstrate、preferenceloader
├── Tweak/
│   ├── ResolutionGuard.plist       # Filter: com.apple.springboard
│   ├── resolutionguard.entitlements # 仅 platform-application
│   └── ResolutionGuard/
│       ├── RGPreferences.h/.m      # 偏好持久化（selection 选择项）
│       ├── RGResolution.h/.m      # graphics plist 读写、校验、apply/restore、重载显示栈
│       ├── RGProvider.h/.m         # 事件驱动守护自愈内核
│       └── RGLogger.h/.m           # NSLog + 文件双写
├── Preferences/                     # 设置面板子项目（PreferenceBundle）
│   ├── RGRootListController.h/.m
│   ├── Root.plist
│   └── Info.plist
└── layout/Library/PreferenceLoader/Preferences/ResolutionGuard.plist
```

## 守护机制（无后台轮询）

1. **启动自检一次**：覆盖注销（Respring）、重启用户空间、SpringBoard / 显示栈重启后 dylib 重新注入的场景。
2. **解锁成功后检测一次**：监听 Darwin 通知 `com.apple.springboard.deviceDidUnlock`。
3. **漂移判定**：读取
   `/private/var/mobile/Library/Preferences/com.apple.iokit.IOMobileGraphicsFamily.plist`
   的 `canvas_height` / `canvas_width`；文件缺失或与 14 Pro Max 值不一致即判为漂移。
4. **自愈**：静写回目标值，等待系统下次自然重建显示栈生效；已是目标值不重复写。
5. **立即生效**：选择 14 Pro Max 时写入 plist → 清 cfprefsd 缓存 → 重启 backboardd 带动 SpringBoard 重载。

## 偏好键（bundle `com.lcy.resolutionguard`）

| 键 | 含义 | 默认 |
| --- | --- | --- |
| `selection` | `original`（原生，不守护）/ `iphone14promax`（2796×1290，守护） | iphone14promax |

## 编译（GitHub Actions macOS runner + roothide 版 Theos）

> arm64e 新 ABI 切片只能在 macOS + Xcode 的 ld64 上编译；Linux 交叉编译已验证不可行。

```bash
make clean
make package FINAL=1 THEOS_PACKAGE_SCHEME=roothide
```

关键编译配置：

- `ARCHS = arm64 arm64e`，`TARGET = iphone:clang:latest:15.0`
- `THEOS_PACKAGE_SCHEME=roothide`
- entitlements 仅 `platform-application`

## 安装 / 回滚

- 安装：包管理器安装 deb，或 `dpkg -i` 后 respring；「设置」内出现「分辨率守护」入口。
- 还原原生：面板选择「本机原生分辨率」；也可手动删除
  `/private/var/mobile/Library/Preferences/com.apple.iokit.IOMobileGraphicsFamily.plist` 后 respring。
- 卸载：包管理器卸载即可；若残留 plist，按上一条手动删除。

## 风险与注意

- 改分辨率属于修改显示栈配置；立即生效会短暂重载 backboardd/SpringBoard（屏幕闪一下），已是目标值不会触发。
- 本插件不读取其他 App 容器，entitlements 仅授予 platform-application。

## 许可证

[GNU General Public License v3.0](LICENSE) · Copyright (c) 2026 lcy

## 免责声明

本项目仅供学习与研究交流使用。修改显示栈与分辨率存在风险，一切操作及后果由使用者自行承担；作者不对任何设备损坏、数据损失或由此引发的其他后果负责。
