import SwiftUI
import AppKit

struct MouseInputHandler: NSViewRepresentable {
    let onEvent: (InputEvent) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onEvent: onEvent)
    }

    func makeNSView(context: Context) -> HandlerView {
        let view = HandlerView()
        view.coordinator = context.coordinator
        return view
    }

    func updateNSView(_ nsView: HandlerView, context: Context) {
        context.coordinator.update(onEvent: onEvent)
        nsView.coordinator = context.coordinator
    }

    @MainActor
    final class Coordinator {
        private var onEvent: (InputEvent) -> Void

        init(onEvent: @escaping (InputEvent) -> Void) {
            self.onEvent = onEvent
        }

        func update(onEvent: @escaping (InputEvent) -> Void) {
            self.onEvent = onEvent
        }

        func send(_ event: InputEvent) {
            // AppKit delivers NSView mouse events on the main thread. Dispatching
            // asynchronously here could deliver an event to a view after it changed.
            onEvent(event)
        }
    }

    @MainActor
    final class HandlerView: NSView {
        weak var coordinator: Coordinator?

        override func mouseDown(with event: NSEvent) {
            let isShiftPressed = event.modifierFlags.contains(.shift)

            switch event.clickCount {
            case 1:
                coordinator?.send(.leftClick(isShiftPressed: isShiftPressed))
            case 2:
                coordinator?.send(.leftDoubleClick(isShiftPressed: isShiftPressed))
            default:
                break
            }
        }

        override func rightMouseDown(with event: NSEvent) {
            coordinator?.send(.rightClick)
        }
    }
}
