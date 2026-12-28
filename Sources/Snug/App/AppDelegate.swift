// 正常启动：组装 AppController、菜单栏、各块屏上的面板、窗口与退出流程。
// 第一次打开：自动设成开机启动，弹欢迎页（讲用法、请用户允许辅助功能）。之后就不用管了。
// 用户亲手打开（双击、Dock、启动台、聚焦搜索），或者运行中再点一次：弹设置页，状态、开关、权限一眼看全。开机自启不弹。
// 刚换了版本（应用内更新后重新打开、手动替换）：弹「关于 Snug」，新版本号一眼可见
import AppKit
import SnugCore
import SnugSystem

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let controller: AppController
    private let router: WindowRouter
    private let quitFlow: QuitFlow
    private var statusBar: StatusBarController?
    private var panels: ScreenPanels?
    private var desktops: DesktopScreens?
    private var legacyObservers: [any NSObjectProtocol] = []
    private var termSource: (any DispatchSourceSignal)?
    /// 这次是开机自启（登录项拉起的），不是用户亲手打开的
    private var launchedAtLogin = false
    /// 撤屏前等面板收好最多这么久
    private static let panelTimeout: TimeInterval = 1

    init(paths: SnugPaths, preview: Bool) {
        controller = AppController(paths: paths, preview: preview)
        router = WindowRouter(controller: controller)
        quitFlow = QuitFlow(controller: controller)
        super.init()
        controller.onQuitRequested = { [weak self] in self?.quitFlow.userQuit() }
    }

    func applicationDidFinishLaunching(_ note: Notification) {
        launchedAtLogin = Self.launchedAsLoginItem
        Log.info("启动 Snug \(Updater.current?.description ?? "开发版")（\(launchedAtLogin ? "开机自启" : "手动打开")），"
            + "辅助功能权限：\(controller.state.accessibilityTrusted ? "已授权" : "未授权")")
        statusBar = StatusBarController(state: controller.state, intents: controller, navigation: router)
        let controller = controller
        panels = ScreenPanels(state: controller.state, catalog: controller.catalog) { ScreenIntents(id: $0, app: controller) }
        desktops = DesktopScreens(state: controller.state, catalog: controller.catalog) { DesktopScreenIntents(id: $0, app: controller) }
        controller.desks.clearPanels = { [weak self] in await self?.clearPanels(on: $0) }
        handleSIGTERM()
        controller.updater.onNewVersion = { [weak self] userInitiated in self?.router.showUpdate(activating: userInitiated) }
        controller.updater.onInstalled = { [weak self] in self?.quitFlow.userQuit() }
        legacyObservers = LegacyApp.observe { [weak self] running in
            self?.controller.state.legacyAppRunning = running
            if !running { self?.router.legacyAppGone() }
        }
        controller.state.legacyAppRunning = LegacyApp.isRunning
        if controller.state.legacyAppRunning {
            Log.warn("检测到旧版 UU远程伴侣 正在运行")
            router.showLegacyNotice { [weak self] in self?.startMonitoring() }
        } else {
            startMonitoring()
        }
    }

    /// 释放一块屏之前：收掉 Snug 摆在它上面的面板，等窗口服务器不再显示它们。
    /// 屏没了才收的话，系统已经把面板挪到留下的屏上（实测），有的 Mac 上就此收不掉，退出 Snug 才消失（#74）
    private func clearPanels(on id: ScreenID) async {
        let numbers = (panels?.clear(id) ?? []) + (desktops?.clear(id) ?? [])
        guard !numbers.isEmpty else { return }
        let started = ProcessInfo.processInfo.systemUptime
        let left = await WindowService.waitHidden(numbers, timeout: Self.panelTimeout)
        let took = Int((ProcessInfo.processInfo.systemUptime - started) * 1000)
        if left.isEmpty {
            Log.info("撤屏前收好了屏（\(id)）上的 \(numbers.count) 个面板（\(took)ms）")
        } else {
            Log.warn("撤屏前屏（\(id)）上的面板等了 \(took)ms 还有 \(left.count) 个没收掉，照样撤屏，可能会留在别的屏上")
        }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        quitFlow.shouldTerminate(sender)
    }

    /// 运行中再双击、点 Dock 里的 Snug：弹设置页。Snug 没有常驻窗口，不处理的话这一下看起来毫无反应
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        router.openSettings()
        return false
    }

    /// 打开 Snug 的窗口、或从系统设置点回来时，刷新开机启动的状态：设置页的「前往允许」就是让人去「登录项」走一趟再回来。
    /// 装了哪些远控也在这时重查：设置里的「提前准备虚拟屏」看它
    func applicationDidBecomeActive(_ notification: Notification) {
        controller.refreshLaunchAtLogin()
        controller.refreshRemoteInstalls()
    }

    /// 登录项拉起 App 时，打开 App 的 Apple Event 里带着 keyAELaunchedAsLogInItem。只在启动过程中读得到
    private static var launchedAsLoginItem: Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              event.eventID == AEEventID(kAEOpenApplication) else { return false }
        return event.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == OSType(keyAELaunchedAsLogInItem)
    }

    /// kill / 活动监视器「退出」发的 SIGTERM：照用户退出走一遍收尾，把窗口放回原处
    private func handleSIGTERM() {
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated {
                Log.info("收到 SIGTERM，先收尾再退出")
                self?.quitFlow.userQuit()
            }
        }
        source.resume()
        termSource = source
    }

    private func startMonitoring() {
        controller.start()
        controller.refreshLaunchAtLogin()
        controller.refreshRemoteInstalls()
        controller.updater.check(userInitiated: false, waitForNetwork: launchedAtLogin)
        let updated = controller.recordVersion()
        if !controller.state.config.welcomed {
            if !controller.state.launchAtLogin { controller.setLaunchAtLogin(true) }
            router.showFirstWelcome()
        } else if !controller.state.accessibilityTrusted {
            router.openWelcome()
        } else if updated {
            router.openAbout()
        } else if !launchedAtLogin {
            router.openSettings()
        }
    }
}
