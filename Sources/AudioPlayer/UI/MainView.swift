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
    @State private var dialogManager = DialogManager()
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

    private var visualStyle: VisualStyleContext {
        VisualStyleContext.legacy(
            enableAnimation: appController.isEnhancedAnimationEnabled,
            themeColorHex: appController.settings.animationThemeColorHex,
            glowColorHex: appController.settings.animationGlowColorHex,
            spotlightColorHex: appController.settings.animationSpotlightColorHex,
            liquidGlassEnabled: appController.settings.enableLiquidGlass
        )
    }

    private func presentPlaybackError(_ message: String) {
        let visualMode: DialogVisualMode = visualStyle.usesEnhancedAppearance
            ? .animation
            : .standard

        dialogManager.present(
            DialogModel(
                title: "Unable to Play",
                message: message,
                actions: [
                    DialogAction("OK") {
                        appController.dismissPlaybackError()
                    }
                ],
                onDismiss: {
                    appController.dismissPlaybackError()
                }
            ),
            visualMode: visualMode
        )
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


    @ViewBuilder
    private var mainNavigation: some View {
        if visualStyle.usesEnhancedAppearance {
            NavigationSplitView(columnVisibility: $columnVisibility) {
                enhancedSidebar
            } detail: {
                enhancedDetail
                    .toolbar(removing: .sidebarToggle)
            }
        } else {
            NavigationSplitView {
                nativeSidebar
            } detail: {
                selectedFeatureContent
            }
        }
    }

    private var nativeSidebar: some View {
        List(selection: $sidebarSelection) {
            Label("Now Playing", systemImage: "play.circle")
                .tag(SidebarSection.nowPlaying)
            Label("Library", systemImage: "music.note.list")
                .tag(SidebarSection.library)
            Label("Settings", systemImage: "gearshape")
                .tag(SidebarSection.settings)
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
            .background(RoundedRectangle(cornerRadius: 6).fill(Color.red))
            .padding(.horizontal, 8)
            .padding(.bottom, 8)
        }
        .navigationTitle("Audio Player")
    }

    private var enhancedSidebar: some View {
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
        .background(EnhancedPalette.sidebar(themeHex: visualStyle.theme.themeColorHex))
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
    }

    @ViewBuilder
    private var selectedFeatureContent: some View {
        switch sidebarSelection {
        case .nowPlaying, nil:
            NowPlayingView(player: appController.player, appController: appController)
        case .library:
            LibraryView(appController: appController, dialogManager: dialogManager)
        case .settings:
            SettingsView(appController: appController)
        }
    }

    private var enhancedDetail: some View {
        ZStack {
            EnhancedDetailSurface(themeHex: visualStyle.theme.themeColorHex)
                .zIndex(0)
            PointerGridLayer(
                isActive: appController.isVisualWorkAllowed && !appController.isVisualModeTransitioning,
                model: pointerEffects
            )
            selectedFeatureContent
            PointerGlowLayer(model: pointerEffects)
        }
    }

    var body: some View {
        GeometryReader { _ in
            ZStack {
                WindowBackgroundAppearanceBridge(
                    isEnhanced: visualStyle.usesEnhancedAppearance,
                    themeHex: visualStyle.theme.themeColorHex
                )
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

                if visualStyle.usesEnhancedAppearance {
                    EnhancedPalette.background(themeHex: visualStyle.theme.themeColorHex).ignoresSafeArea()
                }
                Group {
            if appController.isReady {
                mainNavigation
            } else {
                ProgressView("Loading…")
            }
                }
            }
            .disabled(appController.isVisualModeTransitioning)
        }
        .onAppear {
            if let message = appController.playbackErrorMessage {
                presentPlaybackError(message)
            }
        }
        .onChange(of: appController.playbackErrorMessage) { _, message in
            guard let message else { return }
            presentPlaybackError(message)
        }
        .onChange(of: visualStyle.usesEnhancedAppearance) { _, enabled in
        }
        .onChange(of: sidebarSelection) { oldSelection, newSelection in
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
                    let visualMode: DialogVisualMode = visualStyle.usesEnhancedAppearance
                        ? .animation
                        : .standard
                    dialogManager.present(
                        DialogModel(
                            title: "Unsaved Changes",
                            message: "You have unsaved changes. Do you want to leave without saving?",
                            actions: [
                                DialogAction("Cancel", role: .cancel) {
                                    pendingSidebarSelection = nil
                                },
                                DialogAction("Leave", role: .destructive) {
                                    let selection = pendingSidebarSelection
                                    pendingSidebarSelection = nil
                                    appController.setSettingsHasUnsavedChanges(false)
                                    if let selection {
                                        sidebarSelection = selection
                                    }
                                }
                            ],
                            dismissOnBackdrop: true,
                            onDismiss: {
                                pendingSidebarSelection = nil
                            }
                        ),
                        visualMode: visualMode
                    )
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
            DialogHost(
                manager: dialogManager,
                animationGlowColor: Color(rgbHex: visualStyle.theme.glowColorHex)
            )
            .disabled(appController.isVisualModeTransitioning)
        }
        .overlay {
            Color.black
                .opacity(appController.isVisualModeTransitionCoverVisible ? 1 : 0)
                .ignoresSafeArea()
                .allowsHitTesting(appController.isVisualModeTransitioning)
                .accessibilityHidden(true)
                .animation(
                    appController.isVisualModeTransitionCoverVisible
                        ? .linear(duration: 0.25)
                        : .linear(duration: 0.5),
                    value: appController.isVisualModeTransitionCoverVisible
                )
        }
        .preferredColorScheme(visualStyle.usesEnhancedAppearance ? .dark : nil)
        .tint(visualStyle.usesEnhancedAppearance
            ? Color(rgbHex: visualStyle.theme.themeColorHex)
            : nil)
        .frame(minWidth: 900, minHeight: 600)
        .environment(
            \.visualStyleContext,
            visualStyle
        )
    }
}
