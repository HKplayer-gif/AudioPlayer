import AppKit
import Carbon

@MainActor
final class AnimationHotKeyManager {
    var onPressed: (() -> Void)?

    private var eventHandler: EventHandlerRef?
    private var hotKeyReference: EventHotKeyRef?

    init() {
        installEventHandler()
    }

    @discardableResult
    func register(keyCode: UInt32, shift: Bool) -> Bool {
        unregister()
        guard eventHandler != nil else { return false }

        let hotKeyID = EventHotKeyID(
            signature: OSType(0x414E494D),
            id: 1
        )
        let status = RegisterEventHotKey(
            keyCode,
            UInt32(cmdKey) | (shift ? UInt32(shiftKey) : 0),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyReference
        )
        return status == noErr
    }

    func unregister() {
        if let hotKeyReference {
            UnregisterEventHotKey(hotKeyReference)
        }
        hotKeyReference = nil
    }

    func shutdown() {
        unregister()
        if let eventHandler {
            RemoveEventHandler(eventHandler)
        }
        eventHandler = nil
    }

    private func installEventHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let userData = UnsafeMutableRawPointer(
            Unmanaged.passUnretained(self).toOpaque()
        )

        let callback: EventHandlerProcPtr = { _, event, userData in
            guard let event, let userData else {
                return OSStatus(eventNotHandledErr)
            }

            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(
                event,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )
            guard status == noErr,
                  hotKeyID.signature == OSType(0x414E494D),
                  hotKeyID.id == 1 else {
                return OSStatus(eventNotHandledErr)
            }

            let owner = Unmanaged<AnimationHotKeyManager>
                .fromOpaque(userData)
                .takeUnretainedValue()
            Task { @MainActor in
                owner.onPressed?()
            }
            return noErr
        }

        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventType,
            userData,
            &eventHandler
        )
        if status != noErr {
            eventHandler = nil
        }
    }
}
