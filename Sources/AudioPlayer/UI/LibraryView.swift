import SwiftUI
import AppKit

struct LibraryView: View {

    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle
    private let dialogManager: DialogManager
    @State private var presentation: LibraryPresentationState






    @MainActor
    init(appController: AppController, dialogManager: DialogManager) {
        self.dialogManager = dialogManager
        let selectedSource: LibrarySource
        switch appController.persistence.appState.librarySource {
        case "selectedFolder":
            selectedSource = .selectedFolder
        case "browser":
            selectedSource = .browser
        case "history":
            selectedSource = .history
        default:
            selectedSource = .history
        }
        _presentation = State(
            initialValue: LibraryPresentationState(selectedSource: selectedSource)
        )
    }

    private var availabilityPresenter: LibraryAvailabilityPresenter {
        LibraryAvailabilityPresenter(
            appController: appController,
            dialogManager: dialogManager,
            presentation: presentation,
            visualStyle: visualStyle
        )
    }

    private var fileActions: LibraryFileActionsCoordinator {
        LibraryFileActionsCoordinator(
            appController: appController,
            presentation: presentation,
            dialogManager: dialogManager,
            visualStyle: visualStyle
        )
    }

    private var historyActions: LibraryHistoryActionsCoordinator {
        LibraryHistoryActionsCoordinator(
            appController: appController,
            presentation: presentation,
            dialogManager: dialogManager,
            visualStyle: visualStyle
        )
    }

    private var trackContextMenus: LibraryTrackContextMenuFactory {
        LibraryTrackContextMenuFactory(appController: appController)
    }

    var body: some View {
        configuredLayout
    }

    private var configuredLayout: some View {
        mainLayout
            .navigationTitle("Library")
            .tint(visualStyle.usesEnhancedAppearance ? Color.white : nil)
            .onAppear {
                availabilityPresenter.presentPendingFolderStatus()
                availabilityPresenter.presentPendingBrowserStatus()
                if appController.settings.quickSearchEnabled {
                    presentation.quickSearchController.start()
                }
            }
            .onDisappear {
                presentation.quickSearchController.stop()
                presentation.quickSearchTargetID = nil
            }
            .onChange(of: presentation.selectedSource) { _, newSource in
                presentation.quickSearchController.clear()
                presentation.quickSearchTargetID = nil
                persistLibrarySource(newSource)
            }
            .onChange(of: presentation.quickSearchController.buffer) { _, newBuffer in
                LibraryQuickSearchCoordinator.perform(
                    query: newBuffer,
                    source: presentation.selectedSource,
                    appController: appController,
                    presentation: presentation
                )
            }
            .onChange(of: appController.selectedFolder.folderWasNotFound) { _, isMissing in
                if isMissing { availabilityPresenter.presentMissingSelectedFolderDialog() }
            }
            .onChange(of: appController.selectedFolder.folderTemporarilyUnavailable) { _, isUnavailable in
                if isUnavailable { availabilityPresenter.presentTemporaryFolderUnavailableDialog() }
            }
            .onChange(of: appController.browser.availability) { _, availability in
                availabilityPresenter.handleBrowserAvailability(availability)
            }
            .onChange(of: appController.browser.fileURL) { _, fileURL in
                if fileURL != nil {
                    availabilityPresenter.handleBrowserAvailability(appController.browser.availability)
                }
            }
            .alert(
                "Unable to Select File",
                isPresented: Binding(
                    get: { presentation.specificFileErrorMessage != nil },
                    set: { isPresented in
                        if !isPresented { presentation.specificFileErrorMessage = nil }
                    }
                )
            ) {
                Button("OK") { presentation.specificFileErrorMessage = nil }
            } message: {
                GlowText(presentation.specificFileErrorMessage ?? "The selected file could not be loaded.")
            }
    }

    private var mainLayout: some View {
        VStack(spacing: 0) {
            sourcePicker
            Divider()
            sectionContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var sourcePicker: some View {
        if visualStyle.usesEnhancedAppearance {
            JellyRadioBar(
                options: [
                    JellyRadioOption(value: LibrarySource.history, title: "History"),
                    JellyRadioOption(value: LibrarySource.selectedFolder, title: "Selected Folder"),
                    JellyRadioOption(value: LibrarySource.browser, title: "Specific File")
                ],
                selection: presentation.selectedSource,
                isEnabled: visualStyle.effects.liquidGlassEnabled
            ) { source in
                presentation.selectedSource = source
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
        } else {
            NativeSectionSelector(
                options: [
                    NativeSectionOption(value: LibrarySource.history, title: "History"),
                    NativeSectionOption(value: LibrarySource.selectedFolder, title: "Selected Folder"),
                    NativeSectionOption(value: LibrarySource.browser, title: "Specific File")
                ],
                selection: presentation.selectedSource
            ) { source in
                presentation.selectedSource = source
            }
        }
    }

    @ViewBuilder
    private var sectionContent: some View {
        switch presentation.selectedSource {
        case .history:
            HistorySectionView(
                presentation: presentation,
                onRefresh: historyActions.refreshHistory,
                onPlay: historyActions.playHistoryRecord,
                onRemoveFromHistory: historyActions.removeHistoryRecord,
                contextMenuBuilder: trackContextMenus.trackContextMenu
            )
        case .selectedFolder:
            SelectedFolderSectionView(
                presentation: presentation,
                onChooseFolder: fileActions.chooseFolder,
                onSelectRecentFolder: fileActions.selectRecentFolder,
                onRefresh: fileActions.refreshLibrary,
                makeContextMenu: trackContextMenus.trackContextMenu
            )
        case .browser:
            SpecificFileSectionView(
                presentation: presentation,
                onChooseFile: fileActions.chooseFile,
                makeContextMenu: trackContextMenus.trackContextMenu
            )
        }
    }

    private func persistLibrarySource(
        _ source: LibrarySource
    ) {
        let librarySource: String

        switch source {
        case .history:
            librarySource = "history"

        case .selectedFolder:
            librarySource = "selectedFolder"

        case .browser:
            librarySource = "browser"
        }

        var appState = appController.persistence.appState
        appState.librarySource = librarySource
        appController.persistence.reportApp(appState)
    }

    // MARK: - History

    // MARK: - Selected Folder

    // MARK: - Browser


}
