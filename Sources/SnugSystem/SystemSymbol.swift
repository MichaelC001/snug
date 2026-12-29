// 系统没有公开的接口：按名字现找，系统更新后找不到就记一条错误、返回 nil，用的地方照没有这个本事处理
import Darwin
import SnugCore

enum SystemSymbol {
    static let skyLight = "/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight"
    static let coreDisplay = "/System/Library/Frameworks/CoreDisplay.framework/CoreDisplay"

    /// consequence：找不到时会怎样，写进日志
    static func find<F>(_ name: String, in library: String, as type: F.Type, orElse consequence: String) -> F? {
        guard let handle = dlopen(library, RTLD_NOW), let address = dlsym(handle, name) else {
            Log.error("系统里找不到 \(name)（\(library)）：\(consequence)")
            return nil
        }
        return unsafeBitCast(address, to: type)
    }
}
