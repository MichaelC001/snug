// 手势翻译此刻管哪些屏。纯函数，进场、退场的规则只写在这里；谁来调、什么时候调见 AppController.syncGestures。
// - Snug 的屏：总开关开着，触摸模式的每块一份；桌面模式的、没建好的、正在裁剪截图的（拖动是在画选区）不管
// - Mac 自己的屏（所有不是 Snug 建的，issue #96）：总开关、「在 Mac 屏幕上启用手势」都开着，有辅助功能权限，在远程中
//   （含断开后等重连的那段），四样齐了才管，缺一样当场退出。屏只在这时才去问系统；插拔、换分辨率时按此刻的屏重算
// 只管按下那一刻落在哪：退出时手指还按着的，一块屏都不管了由手势层收场（TouchPipeline.reset），还有别的屏在管就把这一下做完
import CoreGraphics
import Foundation

/// 手势翻译管的一块屏
public struct GestureArea: Equatable, Sendable {
    public enum Place: Hashable, Sendable {
        case snug(ScreenID)
        case mac(DisplayID)
    }

    public let place: Place
    public let region: TouchRegion
}

public enum GestureScope {
    /// remote：在不在远程（含断开后等重连的那段，正在退出 Snug 时算不在）；macDisplays：此刻在线、不是 Snug 建的屏；bounds：屏的位置（CGEvent 坐标）。
    /// Snug 的屏排在前面：镜像时和 Mac 的屏位置重叠，按 Snug 屏的来
    public static func areas(config: AppConfig, trusted: Bool, remote: Bool, desks: [ScreenID: DeskState], cropping: ScreenID?,
                             macDisplays: () -> [DisplayID], bounds: (DisplayID) -> CGRect) -> [GestureArea] {
        guard config.gestures, trusted else { return [] }
        let snug = desks.sorted { $0.key.rawValue < $1.key.rawValue }.compactMap { id, desk -> GestureArea? in
            guard id != cropping, let touch = desk.touch, let display = desk.display else { return nil }
            // 窗口露着时才拦它的关闭按钮：列表盖着时那个位置是列表
            return GestureArea(place: .snug(id), region: TouchRegion(screen: bounds(display), closeButton: touch.listVisible ? nil : touch.closeButton))
        }
        guard config.macGestures, remote else { return snug }
        return snug + macDisplays().map { GestureArea(place: .mac($0), region: TouchRegion(screen: bounds($0))) }
    }
}
