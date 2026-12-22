---
name: project-uu-vip
description: UU远程 12-01 起多屏、虚拟屏纳入 VIP：README 上的对外立场、免费版不实测；接不接别家远控逐家由主人定（已接 CrossDesk，向日葵官方自做适配，11-30 定接连连控）
metadata:
  node_type: memory
  type: project
  originSessionId: f97709de-705a-489b-bb7a-7353b1fba51c
  modified: 2026-11-30T12:00:00.000Z
---

- **事实**（11-19 官方权益页）：免费版 1080p 30 帧；VIP（238 元/年）含多屏、无线副屏、虚拟屏、超级屏，2026-12-01 起生效
- **对外立场**（主人定，现行措辞以 README 公告栏下面的「立场」为准）：独立社区项目、与 UU远程 无商业关联；UU 已把多屏、虚拟屏纳入 VIP，是否开通依自身需求决定，不必为 Snug 专门开通（12-13 由「致 VIP 用户」「立场」两条公告合成一条，原文在 `docs/guide/announcements.md`）。欢迎提 PR 接入其他远控写在「开发」一节；致谢里有「支持商业化」一条
- **免费版行为不实测**（11-18 主人定）：不做免费账号实测，也不再提醒；对外不写，也不包装成绕开 VIP 的办法
- **别家远控逐家由主人定**：11-23 起接了 CrossDesk（2.8.0，见 [[project-crossdesk]]），向日葵官方自己做了适配版（[[project-sunlogin-port]]）。11-30 定接连连控，当天做完、随 2.11.0 发布（[[project-asklink]]）。**RustDesk 12-03 随 2.14.0 发布**（合并 PR #80，致谢写「wenghaoping（#80，RustDesk 初版适配）」）：口径只到自建 ID / 中继服务器，官方公共服务器在海外、国内难连，不在范围，对外别把范围说大（主人定）；实测记录在 `docs/remotes/rustdesk/self-hosted.md`。TangSY 独立做的 rustdesk-snug 只在 README 社区移植的个人移植表里；**ToDesk 12-09 主人定接入、随 2.16.0 发布**（官方已对接，[[project-todesk]]）；向日葵的虚拟屏只在付费档；RealVNC 不接（#55，12-05 以「不计划」关闭）

**Why:** UU 收费改变了 Snug 的用户前提，措辞稍有偏差就像替 UU 推广。
**How to apply:** 提到 UU 收费照 README 现行立场写；新远控来找时把事实摆给主人，接不接由他定。
