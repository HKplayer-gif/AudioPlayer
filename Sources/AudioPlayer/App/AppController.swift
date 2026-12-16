import Foundation
import AppKit
import Observation

@MainActor
@Observable
final class AppController {
    let persistence: PersistenceCoordinator

    let settingsStore: SettingsStore
    private(set) var settings: SettingsState

    /// Single gate for all optional, enhanced visual effects. Existing native UI animations are unaffected.
    var isEnhancedAnimationEnabled: Bool { settings.enableAnimation }

    private(set) var hasUnsavedSettingsChanges = false
    private(set) var isVisualModeTransitioning = false
    private(set) var isVisualModeTransitionCoverVisible = false
    private(set) var settingsSaveErrorMessage: String?

    let selectedFolder: SelectedFolder
    let library: Library
    let player: Player
    let pitchCycles: PitchCyclesStore
    let history: History
    let playlists: PlaylistStore
    let keybindManager: KeybindManager
    let nowPlayingController: NowPlayingController
    let screenEffectController: ScreenEffectController
    private let animationHotKeyManager = AnimationHotKeyManager()
    private let bpmKeyAnalysisService = BPMKeyAnalysisService()

    private(set) var bpmKeyAnalysisResult: BPMKeyAnalysisResult?
    private(set) var bpmKeyAnalysisStatus: BPMKeyAnalysisStatus = .idle
    private var bpmKeyAnalysisTask: Task<Void, Never>?
    private var bpmKeyAnalysisURL: URL?

    private(set) var playbackQueue: PlaybackQueue?
    private(set) var playbackQueueCurrentIndex: Int?
    private(set) var currentPlaylistItemID: UUID?
    private(set) var currentPlaylistID: UUID?
    private(set) var playbackMode: PlaybackMode = .single
    private(set) var playbackErrorMessage: String?
    private var playbackMonitorTask: Task<Void, Never>?
    private var playbackGapTask: Task<Void, Never>?
    private var hasShutdown = false

    let browser: Browser

    private(set) var isReady = false
    private(set) var isApplicationActive = true
    private(set) var isWindowVisible = true
    var isVisualWorkAllowed: Bool { isApplicationActive && isWindowVisible }
    private(set) var playbackUIRefreshToken = 0
    private(set) var accessibilityPermissionRefreshToken = 0
    private var pendingExternalFileURL: URL?
    private(set) var externalOpenGeneration = 0

    init() {
        persistence = PersistenceCoordinator()

        settingsStore = SettingsStore()
        let loadedSettings =
            settingsStore.loadUserSettings()
            ?? settingsStore.loadDefaultSettings()

        settings = loadedSettings

        selectedFolder = SelectedFolder()
        library = Library()
        player = Player()
        pitchCycles = PitchCyclesStore()
        history = History(
            maximumCount: loadedSettings.historyCapacity
        )
        playlists = PlaylistStore()
        keybindManager = KeybindManager(
            settings: loadedSettings
        )
        nowPlayingController = NowPlayingController()
        screenEffectController = ScreenEffectController(settings: loadedSettings)
        browser = Browser()

        animationHotKeyManager.onPressed = { [weak self] in
            self?.toggleAnimationFromHotKey()
        }
        updateAnimationHotKeyRegistration(for: loadedSettings)

        screenEffectController.onToggleRequested = { [weak self] in
            self?.toggleScreenEffectFromHotKey()
        }
        screenEffectController.setPlaybackPositionProvider { [weak self] in
            guard let self else {
                return (nil, false)
            }

            let isPlaying = self.player.playbackState == .playing
            let position = isPlaying
                ? self.player.currentPlaybackPosition(
                    shouldAutoSave: false,
                    detectPlaybackEnd: false
                )
                : nil
            return (position, isPlaying)
        }

        nowPlayingController.onPlay = { [weak self] in
            guard let self, !self.isVisualModeTransitioning else {
                return
            }
            if self.player.playbackState == .stopped {
                try? self.player.continuePlayback()
            } else {
                self.player.resume()
            }
        }

        nowPlayingController.onPause = { [weak self] in
            guard let self, !self.isVisualModeTransitioning else {
                return
            }
            self.player.pause()
        }

        nowPlayingController.onTogglePlayPause = { [weak self] in
            guard let self, !self.isVisualModeTransitioning else {
                return
            }
            self.player.togglePlayPause()
        }

        nowPlayingController.onPreviousTrack = { [weak self] in
            guard let self, !self.isVisualModeTransitioning else {
                return
            }
            self.handlePreviousTrackCommand()
        }

        nowPlayingController.onNextTrack = { [weak self] in
            guard let self, !self.isVisualModeTransitioning else {
                return
            }
            self.next()
        }

        nowPlayingController.onChangePlaybackPosition = { [weak self] position in
            guard let self,
                  !self.isVisualModeTransitioning,
                  self.player.currentTrackURL != nil,
                  position.isFinite else {
                return
            }

            self.seek(to: position)
        }

        AudioPlayerAppDelegate.externalFileOpenHandler = { [weak self] urls in
            guard let self else {
                return
            }

            for url in urls {
                self.handleExternalFileOpen(url)
            }
        }

        let pendingExternalFileURLs =
            AudioPlayerAppDelegate.pendingExternalFileURLs
        AudioPlayerAppDelegate.pendingExternalFileURLs.removeAll()
        pendingExternalFileURL = pendingExternalFileURLs.first
        player.playbackProcessingMode = settings.playbackProcessingMode
        player.audioProcessingAlgorithm = settings.audioProcessingAlgorithm
        player.speedFixEnabled = settings.speedFixEnabled
        player.progressSaveMode = settings.progressSaveMode

        player.onPersistentStateChange = { [weak self] playerState in
            self?.persistence.reportPlayer(playerState)
        }
        player.onPlaybackRateChange = { [weak self] in
            self?.updateNowPlayingInfo()
        }
        player.onPlaybackStateChange = { [weak self] playbackState in
            guard let self, !self.hasShutdown else {
                return
            }

            self.updateNowPlayingInfo()
            self.updateBPMKeyAnalysisForCurrentTrack()

            switch playbackState {
            case .playing:
                self.cancelPendingPlaybackGap()
                self.startPlaybackMonitor()
            case .paused, .stopped:
                self.stopPlaybackMonitor()
            }
        }

        player.onPlaybackFailed = { [weak self] url, error in
            guard let self else { return }
            self.playbackErrorMessage = "\(url.lastPathComponent): \(error.localizedDescription)"
        }

        player.onPlaybackEnded = { [weak self] in
            guard let self else {
                return
            }

            self.playbackGapTask?.cancel()
            let gap = self.settings.trackGap

            guard gap != .none else {
                self.advanceAfterPlaybackGap()
                return
            }

            self.playbackGapTask = Task { @MainActor [weak self] in
                let nanoseconds = UInt64(gap.rawValue * 1_000_000_000)
                do {
                    try await Task.sleep(nanoseconds: nanoseconds)
                } catch {
                    return
                }

                guard let self, !Task.isCancelled else {
                    return
                }

                self.playbackGapTask = nil
                self.advanceAfterPlaybackGap()
            }
        }

        keybindManager.onAction = { [weak self] action in
            guard let self, !self.isVisualModeTransitioning else {
                return
            }

            switch action {
            case .previousTrack:
                self.handlePreviousTrackCommand()

            case .playPause:
                self.player.togglePlayPause()

            case .nextTrack:
                self.next()

            case .seekBackward:
                self.seek(to: self.player.currentPlaybackPosition - self.settings.seekStep.seconds)

            case .seekForward:
                self.seek(to: self.player.currentPlaybackPosition + self.settings.seekStep.seconds)

            case .mouseSideButtonDown:
                let succeeded: Bool

                switch self.settings.mouseSideButtonAction {
                case .track:
                    self.previous()
                    return

                case .pitch:
                    guard !self.isPitchCyclesPlaybackActive else {
                        return
                    }

                    succeeded = self.player.adjustPitch(
                        direction: .down,
                        accuracy: self.settings.pitchAdjustmentAccuracy
                    )

                case .speed:
                    succeeded = self.player.adjustSpeed(
                        direction: .down,
                        step: self.settings.speedAdjustmentStep
                    )

                case .volume:
                    succeeded = self.player.adjustVolume(
                        direction: .down,
                        step: self.settings.volumeAdjustmentStep
                    )
                }

                if succeeded {
                } else {
                    NSSound.beep()
                }

            case .mouseSideButtonUp:
                let succeeded: Bool

                switch self.settings.mouseSideButtonAction {
                case .track:
                    self.next()
                    return

                case .pitch:
                    guard !self.isPitchCyclesPlaybackActive else {
                        return
                    }

                    succeeded = self.player.adjustPitch(
                        direction: .up,
                        accuracy: self.settings.pitchAdjustmentAccuracy
                    )

                case .speed:
                    succeeded = self.player.adjustSpeed(
                        direction: .up,
                        step: self.settings.speedAdjustmentStep
                    )

                case .volume:
                    succeeded = self.player.adjustVolume(
                        direction: .up,
                        step: self.settings.volumeAdjustmentStep
                    )
                }

                if succeeded {
                } else {
                    NSSound.beep()
                }
            }
        }

        keybindManager.startMonitoring()

        // Restore the saved media session synchronously during AppController
        // construction, before the window is presented or asynchronous library
        // initialization can yield. MPRemoteCommandCenter targets are already
        // installed by NowPlayingController.init(); publishing this snapshot
        // here gives macOS an Audio Player Now Playing session immediately.
        if pendingExternalFileURL == nil,
           let currentTrackURL = persistence.playerState.currentTrackURL {
            do {
                try player.restoreCurrentTrack(
                    currentTrackURL,
                    playbackProgress: TimeInterval(
                        persistence.playerState.playbackProgress ?? 0
                    )
                )
            } catch {
                NSLog("AudioPlayer: Could not restore the saved Now Playing track during startup: %@", error.localizedDescription)
            }
        }
        updateNowPlayingInfo()

        Task { @MainActor in
            await initialize()
        }
    }

    var isPitchCyclesPlaybackActive: Bool {
        pitchCycles.isEnabled
            && (playbackMode == .repeatOne || playbackMode == .repeatList)
    }

    private var pitchCyclePlaybackContext: PitchCyclePlaybackContext {
        PitchCyclePlaybackContext(
            isEnabled: { [weak self] in
                self?.pitchCycles.isEnabled == true
            },
            currentEffectivePitch: { [weak self] in
                self?.pitchCycles.currentEffectivePitch
            },
            advance: { [weak self] in
                self?.pitchCycles.nextCycle()
            }
        )
    }

    private func startPlaybackMonitor() {
        guard isVisualWorkAllowed,
              playbackMonitorTask == nil else {
            return
        }

        playbackMonitorTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self,
                      self.isVisualWorkAllowed else {
                    return
                }

                _ = self.player.currentPlaybackPosition(
                    shouldAutoSave: true
                )
                self.playbackUIRefreshToken &+= 1

                try? await Task.sleep(
                    for: .milliseconds(100)
                )
            }
        }
    }

    private func stopPlaybackMonitor() {
        playbackMonitorTask?.cancel()
        playbackMonitorTask = nil
    }

    private func updateNowPlayingInfo() {
        let position = player.currentPlaybackPosition(
            shouldAutoSave: false,
            detectPlaybackEnd: false
        ) ?? player.currentPlaybackPosition

        let playbackRate: Double
        if player.playbackState == .playing {
            playbackRate = player.playbackProcessingMode == .native
                ? 1.0
                : min(max(player.speed, 0.1), 3.0)
        } else {
            playbackRate = 0.0
        }

        nowPlayingController.update(
            playbackState: player.playbackState,
            currentTrackURL: player.currentTrackURL,
            currentTrackDuration: player.currentTrackDuration,
            playbackPosition: position,
            playbackRate: playbackRate,
            playbackControlEnabled: settings.quickKeysEnabled && settings.quickPlayPauseEnabled,
            trackNavigationEnabled: settings.quickKeysEnabled && settings.quickTrackNavigationEnabled
        )
    }

    func seek(to position: TimeInterval) {
        player.seek(to: position)
        updateNowPlayingInfo()
    }

    func setSettingsHasUnsavedChanges(_ value: Bool) {
        hasUnsavedSettingsChanges = value
    }

    func handleMainWindowVisibilityChanged(_ isVisible: Bool) {
        guard isWindowVisible != isVisible else { return }
        isWindowVisible = isVisible

        if isVisible {
            playbackUIRefreshToken &+= 1
            if isApplicationActive && player.playbackState == .playing {
                startPlaybackMonitor()
            }
        } else {
            stopPlaybackMonitor()
        }
    }

    func handleApplicationDidBecomeActive() {
        isApplicationActive = true
        keybindManager.setApplicationActive(true)

        _ = player.currentPlaybackPosition(
            shouldAutoSave: true
        )

        playbackUIRefreshToken &+= 1
        refreshAccessibilityPermissionStatus()
        updateBPMKeyAnalysisForCurrentTrack()

        if player.playbackState == .playing {
            startPlaybackMonitor()
        }
    }

    func handleApplicationWillResignActive() {
        _ = player.currentPlaybackPosition(
            shouldAutoSave: true
        )

        isApplicationActive = false
        keybindManager.setApplicationActive(false)
        stopPlaybackMonitor()
    }

    func refreshAccessibilityPermissionStatus() {
        _ = keybindManager.refreshAccessibilityPermission()
        accessibilityPermissionRefreshToken &+= 1
    }

    func saveSettings(_ settings: SettingsState) {
        guard !isVisualModeTransitioning else { return }

        var normalizedSettings = settings
        if !normalizedSettings.bpmKeyEnabled {
            normalizedSettings.screenEffectEnabled = false
        }

        let previousSettings = self.settings
        guard previousSettings.enableAnimation != normalizedSettings.enableAnimation else {
            applySettings(normalizedSettings, previousSettings: previousSettings)
            return
        }

        beginVisualModeTransition {
            self.applySettings(normalizedSettings, previousSettings: previousSettings)
        }
    }

    private func beginVisualModeTransition(apply: @escaping @MainActor () -> Void) {
        guard !isVisualModeTransitioning else { return }
        isVisualModeTransitioning = true

        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isVisualModeTransitionCoverVisible = true
            try? await Task.sleep(nanoseconds: 250_000_000)

            // Apply the new mode only after the black cover has completed its fade-in.
            apply()
            // Give SwiftUI one display frame to commit the new hierarchy while
            // the cover is still fully opaque, before starting the fade-out.
            try? await Task.sleep(nanoseconds: 16_000_000)

            self.isVisualModeTransitionCoverVisible = false
            try? await Task.sleep(nanoseconds: 500_000_000)
            self.isVisualModeTransitioning = false
        }
    }

    private func applySettings(_ normalizedSettings: SettingsState, previousSettings: SettingsState) {
        do {
            try settingsStore.saveUserSettings(normalizedSettings)
            self.settings = normalizedSettings
            self.hasUnsavedSettingsChanges = false
            self.settingsSaveErrorMessage = nil
            self.keybindManager.updateSettings(normalizedSettings)
            self.updateAnimationHotKeyRegistration(for: normalizedSettings)
            self.screenEffectController.updateSettings(normalizedSettings)
            self.updateNowPlayingInfo()
            // Apply the selected algorithm and Speed Fix flag before changing
            // Native/Processed mode, so the mode transition activates only the
            // final intended playback route.
            self.player.audioProcessingAlgorithm =
                normalizedSettings.audioProcessingAlgorithm
            self.player.speedFixEnabled = normalizedSettings.speedFixEnabled
            self.player.playbackProcessingMode =
                normalizedSettings.playbackProcessingMode
            self.player.progressSaveMode = normalizedSettings.progressSaveMode
            self.history.setMaximumCount(normalizedSettings.historyCapacity)

            if normalizedSettings.progressSaveMode == .never {
                self.player.clearPersistedPlaybackProgress()
            }

            if previousSettings.bpmKeyEnabled != normalizedSettings.bpmKeyEnabled {
                updateBPMKeyAnalysisForCurrentTrack(force: true)
            } else if normalizedSettings.bpmKeyEnabled {
                updateBPMKeyAnalysisForCurrentTrack()
            }
        } catch {
            self.settingsSaveErrorMessage = "Audio Player couldn't save your settings. Your changes have not been applied.\n\nDetails: \(error.localizedDescription)"
        }
    }

    func dismissSettingsSaveError() {
        settingsSaveErrorMessage = nil
    }

    private func updateBPMKeyAnalysisForCurrentTrack(force: Bool = false) {
        guard settings.bpmKeyEnabled,
              let trackURL = player.currentTrackURL else {
            bpmKeyAnalysisTask?.cancel()
            bpmKeyAnalysisTask = nil
            bpmKeyAnalysisURL = nil
            bpmKeyAnalysisResult = nil
            bpmKeyAnalysisStatus = .idle
            screenEffectController.updateAnalysis(
                result: nil,
                status: .idle
            )
            return
        }

        if !force,
           bpmKeyAnalysisURL == trackURL {
            switch bpmKeyAnalysisStatus {
            case .analyzing, .ready, .failed:
                return
            case .idle:
                break
            }
        }

        bpmKeyAnalysisTask?.cancel()
        bpmKeyAnalysisURL = trackURL
        bpmKeyAnalysisResult = nil
        bpmKeyAnalysisStatus = .analyzing
        screenEffectController.updateAnalysis(
            result: nil,
            status: .analyzing
        )

        bpmKeyAnalysisTask = Task { @MainActor [weak self] in
            guard let self else { return }

            do {
                let result = try await self.bpmKeyAnalysisService.analyze(
                    fileURL: trackURL
                )

                guard !Task.isCancelled,
                      self.settings.bpmKeyEnabled,
                      self.player.currentTrackURL == trackURL else {
                    return
                }

                self.bpmKeyAnalysisResult = result
                self.bpmKeyAnalysisStatus = .ready
                self.screenEffectController.updateAnalysis(
                    result: result,
                    status: .ready
                )
                self.bpmKeyAnalysisTask = nil
            } catch {
                guard !Task.isCancelled,
                      self.settings.bpmKeyEnabled,
                      self.player.currentTrackURL == trackURL else {
                    return
                }

                self.bpmKeyAnalysisStatus = .failed(
                    error.localizedDescription
                )
                self.screenEffectController.updateAnalysis(
                    result: nil,
                    status: self.bpmKeyAnalysisStatus
                )
                self.bpmKeyAnalysisTask = nil
            }
        }
    }


    private func updateAnimationHotKeyRegistration(for settings: SettingsState) {
        let conflictsWithScreenEffect =
            settings.animationTriggerKeyCode == settings.screenEffectTriggerKeyCode
            && settings.animationTriggerShift == settings.screenEffectTriggerShift

        guard !conflictsWithScreenEffect else {
            animationHotKeyManager.unregister()
            NSLog("AudioPlayer Animation HotKey: shortcut conflicts with Screen Effect; registration skipped.")
            return
        }

        let registered = animationHotKeyManager.register(
            keyCode: settings.animationTriggerKeyCode,
            shift: settings.animationTriggerShift
        )
        if !registered {
            NSLog("AudioPlayer Animation HotKey: Carbon registration failed.")
        }
    }

    func toggleAnimationFromHotKey() {
        guard !isVisualModeTransitioning else { return }
        var updatedSettings = settings
        updatedSettings.enableAnimation.toggle()
        saveSettings(updatedSettings)
    }

    func toggleScreenEffectFromHotKey() {
        guard !isVisualModeTransitioning, settings.bpmKeyEnabled else { return }

        var updatedSettings = settings
        updatedSettings.screenEffectEnabled.toggle()

        do {
            try settingsStore.saveUserSettings(updatedSettings)
            settings = updatedSettings
            keybindManager.updateSettings(updatedSettings)
            screenEffectController.updateSettings(updatedSettings)
        } catch {

        }
    }

    func shutdown() {
        guard !hasShutdown else { return }
        hasShutdown = true

        bpmKeyAnalysisTask?.cancel()
        bpmKeyAnalysisTask = nil
        stopPlaybackMonitor()
        cancelPendingPlaybackGap()

        player.shutdown()
        keybindManager.shutdown()
        screenEffectController.shutdown()
        animationHotKeyManager.shutdown()
        nowPlayingController.shutdown()
    }

    func deleteAllUserData() {
        bpmKeyAnalysisTask?.cancel()
        bpmKeyAnalysisTask = nil
        bpmKeyAnalysisURL = nil
        bpmKeyAnalysisResult = nil
        bpmKeyAnalysisStatus = .idle

        player.stop()
        playbackQueue = nil
        currentPlaylistItemID = nil
        currentPlaylistID = nil
        playbackMode = .single
        playbackErrorMessage = nil

        library.clear()
        browser.clear()
        history.clear()
        playlists.deleteAll()
        selectedFolder.clearSelection()
        selectedFolder.history.clearAll()
        pitchCycles.resetToDefault()

        settings = settingsStore.loadDefaultSettings()
        hasUnsavedSettingsChanges = false
        keybindManager.updateSettings(settings)
        updateAnimationHotKeyRegistration(for: settings)
        screenEffectController.updateSettings(settings)
        screenEffectController.updateAnalysis(
            result: nil,
            status: .idle
        )
        player.playbackProcessingMode = settings.playbackProcessingMode
        player.audioProcessingAlgorithm = settings.audioProcessingAlgorithm
        player.speedFixEnabled = settings.speedFixEnabled
        player.progressSaveMode = settings.progressSaveMode
        history.setMaximumCount(settings.historyCapacity)
        player.resetToDefault()

        persistence.clearQueueResume()
        persistence.resetToDefault()

        do {
            try StateStore.deleteAllUserData()
        } catch {

        }
    }

    private func attachQueuePersistence(
        _ queue: PlaybackQueue
    ) {
        playbackQueueCurrentIndex = queue.currentIndex

        queue.onStateChange = { [weak self, weak queue] in
            guard let self, let queue else {
                return
            }

            self.playbackQueueCurrentIndex = queue.currentIndex

            if queue.source == .playlist,
               let playlistID = self.currentPlaylistID,
               let playlist = self.playlists.playlist(with: playlistID),
               playlist.items.indices.contains(queue.currentIndex) {
                self.currentPlaylistItemID =
                    playlist.items[queue.currentIndex].id
            } else {
                self.currentPlaylistItemID = nil
                self.currentPlaylistID = nil
            }

            self.persistence.saveQueueResume(
                queue.resumeSnapshot
            )
        }
    }

    private func handleDirectSelectionFailure(
        _ error: Error,
        source: QueueSource,
        url: URL
    ) {

        player.stop()
        playbackQueue = nil
        currentPlaylistItemID = nil
        currentPlaylistID = nil
        persistence.clearQueueResume()

        if let failure = error as? PlaybackFailure {
            switch failure {
            case .fileUnavailable:
                switch source {
                case .library:
                    library.remove(url)

                case .history:
                    history.remove(url)

                case .singleFile:
                    browser.clear()

                case .playlist:
                    break
                }

            case .playbackFailed(_, let underlyingError):
                playbackErrorMessage =
                    underlyingError.localizedDescription
            }

            return
        }

        playbackErrorMessage = error.localizedDescription
    }

    func dismissPlaybackError() {
        playbackErrorMessage = nil
    }

    private func restoreQueueResume() {
        guard let snapshot = persistence.loadQueueResume() else {
            return
        }

        // PlayerState owns the actual restored track and its saved progress.
        // The queue snapshot may have been written separately before a crash.
        guard let restoredTrackURL = player.currentTrackURL,
              let restoredIndex = snapshot.urls.firstIndex(where: {
                  $0.standardizedFileURL == restoredTrackURL.standardizedFileURL
              }) else {
            persistence.clearQueueResume()
            return
        }

        var reconciledSnapshot = snapshot
        reconciledSnapshot.currentIndex = restoredIndex
        reconciledSnapshot.currentURL = snapshot.urls[restoredIndex]

        guard let queue = PlaybackQueue(
            player: player,
            snapshot: reconciledSnapshot,
            pitchCycleContext: pitchCyclePlaybackContext
        ) else {
            persistence.clearQueueResume()
            return
        }

        queue.playbackMode = playbackMode
        attachQueuePersistence(queue)
        playbackQueue = queue
        persistence.saveQueueResume(queue.resumeSnapshot)
    }

    func handleExternalFileOpen(_ url: URL) {
        pendingExternalFileURL = url
        processPendingExternalFileOpenIfReady()
    }

    private func processPendingExternalFileOpenIfReady() {
        guard isReady,
              let url = pendingExternalFileURL else {
            return
        }

        pendingExternalFileURL = nil

        guard play(url) else {
            return
        }

        externalOpenGeneration += 1
    }

    private func initialize() async {


        switch persistence.appState.librarySortOrder {
        case "nameDescending":
            library.sortOrder = .nameDescending
        default:
            library.sortOrder = .nameAscending
        }

        switch persistence.appState.historySortOrder {
        case "nameDescending":
            history.sortOrder = .nameDescending
        case "lastPlayedAscending":
            history.sortOrder = .lastPlayedAscending
        case "lastPlayedDescending":
            history.sortOrder = .lastPlayedDescending
        default:
            history.sortOrder = .nameAscending
        }

        switch persistence.appState.playbackMode {
        case "repeatOne":
            playbackMode = .repeatOne
        case "list":
            playbackMode = .list
        case "repeatList":
            playbackMode = .repeatList
        default:
            playbackMode = .single
        }

        player.restoreVolume(
            persistence.playerState.volume
        )

        player.restorePitch(
            persistence.playerState.pitch
        )

        player.restoreSpeed(
            persistence.playerState.speed
        )

        let hasExternalOpen = pendingExternalFileURL != nil

        if !hasExternalOpen,
           player.currentTrackURL == nil,
           let currentTrackURL = persistence.playerState.currentTrackURL {
            do {
                try player.restoreCurrentTrack(
                    currentTrackURL,
                    playbackProgress: TimeInterval(
                        persistence.playerState.playbackProgress ?? 0
                    )
                )
            } catch {
                NSLog("Audio Player: failed to restore saved track %@: %@", currentTrackURL.path, String(describing: error))
            }
        }

        if let folderURL = selectedFolder.folderURL {
            await library.refresh(from: folderURL)


        }

        if !hasExternalOpen {
            restoreQueueResume()
        }

        // Publish the restored track to macOS immediately. Without this first
        // Now Playing snapshot, hardware media keys can be routed to Music
        // even though Audio Player has already registered MPRemoteCommandCenter.
        updateNowPlayingInfo()
        isReady = true
        updateBPMKeyAnalysisForCurrentTrack()

        processPendingExternalFileOpenIfReady()


    }

    func play(_ track: Track) {
        currentPlaylistItemID = nil
        currentPlaylistID = nil

        pitchCycles.resetCycleForNewQueue()

        let urls = library.sortedTracks.map(\.filePath)

        guard let queue = PlaybackQueue(
            player: player,
            urls: urls,
            startingAt: track.filePath,
            source: .library,
            pitchCycleContext: pitchCyclePlaybackContext
        ) else {

            return
        }

        queue.playbackMode = playbackMode
        attachQueuePersistence(queue)
        playbackQueue = queue
        persistence.saveQueueResume(queue.resumeSnapshot)

        do {
            try queue.playCurrent(
                origin: .directSelection
            )

            if let currentURL = queue.currentURL {
                history.record(currentURL)
            }
        } catch {
            handleDirectSelectionFailure(
                error,
                source: .library,
                url: track.filePath
            )
        }
    }

    @discardableResult
    func play(_ url: URL) -> Bool {
        currentPlaylistItemID = nil
        currentPlaylistID = nil

        pitchCycles.resetCycleForNewQueue()

        guard let queue = PlaybackQueue(
            player: player,
            urls: [url],
            startingAt: url,
            source: .singleFile,
            pitchCycleContext: pitchCyclePlaybackContext
        ) else {

            return false
        }

        queue.playbackMode = playbackMode
        attachQueuePersistence(queue)
        playbackQueue = queue
        persistence.saveQueueResume(queue.resumeSnapshot)

        do {
            try queue.playCurrent(
                origin: .directSelection
            )

            if let currentURL = queue.currentURL {
                history.record(currentURL)
            }
        } catch {
            handleDirectSelectionFailure(
                error,
                source: .singleFile,
                url: url
            )
            return false
        }

        return true
    }

    @discardableResult
    func playHistory(_ url: URL) -> FileAvailability {
        currentPlaylistItemID = nil
        currentPlaylistID = nil

        let availability = history.validate(url)
        guard availability == .available else {
            return availability
        }

        pitchCycles.resetCycleForNewQueue()

        let urls = history.sortedRecords.map(\.url)

        guard let queue = PlaybackQueue(
            player: player,
            urls: urls,
            startingAt: url,
            source: .history,
            pitchCycleContext: pitchCyclePlaybackContext
        ) else {
            return .available
        }

        queue.playbackMode = playbackMode
        attachQueuePersistence(queue)
        playbackQueue = queue
        persistence.saveQueueResume(queue.resumeSnapshot)

        do {
            try queue.playCurrent(
                origin: .directSelection
            )

            if let currentURL = queue.currentURL {
                history.record(currentURL)
            }

            persistence.saveQueueResume(queue.resumeSnapshot)
        } catch {
            handleDirectSelectionFailure(
                error,
                source: .history,
                url: url
            )
        }

        return .available
    }

    func playPlaylistTrack(
        _ itemID: UUID,
        in playlistID: UUID
    ) {
        playlists.refresh(playlistID)

        guard let playlist = playlists.playlist(with: playlistID),
              let startingIndex = playlist.items.firstIndex(
                  where: { $0.id == itemID }
              )
        else {
            return
        }

        pitchCycles.resetCycleForNewQueue()

        let urls = playlist.items.map(\.url)

        guard let startingURL = urls.indices.contains(startingIndex)
                ? urls[startingIndex]
                : nil
        else {
            return
        }

        guard let queue = PlaybackQueue(
            player: player,
            urls: urls,
            startingAt: startingIndex,
            source: .playlist,
            pitchCycleContext: pitchCyclePlaybackContext
        ) else {

            return
        }

        currentPlaylistID = playlistID
        currentPlaylistItemID = itemID

        queue.playbackMode = playbackMode
        attachQueuePersistence(queue)
        playbackQueue = queue
        persistence.saveQueueResume(queue.resumeSnapshot)

        do {
            try queue.playCurrent(
                origin: .directSelection
            )

            if let currentURL = queue.currentURL {
                history.record(currentURL)
            }

            persistence.saveQueueResume(queue.resumeSnapshot)
        } catch {
            handleDirectSelectionFailure(
                error,
                source: .playlist,
                url: startingURL
            )
        }
    }

    func setLibrarySortOrder(
        _ order: Library.SortOrder
    ) {
        library.sortOrder = order

        var appState = persistence.appState

        switch order {
        case .nameAscending:
            appState.librarySortOrder = "nameAscending"
        case .nameDescending:
            appState.librarySortOrder = "nameDescending"
        }

        persistence.reportApp(appState)
    }

    func setHistorySortOrder(
        _ order: History.SortOrder
    ) {
        history.sortOrder = order

        var appState = persistence.appState

        switch order {
        case .nameAscending:
            appState.historySortOrder = "nameAscending"
        case .nameDescending:
            appState.historySortOrder = "nameDescending"
        case .lastPlayedAscending:
            appState.historySortOrder = "lastPlayedAscending"
        case .lastPlayedDescending:
            appState.historySortOrder = "lastPlayedDescending"
        }

        persistence.reportApp(appState)
    }

    func setPitchCyclesEnabled(_ enabled: Bool) {
        pitchCycles.setEnabled(enabled)

        if !isPitchCyclesPlaybackActive {
            player.setPlaybackPitchOverride(nil)
        }
    }

    func setPlaybackMode(_ mode: PlaybackMode) {
        playbackMode = mode
        playbackQueue?.playbackMode = mode

        if !isPitchCyclesPlaybackActive {
            player.setPlaybackPitchOverride(nil)
        }

        var appState = persistence.appState

        switch mode {
        case .single:
            appState.playbackMode = "single"
        case .repeatOne:
            appState.playbackMode = "repeatOne"
        case .list:
            appState.playbackMode = "list"
        case .repeatList:
            appState.playbackMode = "repeatList"
        }

        persistence.reportApp(appState)
    }

    func playPlaybackQueueIndex(_ index: Int) {
        guard let queue = playbackQueue else {
            return
        }

        _ = queue.select(index: index)
    }

    private func advanceAfterPlaybackGap() {
        guard let queue = playbackQueue else {
            return
        }

        do {
            try queue.playbackReachedEnd()
        } catch {

        }
    }

    private func cancelPendingPlaybackGap() {
        playbackGapTask?.cancel()
        playbackGapTask = nil
    }

    func next() {
        cancelPendingPlaybackGap()

        guard let queue = playbackQueue else {
            return
        }

        if isPitchCyclesPlaybackActive {
            pitchCycles.nextCycle()

            do {
                try queue.playCurrent(
                    origin: .navigation
                )
            } catch {

            }

            return
        }

        queue.next()
    }

    // Media-key commands (including the hardware media F7 key) arrive through
    // MPRemoteCommandCenter rather than Carbon. Keep them on the same decision
    // path as the Carbon F7 shortcut so no Previous Track route bypasses it.
    func handlePreviousTrackCommand() {
        let advancedF7Active =
            settings.quickKeysEnabled &&
            settings.quickTrackNavigationEnabled &&
            settings.f7RestartBehaviorEnabled

        if advancedF7Active {
            handleF7PreviousTrack()
        } else {
            previous()
        }
    }

    func handleF7PreviousTrack() {
        // Query AVAudioPlayerNode directly. The UI progress task and background
        // monitor are intentionally suspended while the app is inactive, so
        // the cached property may be stale when a media-key F7 arrives.
        guard let position = player.currentPlaybackPosition(
            shouldAutoSave: false,
            detectPlaybackEnd: false
        ), position.isFinite else {
            // If the audio node cannot provide a live render position, do not
            // substitute the UI's cached position for the 10-second decision.
            previous()
            return
        }

        guard let queue = playbackQueue else {
            return
        }

        if position <= 10.0 {
            previous()
            return
        }

        seek(to: 0.0)
        persistence.saveQueueResume(queue.resumeSnapshot)
    }

    func previous() {
        cancelPendingPlaybackGap()

        guard let queue = playbackQueue else {
            return
        }

        if isPitchCyclesPlaybackActive {
            pitchCycles.previousCycle()

            do {
                try queue.playCurrent(
                    origin: .navigation
                )
            } catch {

            }

            return
        }

        queue.previous()
    }

}
