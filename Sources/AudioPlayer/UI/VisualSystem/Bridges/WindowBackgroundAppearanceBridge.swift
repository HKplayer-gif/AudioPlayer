import AppKit
import SwiftUI

struct WindowBackgroundAppearanceBridge: NSViewRepresentable {
    let isEnhanced: Bool
    let themeHex: UInt32

    func makeNSView(context: Context) -> WindowBackgroundAppearanceView {
        let view = WindowBackgroundAppearanceView()
        view.isEnhanced = isEnhanced
        view.themeHex = themeHex
        return view
    }

    func updateNSView(_ view: WindowBackgroundAppearanceView, context: Context) {
        view.isEnhanced = isEnhanced
        view.themeHex = themeHex
        view.applyAppearance()
    }
}

@MainActor
final class WindowBackgroundAppearanceView: NSView {
    var isEnhanced = false
    var themeHex: UInt32 = 0x000000

    private weak var styledWindow: NSWindow?
    private var originalAppearance: WindowAppearance?
    private var lastAppliedAppearance: WindowAppearance?

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if window !== newWindow {
            restoreStyledWindow()
        }
        super.viewWillMove(toWindow: newWindow)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        applyAppearance()
    }

    func applyAppearance() {
        guard let window else {
            restoreStyledWindow()
            return
        }

        if styledWindow !== window {
            restoreStyledWindow()
            styledWindow = window
            originalAppearance = WindowAppearance(window: window)
        }

        guard originalAppearance != nil else { return }

        guard isEnhanced else {
            restoreStyledWindow()
            return
        }

        let target = WindowAppearance(
            backgroundColor: NSColor(
                srgbRed: CGFloat((themeHex >> 16) & 0xFF) / 255 * 0.12,
                green: CGFloat((themeHex >> 8) & 0xFF) / 255 * 0.12,
                blue: CGFloat(themeHex & 0xFF) / 255 * 0.12,
                alpha: 1
            ),
            titlebarAppearsTransparent: true,
            titlebarSeparatorStyle: .none
        )
        target.apply(to: window)
        lastAppliedAppearance = target
    }

    private func restoreStyledWindow() {
        guard let window = styledWindow,
              let originalAppearance,
              let appliedAppearance = lastAppliedAppearance else {
            styledWindow = nil
            self.originalAppearance = nil
            lastAppliedAppearance = nil
            return
        }

        // Restore each property only while it still has the value this bridge set.
        // This avoids overwriting a later change made by another window owner.
        if window.backgroundColor.isEqual(appliedAppearance.backgroundColor) {
            window.backgroundColor = originalAppearance.backgroundColor
        }
        if window.titlebarAppearsTransparent == appliedAppearance.titlebarAppearsTransparent {
            window.titlebarAppearsTransparent = originalAppearance.titlebarAppearsTransparent
        }
        if window.titlebarSeparatorStyle == appliedAppearance.titlebarSeparatorStyle {
            window.titlebarSeparatorStyle = originalAppearance.titlebarSeparatorStyle
        }

        styledWindow = nil
        self.originalAppearance = nil
        lastAppliedAppearance = nil
    }
}

@MainActor
private struct WindowAppearance {
    let backgroundColor: NSColor
    let titlebarAppearsTransparent: Bool
    let titlebarSeparatorStyle: NSTitlebarSeparatorStyle

    init(window: NSWindow) {
        backgroundColor = window.backgroundColor
        titlebarAppearsTransparent = window.titlebarAppearsTransparent
        titlebarSeparatorStyle = window.titlebarSeparatorStyle
    }

    init(
        backgroundColor: NSColor,
        titlebarAppearsTransparent: Bool,
        titlebarSeparatorStyle: NSTitlebarSeparatorStyle
    ) {
        self.backgroundColor = backgroundColor
        self.titlebarAppearsTransparent = titlebarAppearsTransparent
        self.titlebarSeparatorStyle = titlebarSeparatorStyle
    }

    func apply(to window: NSWindow) {
        window.backgroundColor = backgroundColor
        window.titlebarAppearsTransparent = titlebarAppearsTransparent
        window.titlebarSeparatorStyle = titlebarSeparatorStyle
    }
}
