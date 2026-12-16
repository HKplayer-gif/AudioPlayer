import SwiftUI

enum VisualAppearance: String, Equatable {
    case native
    case enhanced
}

enum MotionPreference: String, Equatable {
    case enabled
    case reduced
    case off

    /// Hover sweeps, reveal entrances, and pointer decoration are nonessential motion.
    var allowsDecorativeMotion: Bool {
        self == .enabled
    }
}

struct VisualThemeTokens: Equatable {
    let themeColorHex: UInt32
    let glowColorHex: UInt32
    let spotlightColorHex: UInt32
}

struct VisualEffectPreferences: Equatable {
    let liquidGlassEnabled: Bool
}

struct VisualStyleContext: Equatable {
    let appearance: VisualAppearance
    let motion: MotionPreference
    let theme: VisualThemeTokens
    let effects: VisualEffectPreferences

    var usesEnhancedAppearance: Bool {
        appearance == .enhanced
    }

    /// Optional effects must never leak into Native mode, even when their
    /// persisted preference remains enabled.
    var usesLiquidGlass: Bool {
        usesEnhancedAppearance && effects.liquidGlassEnabled
    }

    /// Transitional adapter: preserves the existing single-switch behavior.
    /// The persisted setting will be split only in a separate, migration-aware change.
    static func legacy(
        enableAnimation: Bool,
        themeColorHex: UInt32,
        glowColorHex: UInt32,
        spotlightColorHex: UInt32,
        liquidGlassEnabled: Bool
    ) -> VisualStyleContext {
        VisualStyleContext(
            appearance: enableAnimation ? .enhanced : .native,
            motion: enableAnimation ? .enabled : .off,
            theme: VisualThemeTokens(
                themeColorHex: themeColorHex,
                glowColorHex: glowColorHex,
                spotlightColorHex: spotlightColorHex
            ),
            effects: VisualEffectPreferences(
                liquidGlassEnabled: liquidGlassEnabled
            )
        )
    }

    static let nativeDefault = VisualStyleContext(
        appearance: .native,
        motion: .off,
        theme: VisualThemeTokens(
            themeColorHex: 0x000000,
            glowColorHex: 0xFFFFFF,
            spotlightColorHex: 0x404060
        ),
        effects: VisualEffectPreferences(
            liquidGlassEnabled: false
        )
    )
}

private struct VisualStyleContextKey: EnvironmentKey {
    static let defaultValue = VisualStyleContext.nativeDefault
}

extension EnvironmentValues {
    var visualStyleContext: VisualStyleContext {
        get { self[VisualStyleContextKey.self] }
        set { self[VisualStyleContextKey.self] = newValue }
    }
}
