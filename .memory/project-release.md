---
name: project-release
description: 发版：只走 snug release；个人 Developer ID（29898YBGWD）公证；gh 绑定 zephyr4123 且写明 -R；版本号与更新日志口径；分块的应用内更新；发版后从访达重开旧版、不替主人装；测试版从 .snug/build 跑着会在发版后报「签名不符」
metadata:
  node_type: memory
  type: project
  originSessionId: f97709de-705a-489b-bb7a-7353b1fba51c
  modified: 2026-12-02T13:23:05.871Z
---

- **流程**：改 VERSION 提交 → 打带说明的同名标签推上去 → `snug release ship`；断了重跑只补没做完的那一步。2.16.5、2.17.0、2.17.1 连续三次断在国内源核对下载（curl 92，HTTP/2 INTERNAL_ERROR），几分钟后重跑即补完；2.17.2 一次走完，没有中断。12-27 趁故障对照过：经代理、由代理出口选边缘节点时，刚传上的文件头几次请求约 6 秒断开，HTTP/1.1 也一样，之后正常；旧文件正常；绕开代理直连、或经代理但指定边缘节点都正常。推断是代理出口附近的边缘节点首次回源失败，未确认；若成立，境外用户首次下载也可能碰到。没走完时国内源的最新版仍是旧的，用户不受影响，回复 issue 要等它。命令行的约定见 [[project-cli]]
- **Homebrew（12-13 收录）**：Homebrew/homebrew-cask#310683 已合并，`brew install --cask snug`；配方在官方仓库的 `Casks/s/snug.rb`，不建自己的 tap。新版本由 BrewTestBot 自动跟进（约每 3 小时查一次标签），发版不用多做一步；安装包文件名、Bundle ID、最低系统版本、设置或日志的位置一变，要去那边提 PR 改配方。改配方时维护者的提问由主人本人回复。每个标签都要有对应的 Release、不发预发布版，默认的版本检测靠这个
- **签名公证**：个人 Developer ID Application（Team ID 29898YBGWD）。notarytool 档案名在 `.snug/machine.env`，档案在数据保护钥匙串里，`security find-generic-password` 搜不到，别据此说没有。苹果回 403「A required agreement is missing」是开发者协议待签，要主人去 developer.apple.com 签
- **GitHub 账号**：`GH_CONFIG_DIR=~/.config/gh-zephyr4123`，推送和 gh 命令前 `gh api user --jq .login` 必须是 zephyr4123；gh 命令一律写 `-R zephyr4123/snug`（不写会挑 upstream，2.0.0 差点发到原作者仓库）。main 有分支保护（见 [[project-cli]]），管理员推送可以绕过，推送时提示「Bypassed rule violations」属正常
- **版本号**：x.y.0 发主打功能，x.y.z 修 issue 报的问题（带一个小入口也算）
- **更新日志**（标签说明，分 修复 / 改进 / 致谢 / 安装）：讲用户得到什么，不点名具体 App、不讲实现。主人通常只审更新日志，其余放手
- **主人的发版习惯**：合并、推送、发版前照红线先问；合并前删掉过程文档、结论并进记忆（过时的文档、记忆一律清掉，见 [[feedback-memory-hygiene]]）；「小补丁」不用自己手测，发版后请报告人测；**不替主人装**：从访达重开「应用程序」里的旧版（见 [[project-phone-screen]]），让它弹「软件更新」，顺带弹出的设置窗口关掉，主人自己点更新。退出主人正在跑的 Snug 要他当次点头（11-24 发 2.9.0 时自动模式拦下了），没点头就告诉他自己重开
- **测试版别从 `.snug/build/` 一直跑着**（12-02 吓了主人一跳）：`snug release` 原地重打 `.snug/build/Snug.app`，从那里跑着的旧进程在磁盘上被换掉，系统认不出它自己的签名（-67049「对象文件格式无法识别」），点更新就报「新版本签名不符」，不是被篡改。核对：哪个进程在跑看 `ps` 的路径，线上包与 `.snug/dist/` 比 sha256、DMG 过 `spctl -a -vv -t exec`。发版前先退掉测试版（要主人点头）
- **发版后清理**：`.snug/dist/` 只留刚发的版本（ship 中断重跑用），更早的、`.snug/build/`、`.playwright-mcp/` 可删；`.snug/` 里其余的（machine.env、venv、lab、android-sdk）、`footage/`、`.build/`、`design/prototype/assets/` 留着
- **应用内更新**（2.1.0 起）：按内容分块（`Snug-<版本>.pack` + `update.json`），GitHub 和国内源都传。不做差分是主人拍板的（要按版本配对、「产生一堆中间产物」），别再提。`firstUpdatable` = 2.1.0
- **本机实测更新**：别往 COS 传测试文件。临时把 `UpdateSource.tencentBase` 改成 `http://127.0.0.1:8765/snug`、VERSION 设成旧版本 install；另打新版本号的 App，用临时本地标签跑 `snug-release pack/feed` 摆成国内源目录，起支持 Range 的本地服务器。测完 `git checkout` 还原、删临时标签、重装。「立即更新」用 osascript 点 `last button of group 1 of window "软件更新"`

- **系统函数的版本坑**（11-24，#59 → 2.8.1）：打包用的 Xcode macOS 27.2 开发包把 `Date` 的 `<=`、`>=` 标成「27.2 起改调系统实现、更早用 App 自带的」，只看版本号；27.2 测试版版本号到了、系统里还没有这两个函数，一调用就崩。比较日期一律用 `timeIntervalSince`，不写 `<=`、`>=`。核对：`nm -m -arch arm64 .snug/build/Snug.app/Contents/MacOS/Snug | grep 'weak external' | grep 'from Foundation'` 只应剩 `__swift_FORCE_LOAD_$_swiftFoundation`（SwiftUI 那十几个是老版本可用的，不同类）

国内源见 [[project-domestic-mirror]]
