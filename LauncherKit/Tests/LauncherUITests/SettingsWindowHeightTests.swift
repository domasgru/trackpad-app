import CoreGraphics
import Testing

@testable import LauncherUI

@Suite struct SettingsWindowHeightTests {
    private let titleBar: CGFloat = 28

    @Test func aTallContentIsCappedSoTheWholeWindowIsNinetyFivePercentOfTheVisibleHeight() {
        // 95% of 700 is 665, under the 738 pt cap, so the share decides.
        let content = SettingsWindowHeight.contentHeight(fitting: 1_000 - 28, titleBar: titleBar, visible: 700)
        #expect(content == 637)
        #expect(content + titleBar == 665)
    }

    @Test func onATallDisplayTheWholeWindowIsCappedAt738Points() {
        let content = SettingsWindowHeight.contentHeight(fitting: 1_000, titleBar: titleBar, visible: 1_200)
        #expect(content == 710)
        #expect(content + titleBar == 738)
    }

    @Test func aContentThatFitsKeepsItsOwnHeight() {
        #expect(SettingsWindowHeight.contentHeight(fitting: 600, titleBar: titleBar, visible: 1_200) == 600)
    }

    @Test func theWindowGrowsToTheCapAndNoFurther() {
        #expect(SettingsWindowHeight.contentHeight(fitting: 700, titleBar: titleBar, visible: 1_000) == 700)
        #expect(SettingsWindowHeight.contentHeight(fitting: 760, titleBar: titleBar, visible: 1_000) == 710)
    }

    @Test func aContentExactlyAtTheCapIsReturnedAsIs() {
        #expect(SettingsWindowHeight.contentHeight(fitting: 710, titleBar: titleBar, visible: 1_000) == 710)
    }

    @Test func aCappedWindowWidensByALegacyScrollersWidth() {
        #expect(SettingsWindowHeight.contentWidth(fitting: 358, isCapped: true, scrollerWidth: 15) == 373)
    }

    @Test func aCappedWindowWithAnOverlayScrollerKeepsTheContentsWidth() {
        #expect(SettingsWindowHeight.contentWidth(fitting: 358, isCapped: true, scrollerWidth: 0) == 358)
    }

    @Test func aWindowThatFitsKeepsTheContentsWidthWhateverTheScroller() {
        #expect(SettingsWindowHeight.contentWidth(fitting: 358, isCapped: false, scrollerWidth: 15) == 358)
    }
}
