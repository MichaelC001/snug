import CoreGraphics
import Foundation
import Testing
@testable import SnugCore

private let phone = ScreenID("phone"), tablet = ScreenID("tablet"), computer = ScreenID("computer")
/// 内建屏 #1、外接屏 #3；Snug 的屏 #20 起
private let frames: [DisplayID: CGRect] = [
    1: CGRect(x: 0, y: 0, width: 1512, height: 982), 3: CGRect(x: 1512, y: -200, width: 2560, height: 1440),
    20: CGRect(x: 4072, y: 0, width: 540, height: 950), 21: CGRect(x: 4612, y: 0, width: 1194, height: 834),
    22: CGRect(x: 5806, y: 0, width: 1440, height: 900),
]

/// 一种处境：默认是「全都满足」，每条测试只拨它关心的那一项
private struct Situation {
    var gestures = true
    var macGestures = true
    var trusted = true
    var remote = true
    var desks: [ScreenID: DeskState] = [:]
    var cropping: ScreenID?
    var mac: [DisplayID] = [1, 3]

    func areas(onAsk: () -> Void = {}) -> [GestureArea] {
        var config = AppConfig()
        config.gestures = gestures
        config.macGestures = macGestures
        return GestureScope.areas(config: config, trusted: trusted, remote: remote, desks: desks, cropping: cropping,
                                  macDisplays: { onAsk(); return mac }, bounds: { frames[$0]! })
    }

    var places: [GestureArea.Place] { areas().map(\.place) }
}

private func desk(_ mode: DeskState.Mode, on display: DisplayID?) -> DeskState {
    var desk = DeskState(mode: mode)
    if let display { desk.screen = .ready(display) }
    return desk
}

private let close = CloseButton(frame: CGRect(x: 4080, y: 30, width: 14, height: 14), window: 7, windowFrame: frames[20]!)

@Suite("手势翻译管哪些屏 GestureScope")
struct GestureScopeTests {
    @Test("Mac 自己的屏：两个开关都开、有权限、在远程中，四样齐了才管；一块 Snug 屏都没有也管")
    func macNeedsAll() {
        #expect(Situation().places == [.mac(1), .mac(3)])
        for bits in 0..<16 {
            let s = Situation(gestures: bits & 1 != 0, macGestures: bits & 2 != 0, trusted: bits & 4 != 0, remote: bits & 8 != 0)
            #expect(s.places == (bits == 15 ? [.mac(1), .mac(3)] : []), "\(s)")
        }
    }

    @Test("进场、退场走一遍：连上就管，远程中关开关、收回权限当场不管，再打开接着管，远程结束不管")
    func enterAndLeave() {
        var s = Situation(remote: false)
        var seen: [Bool] = []
        let step = { (change: (inout Situation) -> Void) in
            change(&s)
            seen.append(!s.places.isEmpty)
        }
        step { _ in }
        step { $0.remote = true }
        step { $0.macGestures = false }
        step { $0.macGestures = true }
        step { $0.gestures = false }
        step { $0.gestures = true }
        step { $0.trusted = false }
        step { $0.trusted = true }
        step { $0.remote = false }
        #expect(seen == [false, true, false, true, false, true, false, true, false])
    }

    @Test("用不上时不去问系统有哪些屏")
    func asksOnlyWhenNeeded() {
        var asked = 0
        _ = Situation(macGestures: false).areas { asked += 1 }
        _ = Situation(remote: false).areas { asked += 1 }
        #expect(asked == 0)
        _ = Situation().areas { asked += 1 }
        #expect(asked == 1)
    }

    @Test("远程中插拔、换分辨率：按此刻的屏重算")
    func followsDisplays() {
        #expect(Situation(mac: [1]).places == [.mac(1)])
        #expect(Situation(mac: []).places.isEmpty)
        #expect(Situation().areas().map(\.region.frame) == [frames[1]!, frames[3]!])
    }

    @Test("Snug 的屏照旧看各自的模式：触摸的管，桌面的不管，没建好、正在裁剪截图的不管；和 Mac 屏的开关、在不在远程无关")
    func snugScreens() {
        var s = Situation(macGestures: false, remote: false)
        s.desks = [phone: desk(.touch(.init()), on: 20), tablet: desk(.touch(.init()), on: nil), computer: desk(.desktop(.init()), on: 22)]
        #expect(s.places == [.snug(phone)])
        s.desks[tablet] = desk(.touch(.init()), on: 21)
        #expect(s.places == [.snug(phone), .snug(tablet)])
        s.cropping = phone
        #expect(s.places == [.snug(tablet)])
        s.gestures = false
        #expect(s.places.isEmpty)
    }

    @Test("两边都有时 Snug 的屏排在前面：镜像时位置重叠，按它的来")
    func snugFirst() {
        var s = Situation()
        s.desks = [phone: desk(.touch(.init()), on: 20)]
        #expect(s.places == [.snug(phone), .mac(1), .mac(3)])
    }

    @Test("关闭按钮只在 Snug 屏露着窗口时拦；Mac 屏上的窗口照常点，不拦")
    func closeButton() {
        var s = Situation(mac: [1])
        s.desks = [phone: desk(.touch(.init(listVisible: false, closeButton: close)), on: 20)]
        #expect(s.areas().map(\.region.closeButton) == [close, nil])
        s.desks = [phone: desk(.touch(.init(listVisible: true, closeButton: close)), on: 20)]
        #expect(s.areas().allSatisfy { $0.region.closeButton == nil })
    }

    @Test("Mac 屏的手感：铺满控制端时，起滑距离折回手指上和 Snug 屏差不多（平板 9–16 点、手机横拿 7–9 点）",
          arguments: [CGSize(width: 1512, height: 982), CGSize(width: 2560, height: 1440), CGSize(width: 3440, height: 1440), CGSize(width: 3840, height: 2160)])
    func feel(mac: CGSize) {
        let slop = TouchTranslator.slop * TouchRegion(screen: CGRect(origin: .zero, size: mac)).scale
        let onFinger = { (held: CGSize) in slop * min(held.width / mac.width, held.height / mac.height) }
        #expect((9.0...16).contains(onFinger(CGSize(width: 1194, height: 834))))
        #expect((7.0...9).contains(onFinger(CGSize(width: 956, height: 440))))
    }
}
