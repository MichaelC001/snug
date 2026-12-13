# 公告

**简体中文** · [English](announcements.en.md) · [日本語](announcements.ja.md)

Snug 的全部公告，最新在上。各条内容以发布当日为准，当前用法参见 [README](../../README.md)。

| 日期 | 公告 |
| :--- | :--- |
| **2026‑12‑13** | 🍺 **收录于 Homebrew**：Snug 已正式收录于 macOS 常用的软件包管理器 [Homebrew](https://formulae.brew.sh/cask/snug)，终端执行 `brew install --cask snug` 即可安装，参见[下载](../../README.md#download)。谨此感谢各位用户与贡献者的支持。 |
| **2026‑12‑09** | 🆕 **新增 ToDesk**：国内常用的远控 [ToDesk](https://www.todesk.com) 现已支持，经 iPhone 真机与安卓模拟器全流程实测。屏幕随连接自动建立，屏幕与 App 资源库同 UU远程，屏幕详情中「适配远控」选 ToDesk；手机端单指滑用于平移画面，滚动改为按住约半秒再拖，参见[原生手势](../../README.md#原生手势)；首次使用参见[快速上手](../../README.md#quick-start)。 |
| **2026‑12‑05** | ✨ **适配远控 · CrossDesk 1.7.8**：手机、平板屏可选「适配远控」，比例按所选远控的画面区域计算，用 CrossDesk、连连控、RustDesk 时竖屏不再上下留大片黑边，参见[添加屏幕](../../README.md#添加屏幕)；同时适配 CrossDesk 1.7.8，没人连着时新建的屏幕自动登记、无需重启 CrossDesk，安卓端支持原生手势。CrossDesk 须 1.7.8 及以上。 |
| **2026‑12‑03** | 🆕 **新增 RustDesk**：社区期待已久的开源远控 [RustDesk](https://github.com/rustdesk/rustdesk) 现已支持，**须使用自建 ID / 中继服务器**。此前未计划接入，因官方公共服务器位于海外，国内连接困难、延迟较高；此次社区提交了适配 PR，我们亦自建服务器，完成直连、中转与 4G 真机的全流程实测，体验流畅，遂正式接入。屏幕与 App 资源库同 UU远程；手机端须选「触屏模式」，拖选文字不可用，参见[原生手势](../../README.md#原生手势)；搭建与实测参见[自建服务器](../remotes/rustdesk/self-hosted.md)，首次使用参见[快速上手](../../README.md#quick-start)。谨此感谢 wenghaoping 的初版适配（#80）。 |
| **2026‑12‑02** | ✨ **触摸 · 桌面两种模式**：每块屏幕可选触摸或桌面模式，与设备无关；iPad 接妙控键盘、手机接键盘鼠标时选用桌面模式，画面铺满无黑边，多窗口自由排布；参见[两种模式](../../README.md#modes)。 |
| **2026‑11‑30** | 🆕 **新增连连控**：已支持 [连连控](https://www.asklink.com)，屏幕与 App 资源库同 UU远程；连连控的单指滑用于平移画面，滚动改为按住再拖，参见[原生手势](../../README.md#原生手势)；首次使用参见[快速上手](../../README.md#quick-start)。 |
| **2026‑11‑26** | 🆕 **新增向日葵**：向日葵官方适配的 [Snug · 向日葵版](https://github.com/skyvense/snug-sunlogin) 已发布，支持 macOS 与 Windows 被控端；由向日葵官方独立开发与维护，下载与反馈请至该仓库，参见[社区移植](../../README.md#ports)。谨此感谢向日葵官方的适配。 |
| **2026‑11‑23** | 🆕 **新增 CrossDesk**：已支持免费、开源的远控软件 [CrossDesk](https://github.com/kunkundi/crossdesk)，屏幕、原生手势与 App 资源库同 UU远程；首次使用参见[快速上手](../../README.md#quick-start)。 |
| **2026‑11‑18** | 💎 **致 UU远程 VIP 用户**：UU远程 自 2026 年 12 月 1 日起将多屏、虚拟屏等功能纳入 VIP。Snug 基于虚拟屏架构，若你恰为 UU远程 VIP 用户，欢迎一试。 |
| **2026‑11‑18** | 🤝 **立场**：Snug 为独立社区项目，与 UU远程 无商业关联。是否开通 VIP，请依自身对 UU远程 的需求决定，不必为 Snug 专门开通。对接部分为可替换的适配层，欢迎提 PR 接入其他远控或 fork 自行适配，详见[开发](../../README.md#development)。 |
