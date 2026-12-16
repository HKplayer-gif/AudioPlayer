import SwiftUI
import AppKit

@MainActor
final class AudioPlayerAppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    static var pendingExternalFileURLs: [URL] = []
    static var externalFileOpenHandler: (([URL]) -> Void)?

    let appController = AppController()
    private var mainWindow: NSWindow?

    func applicationDidBecomeActive(_ notification: Notification) {
        appController.handleApplicationDidBecomeActive()
    }

    func applicationWillResignActive(_ notification: Notification) {
        appController.handleApplicationWillResignActive()
    }

    func applicationDidHide(_ notification: Notification) {
        updateMainWindowVisibility()
    }

    func applicationDidUnhide(_ notification: Notification) {
        updateMainWindowVisibility()
    }

    func windowDidChangeOcclusionState(_ notification: Notification) {
        updateMainWindowVisibility()
    }

    func windowDidMiniaturize(_ notification: Notification) {
        updateMainWindowVisibility()
    }

    func windowDidDeminiaturize(_ notification: Notification) {
        updateMainWindowVisibility()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        updateMainWindowVisibility()
    }

    func windowWillClose(_ notification: Notification) {
        updateMainWindowVisibility()
    }

    private func updateMainWindowVisibility() {
        guard let window = mainWindow else {
            appController.handleMainWindowVisibilityChanged(false)
            return
        }
        let isVisible = !NSApp.isHidden
            && window.isVisible
            && !window.isMiniaturized
            && window.occlusionState.contains(.visible)
        appController.handleMainWindowVisibilityChanged(isVisible)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let rootView = MainView(appController: appController)
            .environment(appController)

        let hostingView = NSHostingView(rootView: rootView)
        // Let AppKit manage the standard frame instead of SwiftUI's fitting size.
        hostingView.sizingOptions = []
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 700),
            styleMask: [
                .titled,
                .closable,
                .miniaturizable,
                .resizable
            ],
            backing: .buffered,
            defer: false
        )

        window.title = "Audio Player"
        // Start in the native window appearance. Mode 2 applies its own navy
        // surface through WindowBackgroundAppearanceBridge; Mode 1 never inherits it.
        window.backgroundColor = .windowBackgroundColor
        window.titlebarAppearsTransparent = false
        window.titlebarSeparatorStyle = .automatic
        // Keep the app in the current desktop; do not enter native full-screen Spaces.
        window.collectionBehavior = [.fullScreenNone]
        window.contentView = hostingView
        window.delegate = self
        mainWindow = window
        window.makeKeyAndOrderFront(nil)
        updateMainWindowVisibility()
        NSApp.activate(ignoringOtherApps: true)
        // Allow AppKit to finish presenting the ordinary window before asking
        // it to apply its standard (visible-screen) frame.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self, weak window] in
            guard let self, let window else { return }
            if !window.isZoomed {
                window.zoom(nil)
            }
            self.updateMainWindowVisibility()
        }

        AudioPlayerAppDelegate.externalFileOpenHandler = { [weak self] urls in
            guard let self else { return }
            for url in urls {
                self.handleExternalFileOpen(url)
            }
        }
    }

    func windowWillUseStandardFrame(_ window: NSWindow, defaultFrame newFrame: NSRect) -> NSRect {
        let screen = window.screen ?? NSScreen.main ?? NSScreen.screens.first
        return screen?.visibleFrame ?? newFrame
    }

    func applicationWillTerminate(_ notification: Notification) {
        appController.shutdown()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        deliverExternalFiles(urls)
    }

    private func deliverExternalFiles(_ urls: [URL]) {
        guard !urls.isEmpty else { return }

        if let handler = Self.externalFileOpenHandler {
            handler(urls)
        } else {
            Self.pendingExternalFileURLs.append(contentsOf: urls)
        }
    }

    private func handleExternalFileOpen(_ url: URL) {
        appController.handleExternalFileOpen(url)
        mainWindow?.makeKeyAndOrderFront(nil)
    }
}

@main
struct AudioPlayerApp: App {
    @NSApplicationDelegateAdaptor(AudioPlayerAppDelegate.self)
    private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}
