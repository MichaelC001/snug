import CoreGraphics
import Foundation
import Testing
@testable import SnugCore

// 加屏、撤屏不动别的屏的方向（起因是 PR #97：加手机屏后内建屏成了竖的）。macOS 给每组屏幕各记一份方向，屏幕组合一变就套用。
// 转着的时候系统只列出竖的模式，原来的横屏模式设不回去，要先转回来

private let landscape = ScreenMode(ioModeID: 8, width: 1440, height: 900, pixelWidth: 2880, pixelHeight: 1800, refreshRate: 60)
private let portrait = ScreenMode(ioModeID: 8, width: 900, height: 1440, pixelWidth: 1800, pixelHeight: 2880, refreshRate: 60)
private let external = ScreenMode(ioModeID: 5, width: 1920, height: 1080, pixelWidth: 1920, pixelHeight: 1080, refreshRate: 60)
private let home = CGRect(x: 0, y: 0, width: 1440, height: 900)

@Suite("加屏、撤屏不动别的屏的方向 ScreenSet")
@MainActor
struct ScreenSetRotationTests {
    /// 一块横着的内建屏
    private func builtinRig() throws -> Rig {
        let rig = try Rig()
        rig.displays.others = [1: landscape]
        rig.displays.otherBounds = [1: home]
        rig.displays.builtin = (1, landscape)
        return rig
    }

    /// 一块横着的内建屏；加屏时 macOS 把它转 90 度
    private func turnedRig() throws -> Rig {
        let rig = try builtinRig()
        rig.displays.onCreate = { [unowned displays = rig.displays] in displays.turn(1, to: 90) }
        return rig
    }

    @Test("加屏时内建屏被转成竖的：先转回来，模式随之复原、不用再设，窗口放回横屏时的位置")
    func createKeepsRotation() async throws {
        let rig = try turnedRig()
        let full = CGRect(x: 0, y: 31, width: 1440, height: 869)
        rig.windows.setFrame(ghostty.key, full)
        rig.displays.onCreate = { [unowned displays = rig.displays, unowned windows = rig.windows] in
            displays.turn(1, to: 90)
            windows.setFrame(ghostty.key, CGRect(x: 0, y: 31, width: 900, height: 869))   // 系统把它压窄了
        }
        rig.desk.setWanted(true)
        await rig.desk.idle()
        #expect(rig.journal.all == ["snapshot", "create", "rotate 1 0", "restore"])
        #expect(rig.displays.others == [1: landscape])
        #expect(rig.windows.window(ghostty.key)?.frame == full)

        // 撤屏时没被转，什么都不做
        rig.journal.clear()
        rig.desk.setWanted(false)
        await rig.desk.idle()
        #expect(rig.journal.all == ["snapshot", "retire 101", "restore"])
    }

    @Test("右边接着外接屏：内建屏转回来，外接屏摆回原处，两块屏上的窗口都回原位")
    func createWithExternalDisplay() async throws {
        let rig = try builtinRig()
        let right = CGRect(x: 1440, y: 0, width: 1920, height: 1080)
        let onBuiltin = CGRect(x: 900, y: 100, width: 500, height: 600)
        let onExternal = CGRect(x: 1600, y: 200, width: 800, height: 500)
        rig.displays.others[5] = external
        rig.displays.otherBounds[5] = right
        rig.windows.setFrame(ghostty.key, onBuiltin)
        rig.windows.setFrame(finder.key, onExternal)
        rig.displays.onCreate = { [unowned displays = rig.displays, unowned windows = rig.windows] in
            displays.turn(1, to: 90)
            displays.otherBounds[5] = right.offsetBy(dx: 0, dy: -300)
            windows.setFrame(ghostty.key, CGRect(x: 400, y: 100, width: 500, height: 600))
            windows.setFrame(finder.key, onExternal.offsetBy(dx: 0, dy: -300))
        }
        rig.desk.setWanted(true)
        await rig.desk.idle()
        #expect(rig.displays.otherBounds == [1: home, 5: right])
        #expect(rig.windows.window(ghostty.key)?.frame == onBuiltin)
        #expect(rig.windows.window(finder.key)?.frame == onExternal)
    }

    @Test("撤屏时被转了也转回来；转回来后模式还不对（刷新率也被拨了）再设模式")
    func retireKeepsRotation() async throws {
        let rig = try Rig()
        rig.displays.others = [1: landscape]
        rig.displays.otherBounds = [1: home]
        await rig.ready()
        var slow = landscape
        slow.refreshRate = 30
        rig.displays.onRetire = { [unowned displays = rig.displays] in
            displays.others[1] = slow
            displays.turn(1, to: 270)
        }
        rig.desk.setWanted(false)
        await rig.desk.idle()
        #expect(rig.journal.all == ["snapshot", "retire 101", "rotate 1 0", "mode 1 \(landscape) 永久", "restore"])
        #expect(rig.displays.others == [1: landscape])
    }

    @Test("远控在加屏前把内建屏转成竖的：加屏切入横屏组时不再转回竖屏，即使断开没转回，撤屏后两组都回到横屏")
    func remoteTurnsMainScreen() async throws {
        let rig = try Rig()
        let full = CGRect(x: 0, y: 31, width: 1440, height: 869)
        let narrow = CGRect(x: 0, y: 31, width: 900, height: 869)
        rig.displays.others = [1: landscape]
        rig.displays.otherBounds = [1: home]
        rig.displays.builtin = (1, landscape)
        // macOS 给「没有 Snug 屏」和「有 Snug 屏」两组各记一个方向，谁转的都记到此刻这组名下
        var alone = 0, together = 0
        rig.displays.onCreate = { [unowned displays = rig.displays, unowned windows = rig.windows] in
            displays.turn(1, to: together)
            if together == 0 { windows.setFrame(ghostty.key, full) }
        }
        rig.displays.onRetire = { [unowned displays = rig.displays] in displays.turn(1, to: alone) }
        let angle = { [unowned displays = rig.displays] in displays.rotations[1] ?? 0 }

        // 远控一连上就转成竖的，Snug 随后才加屏：切到横屏组时保留横屏，不把竖屏扩散到双屏组，也不再把放宽的窗口压窄
        rig.displays.turn(1, to: 90)
        rig.windows.setFrame(ghostty.key, narrow)
        alone = 90
        rig.desk.setWanted(true)
        await rig.desk.idle()
        #expect(angle() == 0)
        #expect(!rig.journal.all.contains { $0.hasPrefix("rotate") || $0.hasPrefix("mode") })
        #expect(rig.windows.window(ghostty.key)?.frame == full)
        together = angle()

        // 即使远控断开没转回，撤屏切回「没有 Snug 屏」那组记着的竖屏时也会转回 0°
        rig.journal.clear()
        rig.desk.setWanted(false)
        await rig.desk.idle()
        #expect(rig.displays.others == [1: landscape])
        #expect(angle() == 0)
        alone = angle()

        rig.journal.clear()
        rig.desk.setWanted(true)
        await rig.desk.idle()
        rig.desk.setWanted(false)
        await rig.desk.idle()
        #expect(!rig.journal.all.contains { $0.hasPrefix("rotate") })
    }

    @Test("撤屏时内建屏从竖屏回到横屏（含断开后锁屏睡着、唤醒才下线）：保留横屏，不掰回竖屏、不压窄窗口")
    func retireKeepsBuiltinLandscapeAfterSleep() async throws {
        let rig = try builtinRig()
        let full = CGRect(x: 0, y: 31, width: 1440, height: 869)
        await rig.ready()

        // 远程中内建屏被转成 270°，断开后 Mac 锁屏、显示器睡着，虚拟屏等唤醒才下线
        rig.displays.turn(1, to: 270)
        rig.windows.setFrame(ghostty.key, CGRect(x: 0, y: 31, width: 900, height: 869))
        rig.displays.asleep = [1]
        rig.displays.staysOnline = true
        rig.displays.onRetire = { [unowned displays = rig.displays, unowned windows = rig.windows] in
            displays.turn(1, to: 0)
            windows.setFrame(ghostty.key, full)
        }
        rig.desk.setWanted(false)
        await rig.desk.idle()
        #expect(!rig.journal.all.contains("restore"))

        // 唤醒后虚拟屏真正下线，系统切回单屏组的 0°：不再转回 270°，也不把放宽的窗口再压窄
        rig.journal.clear()
        rig.displays.asleep = []
        rig.displays.goOffline(101)
        rig.desk.settleDisplays()
        await rig.desk.idle()
        #expect(rig.journal.all == ["restore"])
        #expect(rig.displays.rotations[1] == nil)
        #expect(rig.displays.others == [1: landscape])
        #expect(rig.windows.window(ghostty.key)?.frame == full)
    }

    @Test("换屏前后都是竖屏：内建屏和外接屏都不碰", arguments: [true, false])
    func keepsConsistentPortrait(isBuiltin: Bool) async throws {
        let rig = try Rig()
        rig.displays.others = [1: landscape]
        rig.displays.otherBounds = [1: home]
        if isBuiltin { rig.displays.builtin = (1, landscape) }
        rig.displays.turn(1, to: 90)
        rig.desk.setWanted(true)
        await rig.desk.idle()
        rig.desk.setWanted(false)
        await rig.desk.idle()
        #expect(!rig.journal.all.contains { $0.hasPrefix("rotate") || $0.hasPrefix("mode") })
        #expect(rig.displays.rotations == [1: 90])
    }

    @Test("外接竖屏被系统切回横屏时仍转回竖屏，不受内建屏规则影响")
    func keepsExternalPortraitWhenSystemTurnsLandscape() async throws {
        let rig = try Rig()
        rig.displays.others = [5: external]
        rig.displays.otherBounds = [5: CGRect(x: 0, y: 0, width: 1920, height: 1080)]
        rig.displays.turn(5, to: 90)
        rig.displays.onCreate = { [unowned displays = rig.displays] in displays.turn(5, to: 0) }
        rig.desk.setWanted(true)
        await rig.desk.idle()
        #expect(rig.journal.all == ["snapshot", "create", "rotate 5 90", "restore"])
        #expect(rig.displays.rotations == [5: 90])
    }

    @Test("内建屏回到横屏时，三屏场景跳过旧排布不把外接屏挪歪，外接屏上的窗口仍按新原点放回，同时被转的外接屏照旧转回")
    func skipsPositionRestoreWhenOrientationChanged() async throws {
        let rig = try builtinRig()
        let left = CGRect(x: -1920, y: 0, width: 1920, height: 1080)
        let rightBefore = CGRect(x: 900, y: 900, width: 1920, height: 1080)
        let rightAfter = CGRect(x: 1440, y: 0, width: 1920, height: 1080)
        rig.displays.others[4] = external
        rig.displays.others[5] = external
        rig.displays.otherBounds[4] = left
        rig.displays.otherBounds[5] = rightBefore
        rig.displays.turn(1, to: 90)   // 内建屏 900x1440，右屏贴在 (900, 900)
        rig.windows.setFrame(finder.key, CGRect(x: 1000, y: 1000, width: 800, height: 500))
        rig.displays.onCreate = { [unowned displays = rig.displays, unowned windows = rig.windows] in
            displays.turn(1, to: 0)    // 内建屏回到 1440x900
            displays.turn(4, to: 90)   // 左外接屏被系统转歪
            displays.otherBounds[5] = rightAfter
            windows.setFrame(finder.key, CGRect(x: 50, y: 50, width: 800, height: 500))   // 故意挪偏，核实放回时按新原点平移
        }
        rig.desk.setWanted(true)
        await rig.desk.idle()
        #expect(rig.displays.rotations[1] == nil)
        #expect(rig.displays.rotations[4] == nil)
        #expect(rig.displays.otherBounds[5] == rightAfter)
        #expect(!rig.journal.all.contains { $0.hasPrefix("arrange") })
        #expect(rig.windows.window(finder.key)?.frame == CGRect(x: 1540, y: 100, width: 800, height: 500))
    }

    @Test("转屏失败后系统下次自己转回横屏，三屏场景同样跳过旧排布不把外接屏挪歪")
    func failedRotationRecoverySkipsStalePositionRestore() async throws {
        let rig = try builtinRig()
        let left = CGRect(x: -1920, y: 0, width: 1920, height: 1080)
        let rightPortrait = CGRect(x: 900, y: 900, width: 1920, height: 1080)
        let rightLandscape = CGRect(x: 1440, y: 0, width: 1920, height: 1080)
        rig.displays.others[4] = external
        rig.displays.others[5] = external
        rig.displays.otherBounds[4] = left
        rig.displays.otherBounds[5] = rightLandscape
        rig.displays.rotateFails = true
        rig.displays.onCreate = { [unowned displays = rig.displays] in
            displays.turn(1, to: 90)
            displays.otherBounds[5] = rightPortrait
        }
        await rig.ready()
        #expect(rig.displays.otherBounds[5] == rightPortrait)

        rig.journal.clear()
        rig.displays.onRetire = { [unowned displays = rig.displays] in
            displays.turn(1, to: 0)
            displays.otherBounds[5] = rightLandscape
        }
        rig.desk.setWanted(false)
        await rig.desk.idle()
        #expect(rig.displays.otherBounds[5] == rightLandscape)
        #expect(!rig.journal.all.contains { $0.hasPrefix("arrange") })
    }

    @Test("转屏失败但本批换屏前后横竖未变（一直停在 90° 或 0°→180°）：外接屏照旧摆回原位", arguments: [true, false])
    func failedRotationWithoutOrientationSwapStillRestoresPositions(stayPortrait: Bool) async throws {
        let rig = try builtinRig()
        let right = CGRect(x: 1440, y: 0, width: 1920, height: 1080)
        rig.displays.others[5] = external
        rig.displays.otherBounds[5] = right
        rig.displays.rotateFails = true
        if stayPortrait {
            rig.displays.onCreate = { [unowned displays = rig.displays] in
                displays.turn(1, to: 90)
                displays.otherBounds[5] = CGRect(x: 900, y: 0, width: 1920, height: 1080)
            }
            await rig.ready()
            rig.journal.clear()
            let portraitRight = CGRect(x: 900, y: 0, width: 1920, height: 1080)
            rig.displays.onRetire = { [unowned displays = rig.displays] in
                displays.otherBounds[5] = portraitRight.offsetBy(dx: 0, dy: 260)
            }
            rig.desk.setWanted(false)
            await rig.desk.idle()
            #expect(rig.displays.otherBounds[5] == portraitRight)
        } else {
            rig.displays.onCreate = { [unowned displays = rig.displays] in
                displays.turn(1, to: 180)
                displays.otherBounds[5] = right.offsetBy(dx: 0, dy: 260)
            }
            rig.desk.setWanted(true)
            await rig.desk.idle()
            #expect(rig.displays.otherBounds[5] == right)
        }
    }

    @Test("加屏时没能转回来：转着的样子不是用户的，撤屏时系统自己转回来了，不能再转成竖的、也不写进永久配置")
    func failedRotationIsNotTheUsers() async throws {
        let rig = try turnedRig()
        rig.displays.rotateFails = true
        await rig.ready()
        #expect(rig.displays.others == [1: portrait])
        rig.displays.rotateFails = false
        rig.displays.onRetire = { [unowned displays = rig.displays] in displays.turn(1, to: 0) }
        rig.desk.setWanted(false)
        await rig.desk.idle()
        #expect(rig.journal.all == ["snapshot", "retire 101", "restore"])
        #expect(rig.displays.others == [1: landscape])

        // 恢复了就不再记着：之后用户自己转成竖的，照用户的
        rig.journal.clear()
        rig.displays.onCreate = nil
        rig.displays.onRetire = nil
        rig.displays.turn(1, to: 90)
        rig.desk.setWanted(true)
        await rig.desk.idle()
        #expect(!rig.journal.all.contains { $0.hasPrefix("rotate") })
        #expect(rig.displays.rotations == [1: 90])
    }

    @Test("没能转回来时只记着方向：加屏那一刻远控临时改的 30Hz 不是用户的，撤屏后不写回去")
    func failedRotationKeepsOnlyRotation() async throws {
        let rig = try turnedRig()
        var slow = landscape
        slow.refreshRate = 30
        rig.displays.others = [1: slow]
        rig.displays.rotateFails = true
        await rig.ready()
        rig.displays.rotateFails = false
        rig.displays.onRetire = { [unowned displays = rig.displays] in
            displays.turn(1, to: 0)
            displays.others[1] = landscape   // 远控已经还原成 60Hz
        }
        rig.desk.setWanted(false)
        await rig.desk.idle()
        #expect(!rig.journal.all.contains { $0.hasPrefix("mode") })
        #expect(rig.displays.others == [1: landscape])
    }

    @Test("没能转回来、右边接着外接屏：内建屏上的窗口留给系统安置，不按横屏时的位置放到外接屏上去")
    func failedRotationKeepsWindowsOnTheirDisplay() async throws {
        let rig = try builtinRig()
        let squeezed = CGRect(x: 400, y: 100, width: 500, height: 600)
        rig.displays.others[5] = external
        rig.displays.otherBounds[5] = CGRect(x: 1440, y: 0, width: 1920, height: 1080)
        rig.windows.setFrame(ghostty.key, CGRect(x: 900, y: 100, width: 500, height: 600))
        rig.displays.rotateFails = true
        rig.displays.onCreate = { [unowned displays = rig.displays, unowned windows = rig.windows] in
            displays.turn(1, to: 90)
            displays.otherBounds[5]?.origin.x = 900
            windows.setFrame(ghostty.key, squeezed)
        }
        rig.desk.setWanted(true)
        await rig.desk.idle()
        #expect(rig.windows.window(ghostty.key)?.frame == squeezed)
        rig.displays.onRetire = { [unowned displays = rig.displays] in
            displays.turn(1, to: 0)
            displays.otherBounds[5]?.origin.x = 1440
        }
        rig.desk.setWanted(false)
        await rig.desk.idle()
        #expect(rig.windows.window(ghostty.key)?.frame == squeezed)
    }

    @Test("没能转回来，撤屏时系统自己转回来、把窗口也放宽了：不按转着时的样子再压窄")
    func keepsWindowsWidenedBySystem() async throws {
        let rig = try turnedRig()
        let full = CGRect(x: 0, y: 31, width: 1440, height: 869)
        rig.displays.rotateFails = true
        await rig.ready()
        rig.windows.setFrame(ghostty.key, CGRect(x: 0, y: 31, width: 900, height: 869))
        rig.displays.onRetire = { [unowned displays = rig.displays, unowned windows = rig.windows] in
            displays.turn(1, to: 0)
            windows.setFrame(ghostty.key, full)
        }
        rig.desk.setWanted(false)
        await rig.desk.idle()
        #expect(rig.windows.window(ghostty.key)?.frame == full)
    }

    @Test("没能转回来之后，用户自己又转成了别的角度：照用户的，不再转回最初的样子")
    func keepsAngleChosenLater() async throws {
        let rig = try turnedRig()
        rig.displays.rotateFails = true
        await rig.ready()
        rig.displays.rotateFails = false
        rig.displays.turn(1, to: 270)
        rig.desk.setWanted(false)
        await rig.desk.idle()
        #expect(!rig.journal.all.contains { $0.hasPrefix("rotate") })
        #expect(rig.displays.rotations == [1: 270])
    }

    @Test("加屏时没能转回来，下次换屏幕组合再转一次")
    func retriesRotationOnNextChange() async throws {
        let rig = try turnedRig()
        rig.displays.rotateFails = true
        await rig.ready()
        rig.displays.rotateFails = false
        rig.desk.setWanted(false)
        await rig.desk.idle()
        #expect(rig.journal.all == ["snapshot", "retire 101", "rotate 1 0", "restore"])
        #expect(rig.displays.others == [1: landscape])
    }

    @Test("没能转回来、又有常驻的屏：远程结束后补写永久配置时，不把竖着的模式写进去")
    func doesNotPersistTurnedMode() async throws {
        let rig = try turnedRig()
        rig.displays.rotateFails = true
        var phone = rig.desk.wish
        phone.prepared = true
        let spec = ScreenSpec(name: "Snug 第二块", productID: ScreenSpec.portraitProductID,
                              serials: [200_100_000, 200_100_001, 200_100_002], maxPixels: ScreenFit.portraitPixels)
        let other = ScreenWish(id: ScreenID("second"), spec: spec, fit: .standard, behavior: .touch)
        rig.desk.setRemote(true)
        rig.set.setWishes([phone, other])
        await rig.set.idle()
        rig.timeline.advance(10)
        rig.set.dismissScreen(other.id)
        await rig.set.idle()
        rig.journal.clear()
        rig.set.setWishes([])
        rig.set.setWishes([phone])
        rig.desk.setRemote(false)
        await rig.set.idle()
        rig.desk.settleDisplays()
        await rig.set.idle()
        #expect(!rig.journal.all.contains("mode 1 \(portrait) 永久"))
    }
}
