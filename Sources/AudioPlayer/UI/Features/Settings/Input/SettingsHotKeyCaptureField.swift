import AppKit
import Carbon
import SwiftUI

struct SettingsHotKeyCaptureField: NSViewRepresentable {
    let keyLabel: String
    var isEnhanced: Bool = false
    var glowColorHex: UInt32 = 0x404060
    let onCapture: (UInt32, String, Bool) -> Void
    let onCancel: () -> Void

    func makeNSView(context: Context) -> SettingsKeyCaptureNSView {
        let view = SettingsKeyCaptureNSView()
        view.onCapture = onCapture
        view.onCancel = onCancel
        view.keyLabel = keyLabel
        view.isEnhanced = isEnhanced
        view.glowColorHex = glowColorHex
        return view
    }

    func updateNSView(
        _ view: SettingsKeyCaptureNSView,
        context: Context
    ) {
        view.onCapture = onCapture
        view.onCancel = onCancel
        view.keyLabel = keyLabel
        view.isEnhanced = isEnhanced
        view.glowColorHex = glowColorHex
        view.needsDisplay = true
    }
}

final class SettingsKeyCaptureNSView: NSView {
    var onCapture: ((UInt32, String, Bool) -> Void)?
    var onCancel: (() -> Void)?
    var keyLabel = "?"
    var isEnhanced = false
    var glowColorHex: UInt32 = 0x404060
    private var isCapturing = false

    override var acceptsFirstResponder: Bool { true }

    override func mouseDown(with event: NSEvent) {
        isCapturing = true
        window?.makeFirstResponder(self)
        needsDisplay = true
    }

    override func rightMouseDown(with event: NSEvent) {
        guard isCapturing else { return }
        isCapturing = false
        onCancel?()
        needsDisplay = true
    }

    override func resignFirstResponder() -> Bool {
        if isCapturing {
            isCapturing = false
            onCancel?()
            needsDisplay = true
        }
        return super.resignFirstResponder()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard window == nil, isCapturing else { return }
        isCapturing = false
        onCancel?()
        needsDisplay = true
    }

    override func keyDown(with event: NSEvent) {
        guard isCapturing else {
            super.keyDown(with: event)
            return
        }

        if event.keyCode == UInt16(kVK_Escape) {
            isCapturing = false
            onCancel?()
            needsDisplay = true
            return
        }

        guard event.modifierFlags.intersection([.command, .control, .option]).isEmpty,
              let characters = event.characters,
              let scalar = characters.unicodeScalars.first,
              !CharacterSet.controlCharacters.contains(scalar) else {
            NSSound.beep()
            return
        }

        isCapturing = false
        onCapture?(
            UInt32(event.keyCode),
            String(characters).uppercased(),
            event.modifierFlags.contains(.shift)
        )
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let background = NSBezierPath(
            roundedRect: bounds,
            xRadius: 7,
            yRadius: 7
        )

        if isEnhanced {
            NSColor(calibratedWhite: 0.015, alpha: 0.98).setFill()
        } else {
            (isCapturing
                ? NSColor.controlAccentColor.withAlphaComponent(0.16)
                : NSColor.controlBackgroundColor
            ).setFill()
        }
        background.fill()

        let borderColor = isEnhanced
            ? NSColor.white.withAlphaComponent(0.82)
            : (isCapturing ? NSColor.controlAccentColor : NSColor.separatorColor)
        background.lineWidth = 1
        if isEnhanced {
            NSGraphicsContext.saveGraphicsState()
            let borderGlow = NSShadow()
            let hex = glowColorHex
            borderGlow.shadowColor = NSColor(
                calibratedRed: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 0.48
            )
            borderGlow.shadowBlurRadius = 3
            borderGlow.set()
            borderColor.setStroke()
            background.stroke()
            NSGraphicsContext.restoreGraphicsState()
        } else {
            borderColor.setStroke()
            background.stroke()
        }

        let text = isCapturing
            ? "Press a key… (Esc to cancel)"
            : "⌘ + \(keyLabel)   ·   Click to change"
        let textColor = isEnhanced ? NSColor.white : NSColor.labelColor
        var attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: textColor
        ]
        if isEnhanced {
            let hex = glowColorHex
            let glow = NSColor(
                calibratedRed: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
            let shadow = NSShadow()
            shadow.shadowColor = glow.withAlphaComponent(0.58)
            shadow.shadowBlurRadius = 3
            shadow.shadowOffset = .zero
            attributes[.shadow] = shadow
        }
        let size = text.size(withAttributes: attributes)
        text.draw(
            at: NSPoint(
                x: (bounds.width - size.width) / 2,
                y: (bounds.height - size.height) / 2
            ),
            withAttributes: attributes
        )
    }
}
