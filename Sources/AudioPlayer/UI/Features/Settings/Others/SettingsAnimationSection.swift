import AppKit
import SwiftUI

struct SettingsAnimationSection: View {
    @Environment(\.visualStyleContext) private var visualStyle
    @Binding var draft: SettingsState
    @State private var colorPanelSnapshot: ColorPanelAppearanceSnapshot?

    var body: some View {
        VStack(alignment: .leading, spacing: visualStyle.usesEnhancedAppearance ? 0 : 10) {
            GlowText("Animation")
                .font(.headline)
                .padding(.bottom, 10)

            HStack {
                GlowText("Enable Animation")
                Spacer()
                Toggle("", isOn: $draft.enableAnimation)
                    .labelsHidden()
                    .frame(width: 160)
            }
            .settingsListRow()

            HStack(alignment: .center) {
                GlowText("Toggle Shortcut")
                Spacer()
                SettingsHotKeyCaptureField(
                    keyLabel: (draft.animationTriggerShift ? "⇧ + " : "")
                        + draft.animationTriggerKeyLabel,
                    isEnhanced: visualStyle.usesEnhancedAppearance,
                    glowColorHex: visualStyle.theme.glowColorHex,
                    onCapture: { code, label, shift in
                        guard !(code == draft.screenEffectTriggerKeyCode
                            && shift == draft.screenEffectTriggerShift) else {
                            NSSound.beep()
                            return
                        }
                        draft.animationTriggerKeyCode = code
                        draft.animationTriggerKeyLabel = label
                        draft.animationTriggerShift = shift
                    },
                    onCancel: {}
                )
                .frame(width: 220, height: 32)
            }
            .settingsListRow()

            HStack {
                GlowText("Enable Liquid Glass")
                Spacer()
                Toggle("", isOn: $draft.enableLiquidGlass)
                    .labelsHidden()
                    .frame(width: 160)
            }
            .settingsListRow()

            AnimationColorSettingRow(
                title: "Theme Color",
                color: themeColorBinding,
                resetHex: 0x101020
            )
            .settingsListRow()

            AnimationColorSettingRow(
                title: "UI Secondary Color",
                color: glowColorBinding,
                resetHex: 0xFFF0D0
            )
            .settingsListRow()

            AnimationColorSettingRow(
                title: "Glow Color",
                color: spotlightColorBinding,
                resetHex: 0x404060
            )
            .settingsListRow()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear {
            if colorPanelSnapshot == nil {
                colorPanelSnapshot = ColorPanelAppearanceSnapshot(panel: .shared)
            }
            configureColorPanelAppearance()
        }
        .onChange(of: visualStyle.usesEnhancedAppearance) { _, _ in
            configureColorPanelAppearance()
        }
        .onDisappear {
            colorPanelSnapshot?.restore(to: .shared)
            colorPanelSnapshot = nil
        }
    }

    private func configureColorPanelAppearance() {
        let panel = NSColorPanel.shared

        guard visualStyle.usesEnhancedAppearance else {
            colorPanelSnapshot?.restore(to: panel)
            return
        }

        panel.appearance = nil
        panel.backgroundColor = .windowBackgroundColor
        panel.contentView?.wantsLayer = true
        panel.contentView?.layer?.backgroundColor = nil

        let frameView = panel.contentView?.superview
        frameView?.wantsLayer = true
        frameView?.layer?.borderColor = NSColor.white.cgColor
        frameView?.layer?.borderWidth = 1
    }

    private var themeColorBinding: Binding<Color> {
        Binding(
            get: { Color(rgbHex: draft.animationThemeColorHex) },
            set: { draft.animationThemeColorHex = $0.rgbHex }
        )
    }

    private var glowColorBinding: Binding<Color> {
        Binding(
            get: { Color(rgbHex: draft.animationGlowColorHex) },
            set: { draft.animationGlowColorHex = $0.rgbHex }
        )
    }

    private var spotlightColorBinding: Binding<Color> {
        Binding(
            get: { Color(rgbHex: draft.animationSpotlightColorHex) },
            set: { draft.animationSpotlightColorHex = $0.rgbHex }
        )
    }

}


@MainActor
private struct ColorPanelAppearanceSnapshot {
    let appearance: NSAppearance?
    let backgroundColor: NSColor
    let contentView: NSView?
    let contentWantsLayer: Bool
    let contentLayerBackgroundColor: CGColor?
    let frameView: NSView?
    let frameWantsLayer: Bool
    let frameBorderColor: CGColor?
    let frameBorderWidth: CGFloat

    init(panel: NSColorPanel) {
        appearance = panel.appearance
        backgroundColor = panel.backgroundColor

        contentView = panel.contentView
        contentWantsLayer = panel.contentView?.wantsLayer ?? false
        contentLayerBackgroundColor = panel.contentView?.layer?.backgroundColor

        frameView = panel.contentView?.superview
        frameWantsLayer = frameView?.wantsLayer ?? false
        frameBorderColor = frameView?.layer?.borderColor
        frameBorderWidth = frameView?.layer?.borderWidth ?? 0
    }

    func restore(to panel: NSColorPanel) {
        panel.appearance = appearance
        panel.backgroundColor = backgroundColor

        contentView?.layer?.backgroundColor = contentLayerBackgroundColor
        contentView?.wantsLayer = contentWantsLayer

        frameView?.layer?.borderColor = frameBorderColor
        frameView?.layer?.borderWidth = frameBorderWidth
        frameView?.wantsLayer = frameWantsLayer
    }
}
