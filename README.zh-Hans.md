# Compositor 简体中文汉化版（非官方 Fork）

> [!NOTE]
> 本仓库是基于 [robbietilton/compositor](https://github.com/robbietilton/compositor) 维护的**非官方简体中文（`zh-Hans`）本地化分支**。
>
> - 原项目采用 **MIT License**（`Copyright (c) 2026 Wonder Assembly LLC`），本 Fork 完整保留原版权与许可声明（见 [LICENSE](LICENSE)）。
> - 原项目作者已说明目前暂不接受翻译 PR，因此本汉化以独立分支方式长期跟进维护。**如遇到汉化措辞或本分支构建相关问题，请在本仓库提交 Issue，勿打扰上游作者。**

---

## 汉化特性

- **标准 Apple String Catalog 双语架构**：保留默认英文（`en`），新增完整简体中文（`zh-Hans`）词库（[Localizable.xcstrings](Compositor/Localizable.xcstrings) 与 [InfoPlist.xcstrings](Compositor/InfoPlist.xcstrings)，1,556 条全覆盖）。
- **Adobe Photoshop 中文专业术语规范**：完整覆盖菜单栏、工具栏与状态栏提示、图层面板与右键菜单、24 种混合模式、全套滤镜与调整图层、Camera Raw 滤镜全套面板、导出/画布/图像大小/裁切/网格设置、命令面板（`⌘F`）、快捷键设置（支持中英文混合搜索）、PSD 转换说明及弹窗提示。
- **零格式破坏**：所有 `.comp` 项目序列化键值、PSD 读写、快捷键存储 ID 及 MCP 协议均与原版保持完全兼容。
- **默认关闭官方自动更新**：防止 Sparkle 自动更新覆盖为英文原版。

---

## 安装与使用

### 系统要求
- macOS 26.0 或更高版本（Apple Silicon Mac）

### 方式一：下载 GitHub Releases 预编译包
1. 从本仓库 [Releases](../../releases) 下载最新的 `Compositor-*-zh-Hans-arm64.zip` 并解压。
2. 将 `Compositor.app` 拖入 `/Applications`（应用程序）文件夹。
3. 由于使用本地 ad-hoc 签名（未经 Apple Developer ID 公证），首次打开若提示「已损坏」或「无法验证开发者」，请在终端运行：
   ```sh
   xattr -cr /Applications/Compositor.app
   ```

### 方式二：本机一键编译并安装（需要 Xcode 26+）
```sh
# 仅编译输出到 dist/Compositor.app（自动剥离调试符号并重签，约 15 MB）
scripts/zh-hans/build-zh.sh

# 编译并直接安装到 /Applications/Compositor.app（会自动备份官方原版）
scripts/zh-hans/build-zh.sh --install

# 编译、安装并同步生成可分发的 zip 安装包与 SHA256
scripts/zh-hans/build-zh.sh --install --zip
```

---

## 跟进官方新版（维护指南）

本仓库采用**双分支策略**：
- `main`：与上游 `robbietilton/compositor` 保持 100% 一致，不做任何修改。
- `zh-Hans`：仅包含干净的汉化提交与构建工具。

当上游发布新版本（例如 `v1.9.4`）时：

```sh
# 1. 拉取上游更新到 main
git fetch upstream
git checkout main
git merge --ff-only upstream/main

# 2. 将 zh-Hans 变基到新版 main（或指定 tag）
git checkout zh-Hans
git rebase main

# 3. 校验词库并检查新版新增词条
python3 scripts/zh-hans/check-l10n.py

# 4. 本机编译验证（同时校验所有编译器提取的 SwiftUI 词条）
scripts/zh-hans/build-zh.sh --install --zip

# 5. 推送分支并打标签触发 GitHub Actions 自动发布 Release
git push --force-with-lease origin zh-Hans
git tag v1.9.4-zh.1
git push origin v1.9.4-zh.1
```

---

## 致谢与协议

- 上游原项目：[robbietilton/compositor](https://github.com/robbietilton/compositor)（MIT License）
- 第三方组件许可：[libwebp](Compositor/ThirdParty/libwebp/libwebp-COPYING.txt)（BSD-3-Clause）、Sparkle（MIT License）
