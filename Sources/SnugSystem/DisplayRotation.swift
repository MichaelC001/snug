// 屏幕的方向：读此刻转了多少度，以及帮手进程里真正去转（把被 macOS 转了方向的屏转回去，什么时候转见 ScreenSet.settle）。
// 读有公开接口，转没有，用系统私有的（SystemSymbol）。转成横的还是竖的，系统就只列出那个方向的模式，所以要先转再设模式（外接屏、M1 MacBook Air 的内建屏都实测过，PR #97）
import CoreGraphics
import SnugCore

public enum DisplayRotation {
    /// 转了多少度；屏不在了是 0
    static func current(_ id: DisplayID) -> Int { Int(CGDisplayRotation(id)) }

    /// 帮手进程里调用：把屏转到 degrees（0、90、180、270）。返回时还没转完。
    /// 系统把它记到此刻这组屏幕名下，同一组屏幕下次出现不会再转过去（12-28 用外接屏实测）
    public static func apply(_ degrees: Int, to id: DisplayID) -> CGError {
        guard let setRotation else { return .notImplemented }
        return setRotation(id, Int32(degrees))
    }

    private static let setRotation = SystemSymbol.find("SLSSetDisplayRotation", in: SystemSymbol.skyLight,
                                                       as: (@convention(c) (DisplayID, Int32) -> CGError).self,
                                                       orElse: "加屏、撤屏时被 macOS 转了方向的屏转不回来")
}
