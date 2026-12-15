import SwiftUI
import AppKit

struct MainView: View {

    private enum SidebarSection: Hashable {
        case nowPlaying
        case library
        case settings
    }

    @Environment(AppController.self) private var appController
    @State private var sidebarSelection: SidebarSection?
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @State private var pendingSidebarSelection: SidebarSection?
    @State private var showingUnsavedChangesAlert = false
    @State private var handledExternalOpenGeneration = 0
    @State private var pointerEffects = PointerEffectsModel()

    @MainActor
    init(appController: AppController) {
        switch appController.persistence.appState.sidebarSection {
        case "library":
            _sidebarSelection = State(initialValue: .library)
        case "settings":
            _sidebarSelection = State(initialValue: .settings)
        case "nowPlaying":
            _sidebarSelection = State(initialValue: .nowPlaying)
        default:
            _sidebarSelection = State(initialValue: .nowPlaying)
        }
    }

    private func persistSidebarSelection(
        _ selection: SidebarSection?
    ) {
        let section: String?

        switch selection {
        case .nowPlaying:
            section = "nowPlaying"
        case .library:
            section = "library"
        case .settings:
            section = "settings"
        case nil:
            section = nil
        }

        var appState = appController.persistence.appState
        appState.sidebarSection = section
        appController.persistence.reportApp(appState)
    }

    private var selectedSidebarIndex: Int {
        switch sidebarSelection {
        case .nowPlaying: return 0
        case .library: return 1
        case .settings: return 2
        case nil: return 0
        }
    }

    var body: some View {
        GeometryReader { _ in
            ZStack {
                WindowBackgroundAppearanceBridge(
                    isEnhanced: appController.isEnhancedAnimationEnabled,
                    themeHex: appController.settings.animationThemeColorHex
                )
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

                if appController.isEnhancedAnimationEnabled {
                    EnhancedPalette.background(themeHex: appController.settings.animationThemeColorHex).ignoresSafeArea()
                }
                Group {
            if appController.isReady {
                NavigationSplitView(columnVisibility: $columnVisibility) {
                    VStack(spacing: 7) {
                        PixelCardSidebarButton(
                            title: "Now Playing", systemImage: "play.circle",
                            isSelected: sidebarSelection == .nowPlaying,
                            selectedIndex: selectedSidebarIndex, index: 0
                        ) { sidebarSelection = .nowPlaying }

                        PixelCardSidebarButton(
                            title: "Library", systemImage: "music.note.list",
                            isSelected: sidebarSelection == .library,
                            selectedIndex: selectedSidebarIndex, index: 1
                        ) { sidebarSelection = .library }

                        PixelCardSidebarButton(
                            title: "Settings", systemImage: "gearshape",
                            isSelected: sidebarSelection == .settings,
                            selectedIndex: selectedSidebarIndex, index: 2
                        ) { sidebarSelection = .settings }

                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .background {
                        ZStack {
                            appController.isEnhancedAnimationEnabled
                                ? EnhancedPalette.sidebar(themeHex: appController.settings.animationThemeColorHex)
                                : Color.clear
                        }
                    }
                    .safeAreaInset(edge: .bottom) {
                        Button {
                            NSApplication.shared.terminate(nil)
                        } label: {
                            HStack(spacing: 6) {
                                Label("Quit", systemImage: "power")
                                Spacer(minLength: 0)
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 7)
                            .frame(maxWidth: .infinity)
                            .contentShape(RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.red.opacity(0.88)))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.white.opacity(0.42), lineWidth: 0.8))
                        .shadow(color: .red.opacity(0.72), radius: 10, x: 0, y: 0)
                        .shadow(color: .red.opacity(0.35), radius: 18, x: 0, y: 1)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 10)
                    }
                    .navigationTitle("Audio Player")
                } detail: {
                    ZStack {
                        if appController.isEnhancedAnimationEnabled {
                            EnhancedDetailSurface(themeHex: appController.settings.animationThemeColorHex)
                                .zIndex(0)
                        }
                        PointerGridLayer(
                            isActive: appController.isEnhancedAnimationEnabled && appController.isApplicationActive,
                            model: pointerEffects
                        )

                        switch sidebarSelection {
                    case .nowPlaying:
                        NowPlayingView(
                            player: appController.player,
                            appController: appController
                        )
                    case .library:
                        LibraryView(appController: appController)
                    case .settings:
                        SettingsView(appController: appController)
                    case nil:
                        NowPlayingView(
                            player: appController.player,
                            appController: appController
                        )
                        }

                        PointerGlowLayer(model: pointerEffects)
                    }
                }
                .toolbar(removing: .sidebarToggle)
                .toolbar {
                    ToolbarItem(placement: .navigation) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.22)) {
                                columnVisibility = columnVisibility == .detailOnly ? .all : .detailOnly
                            }
                        } label: {
                            Image(systemName: "sidebar.left")
                        }
                        .buttonStyle(.plain)
                        .help(columnVisibility == .detailOnly ? "Show Sidebar" : "Hide Sidebar")
                        .accessibilityLabel(columnVisibility == .detailOnly ? "Show Sidebar" : "Hide Sidebar")
                    }
                }
            } else {
                ProgressView("Loading…")
            }
                }
            }
            .animation(.easeInOut(duration: 0.22), value: appController.isEnhancedAnimationEnabled)
        }
        .onAppear {
            AudioDiagnosticsProbe.shared.start(player: appController.player)
            AudioDiagnosticsProbe.shared.recordUIState(
                animationEnabled: appController.isEnhancedAnimationEnabled,
                section: String(describing: sidebarSelection ?? .nowPlaying)
            )
        }
        .onChange(of: appController.isEnhancedAnimationEnabled) { _, enabled in
            AudioDiagnosticsProbe.shared.recordUIState(
                animationEnabled: enabled,
                section: String(describing: sidebarSelection ?? .nowPlaying)
            )
        }
        .onChange(of: sidebarSelection) { oldSelection, newSelection in
            AudioDiagnosticsProbe.shared.recordUIState(
                animationEnabled: appController.isEnhancedAnimationEnabled,
                section: String(describing: newSelection ?? .nowPlaying)
            )
            if newSelection == .nowPlaying,
               handledExternalOpenGeneration == appController.externalOpenGeneration,
               appController.externalOpenGeneration > 0 {
                persistSidebarSelection(.nowPlaying)
                handledExternalOpenGeneration = 0
                return
            }

            if oldSelection == .settings,
               newSelection != .settings,
               appController.hasUnsavedSettingsChanges {
                pendingSidebarSelection = newSelection
                sidebarSelection = .settings

                DispatchQueue.main.async {
                    showingUnsavedChangesAlert = true
                }

                return
            }

            persistSidebarSelection(newSelection)
        }
        .task(id: appController.externalOpenGeneration) {
            guard appController.externalOpenGeneration > 0 else {
                return
            }

            await Task.yield()

            guard appController.externalOpenGeneration > handledExternalOpenGeneration else {
                return
            }

            handledExternalOpenGeneration = appController.externalOpenGeneration
            sidebarSelection = .nowPlaying
        }
        .overlay {
            if showingUnsavedChangesAlert {
                ZStack {
                    Color.black.opacity(0.42)
                        .ignoresSafeArea()
                        .onTapGesture { pendingSidebarSelection = nil; showingUnsavedChangesAlert = false }
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 9) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(Color.orange)
                            GlowText("Unsaved Changes")
                                .font(.headline)
                        }
                        GlowText("You have unsaved changes. Do you want to leave without saving?")
                            .foregroundStyle(.white.opacity(0.88))
                        HStack {
                            Spacer()
                            Button("Cancel") {
                                pendingSidebarSelection = nil
                                showingUnsavedChangesAlert = false
                            }
                            .buttonStyle(.bordered)
                            Button("Leave", role: .destructive) {
                                let selection = pendingSidebarSelection
                                pendingSidebarSelection = nil
                                showingUnsavedChangesAlert = false
                                appController.setSettingsHasUnsavedChanges(false)
                                if let selection { sidebarSelection = selection }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.red)
                        }
                    }
                    .padding(20)
                    .frame(width: 390)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.white.opacity(0.26), lineWidth: 0.9))
                    .shadow(color: .black.opacity(0.35), radius: 24, y: 12)
                    .shadow(color: Color(rgbHex: appController.settings.animationGlowColorHex).opacity(0.24), radius: 12)
                    .transition(.scale(scale: 0.94).combined(with: .opacity))
                }
                .zIndex(100)
            }
        }
        .preferredColorScheme(appController.isEnhancedAnimationEnabled ? .dark : nil)
        .tint(appController.isEnhancedAnimationEnabled
            ? Color(rgbHex: appController.settings.animationThemeColorHex)
            : nil)
        .frame(minWidth: 900, minHeight: 600)
    }
}
