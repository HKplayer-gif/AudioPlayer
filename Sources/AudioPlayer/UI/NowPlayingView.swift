import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct NowPlayingView: View {

    private struct PitchCycleListItem: Identifiable {
        let pitch: Int

        var id: Int {
            pitch
        }
    }

    private enum NowPlayingSection: Hashable {
        case playlists
        case currentlyPlaying
        case pitchCycles
    }

    private let player: Player

    @Environment(AppController.self) private var appController

    @State private var selectedSection: NowPlayingSection
    @State private var pitchCycleSelectionAnchor: Int?
    @State private var pitchCycleTransitionID = UUID()
    @State private var pitchCycleOffsetText = ""
    @State private var pitchCycleSaveErrorMessage: String?

    @State private var playbackProgress: PlaybackProgress
    @State private var waveformAnalysis: WaveformAnalysis?
    @State private var waveformAnalysisURL: URL?
    @State private var isSeeking = false
    @State private var seekPosition: Double = 0.0
    @State private var hoveredSection: NowPlayingSection?
    @State private var isScreenEffectCardHovered = false
    @State private var coverImage: NSImage?
    @State private var currentTrack: Track?
    @State private var exportErrorMessage: String?
    @State private var exportSuccessMessage: String?
    @State private var isExporting = false

    @MainActor
    init(player: Player, appController: AppController) {
        self.player = player

        switch appController.persistence.appState.nowPlayingSection {
        case "playlists":
            _selectedSection = State(initialValue: .playlists)
        case "pitchCycles":
            _selectedSection = State(initialValue: .pitchCycles)
        case "currentlyPlaying":
            _selectedSection = State(initialValue: .currentlyPlaying)
        default:
            _selectedSection = State(initialValue: .currentlyPlaying)
        }

        let progress = PlaybackProgress()
        progress.update(
            position: player.currentPlaybackPosition,
            duration: player.currentTrackDuration
        )

        _playbackProgress = State(initialValue: progress)
    }

    private var pitchCyclesAreActive: Bool {
        appController.isPitchCyclesPlaybackActive
    }

    private var pitchAdjustmentStep: Double {
        switch appController.settings.pitchAdjustmentAccuracy {
        case .semitone: return 1.0
        case .tenth: return 0.1
        case .hundredth: return 0.01
        }
    }

    private var pitchValueText: String {
        let format: String
        switch appController.settings.pitchAdjustmentAccuracy {
        case .semitone: format = "%+.0f"
        case .tenth: format = "%+.1f"
        case .hundredth: format = "%+.2f"
        }
        return String(format: format, player.pitch)
    }


    var body: some View {
        VStack(spacing: 0) {

            JellyRadioBar(
                options: [
                    JellyRadioOption(value: NowPlayingSection.currentlyPlaying, title: "Current Playing"),
                    JellyRadioOption(value: NowPlayingSection.playlists, title: "Playlists"),
                    JellyRadioOption(value: NowPlayingSection.pitchCycles, title: "Pitch Cycles")
                ],
                selection: selectedSection,
                isEnabled: appController.settings.enableLiquidGlass
            ) { section in
                selectedSection = section
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)

            Divider()

            Group {
                switch selectedSection {
                case .playlists:
                    PlaylistHomeView()

                case .currentlyPlaying:
                    currentlyPlayingContent

                case .pitchCycles:
                    pitchCyclesContent
                }
            }
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
        }
        .navigationTitle("Now Playing")
        .onAppear {
            syncSpectrumMonitoring()
        }
        .onDisappear {
            player.setSpectrumVisualizationActive(false)
        }
        .onChange(of: selectedSection) { _, newSection in
            persistSection(newSection)
            syncSpectrumMonitoring()
        }
        .onChange(of: appController.isApplicationActive) { _, _ in
            syncSpectrumMonitoring()
        }
        .onChange(of: appController.isEnhancedAnimationEnabled) { _, _ in
            syncSpectrumMonitoring()
        }
        .onChange(of: appController.playbackUIRefreshToken) { _, _ in
            updatePlaybackProgress()
        }
        .alert(
            exportErrorMessage == nil ? "Export Complete" : "Export Failed",
            isPresented: Binding(
                get: {
                    exportErrorMessage != nil || exportSuccessMessage != nil
                },
                set: { visible in
                    if !visible {
                        exportErrorMessage = nil
                        exportSuccessMessage = nil
                    }
                }
            )
        ) {
            Button("OK") {
                exportErrorMessage = nil
                exportSuccessMessage = nil
            }
        } message: {
            GlowText(exportErrorMessage ?? exportSuccessMessage ?? "")
        }
        .task(id: player.currentTrackURL) {
            playbackProgress.update(
                position: player.currentPlaybackPosition,
                duration: player.currentTrackDuration,
                isPlaying: false
            )
            await loadCurrentTrackMetadata()

            coverImage = nil

            guard let currentTrackURL = player.currentTrackURL else {
                return
            }

            let loadedCover = await CoverLoader.load(
                from: currentTrackURL
            )

            guard !Task.isCancelled else {
                return
            }

            coverImage = loadedCover.flatMap {
                NSImage(data: $0.data)
            }
        }
        .task(id: waveformTaskID) {
            guard let url = player.currentTrackURL else {
                waveformAnalysis = nil
                waveformAnalysisURL = nil
                return
            }

            if waveformAnalysisURL != url {
                waveformAnalysis = nil
                waveformAnalysisURL = url
            }
            guard appController.isEnhancedAnimationEnabled else { return }

            if let cached = WaveformAnalysisCache.shared.value(for: url) {
                guard !Task.isCancelled, player.currentTrackURL == url else { return }
                waveformAnalysis = cached
                return
            }

            do {
                let result = try await Task.detached(priority: .utility) {
                    let analysis = try WaveformAnalyzer.analyze(url: url)
                    await WaveformAnalysisCache.shared.insert(analysis, for: url)
                    return analysis
                }.value
                guard !Task.isCancelled, player.currentTrackURL == url else { return }
                waveformAnalysis = result
            } catch is CancellationError {
                return
            } catch {
                NSLog("Audio Player waveform analysis failed: %@", String(describing: error))
            }
        }
    }

    private var waveformTaskID: String {
        "\(player.currentTrackURL?.absoluteString ?? "none")|\(appController.isEnhancedAnimationEnabled)"
    }

    private func syncSpectrumMonitoring() {
        player.setSpectrumVisualizationActive(
            selectedSection == .currentlyPlaying
            && appController.isApplicationActive
            && appController.isEnhancedAnimationEnabled
        )
    }

    private func sectionButton(
        title: String,
        section: NowPlayingSection
    ) -> some View {
        Button {
            
            if selectedSection == .pitchCycles,
               section != .pitchCycles {
                appController.pitchCycles.restoreLastSaved()
                syncPitchCycleOffsetText()
            }

            selectedSection = section
        } label: {
            GlowText(title)
                .frame(
                    maxWidth: .infinity
                )
                .frame(height: 28)
                .background(
                    RoundedRectangle(
                        cornerRadius: 6
                    )
                    .fill(
                        appController.isEnhancedAnimationEnabled
                            ? (selectedSection == section
                                ? EnhancedPalette.hover(themeHex: appController.settings.animationThemeColorHex)
                                : hoveredSection == section
                                    ? EnhancedPalette.raised(themeHex: appController.settings.animationThemeColorHex)
                                    : EnhancedPalette.panel(themeHex: appController.settings.animationThemeColorHex))
                            : Color.primary.opacity(
                                selectedSection == section
                                    ? 0.26
                                    : hoveredSection == section
                                        ? 0.14
                                        : 0.07
                            )
                    )
                )
                .contentShape(
                    RoundedRectangle(
                        cornerRadius: 6
                    )
                )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            hoveredSection = hovering ? section : nil
        }
        .frame(
            maxWidth: .infinity
        )
        .frame(height: 28)
    }
    private var pitchCycleList: some View {
        ScrollView {
            LazyVStack(
                alignment: .leading,
                spacing: 0
            ) {
                ListTransition<PitchCycleListItem, PitchCycleRow>(
                    items:
                        appController.pitchCycles
                            .availableBasePitches
                            .map { pitch in
                                PitchCycleListItem(pitch: pitch)
                            },
                    isInteractionEnabled: { _ in
                        true
                    },
                    isRapidScrolling: false,
                    transitionID: pitchCycleTransitionID
                ) { item, _ in
                    PitchCycleRow(
                        title:
                            item.pitch >= 0
                            ? "+\(item.pitch)"
                            : "\(item.pitch)",
                        isSelected:
                            appController.pitchCycles
                                .selectedBasePitches
                                .contains(item.pitch),
                        onSelect: { isShiftPressed in
                            togglePitchCycleSelection(
                                item.pitch,
                                isShiftPressed:
                                    isShiftPressed
                            )
                        }
                    )
                }
                .padding(.vertical, 2)
            }
        }
        .background(GlowLaserScrollViewBridge())
    }

    private var pitchCyclesContent: some View {
        HStack(alignment: .top, spacing: 20) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    GlowText("Base Pitch")
                        .font(.headline)

                    Spacer()

                    SortControl(
                        sortOrder:
                            appController.pitchCycles.sortOrder,
                        options: [
                            SortOption(
                                id: PitchCycleState.SortOrder.ascending,
                                title: "Ascend"
                            ),
                            SortOption(
                                id: PitchCycleState.SortOrder.descending,
                                title: "Descend"
                            )
                        ],
                        onSelect: setPitchCycleSortOrder
                    )
                }

                pitchCycleList

                .frame(
                    minWidth: 300,
                    maxWidth: .infinity
                )
                .background {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(
                            appController.isEnhancedAnimationEnabled
                                ? EnhancedPalette.panel(themeHex: appController.settings.animationThemeColorHex)
                                : Color(nsColor: .controlBackgroundColor)
                        )
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(
                            Color.secondary.opacity(0.25),
                            lineWidth: 1
                        )
                }
            }

            VStack(
                alignment: .leading,
                spacing: 12
            ) {
                GlowText("Offset")
                    .font(.headline)

                HStack(spacing: 8) {
                    TextField(
                        "0.00",
                        text: $pitchCycleOffsetText
                    )
                    .frame(width: 76)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        commitPitchCyclesOffset()
                    }

                    Button {
                        appController.pitchCycles.resetOffset()
                        syncPitchCycleOffsetText()
                    } label: {
                        Image(
                            systemName:
                                "arrow.counterclockwise"
                        )
                    }
                    .buttonStyle(.borderless)
                    .help("Reset Offset")
                }

                GlowText("−0.99 to +0.99")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if let current =
                    appController.pitchCycles.currentEffectivePitch
                {
                    Divider()

                    GlowText(
                        String(
                            format:
                                "Current Cycle Pitch: %+.2f",
                            current
                        )
                    )
                    .font(.title3)
                    .foregroundStyle(.secondary)
                }

                HStack(spacing: 8) {
                    Button {
                        appController.pitchCycles.previousCycle()
                    } label: {
                        Label(
                            "Previous",
                            systemImage: "chevron.left"
                        )
                    }
                    .buttonStyle(.bordered)
                    .disabled(
                        appController.pitchCycles
                            .sortedBasePitches.isEmpty
                    )

                    Button {
                        appController.pitchCycles.nextCycle()
                    } label: {
                        Label(
                            "Next",
                            systemImage: "chevron.right"
                        )
                    }
                    .buttonStyle(.bordered)
                    .disabled(
                        appController.pitchCycles
                            .sortedBasePitches.isEmpty
                    )
                }

                Spacer(minLength: 10)

                VStack(
                    alignment: .leading,
                    spacing: 12
                ) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(
                                Color.black.opacity(0.75)
                            )

                        if let coverImage {
                            Image(nsImage: coverImage)
                                .resizable()
                                .scaledToFill()
                                .clipShape(
                                    RoundedRectangle(
                                        cornerRadius: 8
                                    )
                                )
                        } else {
                            GlowText("COVER")
                                .font(.headline)
                                .foregroundStyle(
                                    .white.opacity(0.75)
                                )
                        }
                    }
                    .frame(
                        width: 200,
                        height: 200
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 8)
                    )

                    currentTrackInfo
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                }

                Spacer(minLength: 10)

                HStack(spacing: 8) {
                    Button("Reset") {
                        appController.pitchCycles.resetToDefault()
                        syncPitchCycleOffsetText()
                        refreshPitchCycleList()
                    }

                    Button("Cancel") {
                        appController.pitchCycles.restoreLastSaved()
                        syncPitchCycleOffsetText()
                        refreshPitchCycleList()
                    }

                    Button("Save") {
                        savePitchCycles()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .frame(
                width: 260,
                alignment: .topLeading
            )
        }
        .padding(20)
        .onAppear {
            syncPitchCycleOffsetText()
        }
        .onChange(
            of: appController.pitchCycles.offset
        ) { _, newValue in
            pitchCycleOffsetText = String(
                format: "%.2f",
                newValue
            )
        }
        .alert(
            "Cannot Save Pitch Cycles",
            isPresented: Binding(
                get: {
                    pitchCycleSaveErrorMessage != nil
                },
                set: { visible in
                    if !visible {
                        pitchCycleSaveErrorMessage = nil
                    }
                }
            )
        ) {
            Button("OK") {
                pitchCycleSaveErrorMessage = nil
            }
        } message: {
            GlowText(
                pitchCycleSaveErrorMessage
                    ?? ""
            )
        }
    }



    private func setPitchCycleSortOrder(
        _ order: PitchCycleState.SortOrder
    ) {
        guard appController.pitchCycles.sortOrder != order else {
            return
        }

        appController.pitchCycles.setSortOrder(order)
        refreshPitchCycleList()
    }

    private func refreshPitchCycleList() {
        pitchCycleTransitionID = UUID()
    }

    private func togglePitchCycleSelection(
        _ pitch: Int,
        isShiftPressed: Bool
    ) {
        let selected =
            appController.pitchCycles.selectedBasePitches

        if isShiftPressed,
           let anchor = pitchCycleSelectionAnchor {
            let lower = min(anchor, pitch)
            let upper = max(anchor, pitch)

            let range = Set(lower...upper)
            let shouldClear = range.isSubset(of: selected)

            var updated = selected

            if shouldClear {
                updated.subtract(range)
            } else {
                updated.formUnion(range)
            }

            appController.pitchCycles.setSelection(updated)
            return
        }

        var updated = selected

        if updated.contains(pitch) {
            updated.remove(pitch)
        } else {
            updated.insert(pitch)
        }

        appController.pitchCycles.setSelection(updated)
        pitchCycleSelectionAnchor = pitch
    }

    private func syncPitchCycleOffsetText() {
        pitchCycleOffsetText = String(
            format: "%.2f",
            appController.pitchCycles.offset
        )
    }

    private func commitPitchCyclesOffset() {
        guard let value = Double(pitchCycleOffsetText) else {
            syncPitchCycleOffsetText()
            return
        }

        let clamped = min(
            max(value, -0.99),
            0.99
        )

        appController.pitchCycles.setOffset(clamped)

        pitchCycleOffsetText = String(
            format: "%.2f",
            clamped
        )
    }

    private func savePitchCycles() {
        guard !appController.pitchCycles.selectedBasePitches.isEmpty else {
            pitchCycleSaveErrorMessage =
                "At least one Base Pitch must be selected."
            return
        }

        commitPitchCyclesOffset()
        appController.pitchCycles.save()
        refreshPitchCycleList()
    }

    private var currentTrackRevealKey: String {
        player.currentTrackURL?.absoluteString ?? "no-track"
    }

    private var currentTrackInfo: some View {
        VStack(alignment: .leading, spacing: 7) {
            CurrentPlayingSplitText(text: currentTrack?.title ?? player.currentTrackURL?.deletingPathExtension().lastPathComponent ?? "No Track Playing", maxLines: 2, revealDelay: 0, revealKey: currentTrackRevealKey)
                .modifier(EnhancedTextGlow())
                .font(.title2)
                .fontWeight(.semibold)
                .lineLimit(2)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    CurrentPlayingSplitText(text: "Artist:", revealDelay: 0.42, revealKey: currentTrackRevealKey)
                        .modifier(EnhancedTextGlow())
                        .font(.body)
                        .foregroundStyle(.secondary)

                    CurrentPlayingSplitText(text: currentTrack?.artist ?? "Unknown", revealDelay: 0.42, revealKey: currentTrackRevealKey)
                        .modifier(EnhancedTextGlow())
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                HStack(spacing: 4) {
                    CurrentPlayingSplitText(text: "Album:", revealDelay: 0.84, revealKey: currentTrackRevealKey)
                        .modifier(EnhancedTextGlow())
                        .font(.body)
                        .foregroundStyle(.secondary)

                    CurrentPlayingSplitText(text: currentTrack?.album ?? "Unknown", revealDelay: 0.84, revealKey: currentTrackRevealKey)
                        .modifier(EnhancedTextGlow())
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                if appController.settings.bpmKeyEnabled {
                    HStack(spacing: 4) {
                        CurrentPlayingSplitText(text: "Key:", revealDelay: 1.26, revealKey: currentTrackRevealKey)
                            .modifier(EnhancedTextGlow())
                            .font(.body)
                            .foregroundStyle(.secondary)

                        CurrentPlayingSplitText(
                            text: appController.bpmKeyAnalysisResult.map {
                                "\($0.key) \($0.scale.capitalized)"
                            } ?? appController.bpmKeyAnalysisStatus.displayMessage,
                            revealDelay: 1.26,
                            revealKey: currentTrackRevealKey
                        )
                        .modifier(EnhancedTextGlow())
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    }

                    HStack(spacing: 4) {
                        CurrentPlayingSplitText(text: "BPM:", revealDelay: 1.68, revealKey: currentTrackRevealKey)
                            .modifier(EnhancedTextGlow())
                            .font(.body)
                            .foregroundStyle(.secondary)

                        CurrentPlayingReveal(revealKey: currentTrackRevealKey, delay: 1.68) {
                            Group {
                                if let result = appController.bpmKeyAnalysisResult {
                                    if appController.isEnhancedAnimationEnabled {
                                        HStack(spacing: 2) {
                                            CountUpNumberText(value: result.bpm * player.speed)
                                            if abs(player.speed - 1.0) >= 0.0001 {
                                                Text("(")
                                                CountUpNumberText(value: result.bpm)
                                                Text(")")
                                            }
                                        }
                                    } else if abs(player.speed - 1.0) < 0.0001 {
                                        Text(String(format: "%.1f", result.bpm))
                                    } else {
                                        Text(String(format: "%.1f (%.1f)", result.bpm * player.speed, result.bpm))
                                    }
                                } else {
                                    Text(appController.bpmKeyAnalysisStatus.displayMessage)
                                }
                            }
                        }
                        .modifier(EnhancedTextGlow())
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    }
                }

                if appController.settings.showEffectToggleStateInCurrentPlayingTab {
                    Button {
                        appController.toggleScreenEffectFromHotKey()
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                CurrentPlayingSplitText(text: "Screen Effect", revealDelay: 2.10, revealKey: currentTrackRevealKey)
                                    .modifier(EnhancedTextGlow())
                                    .font(.body)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                CurrentPlayingSplitText(text: appController.settings.bpmKeyEnabled
                                    ? appController.screenEffectController.status.title
                                    : "Unavailable", revealDelay: 2.10, revealKey: currentTrackRevealKey)
                                    .modifier(EnhancedTextGlow())
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(
                                        appController.settings.bpmKeyEnabled
                                            && appController.screenEffectController.status == .enabled
                                            ? .green
                                            : .secondary
                                    )
                            }
                            if !appController.settings.bpmKeyEnabled {
                                CurrentPlayingSplitText(text: "Enable BPM & Key to use Screen Effect.", revealDelay: 2.10, revealKey: currentTrackRevealKey)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(RoundedRectangle(cornerRadius: 8))
                        .background {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(
                                    appController.isEnhancedAnimationEnabled
                                        ? EnhancedPalette.panel(themeHex: appController.settings.animationThemeColorHex)
                                        : Color.primary.opacity(0.045)
                                )
                        }
                        .overlay {
                            if appController.isEnhancedAnimationEnabled {
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(
                                        Color.white.opacity(isScreenEffectCardHovered ? 0.78 : 0.30),
                                        lineWidth: 0.8
                                    )
                                    .shadow(
                                        color: isScreenEffectCardHovered
                                            ? Color(rgbHex: appController.settings.animationGlowColorHex).opacity(0.48)
                                            : .clear,
                                        radius: 6
                                    )
                                    .allowsHitTesting(false)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .onHover { hovering in
                        isScreenEffectCardHovered = appController.isEnhancedAnimationEnabled && hovering
                    }
                    .animation(.easeOut(duration: 0.14), value: isScreenEffectCardHovered)
                    .disabled(!appController.settings.bpmKeyEnabled)
                    .help("Toggle Screen Effect")
                }
            }
        }
    }

    private func loadCurrentTrackMetadata() async {
        guard let url = player.currentTrackURL else {
            currentTrack = nil
            return
        }

        let libraryTrack = appController.library.tracks.first {
            $0.id == url
        }

        // Publish the best synchronous metadata snapshot before awaiting a file scan.
        // This prevents the Current Playing page from briefly rendering its empty state.
        currentTrack = libraryTrack ?? Track(
            id: url,
            title: url.deletingPathExtension().lastPathComponent,
            artist: nil,
            album: nil,
            fileFormat: url.pathExtension.uppercased(),
            duration: player.currentTrackDuration,
            filePath: url
        )

        let scannedTrack = await LibraryScanner.scanFile(
            fileURL: url
        )

        guard !Task.isCancelled else {
            return
        }

        guard let libraryTrack else {
            currentTrack = scannedTrack
            return
        }

        guard let scannedTrack else {
            currentTrack = libraryTrack
            return
        }

        currentTrack = Track(
            id: libraryTrack.id,
            title:
                libraryTrack.title.isEmpty
                ? scannedTrack.title
                : libraryTrack.title,
            artist:
                libraryTrack.artist
                ?? scannedTrack.artist,
            album:
                libraryTrack.album
                ?? scannedTrack.album,
            fileFormat: libraryTrack.fileFormat,
            duration: libraryTrack.duration,
            filePath: libraryTrack.filePath
        )
    }

    private var currentlyPlayingContent: some View {
        ZStack(alignment: .top) {
            if appController.isEnhancedAnimationEnabled {
                SpectrumBackgroundView(
                    displayModel: player.spectrumDisplayModel,
                    themeHex: appController.settings.animationThemeColorHex,
                    secondaryHex: appController.settings.animationGlowColorHex
                )
                .frame(height: 540)
                .padding(.horizontal, 26)
                .offset(y: 158)
                .allowsHitTesting(false)
                .zIndex(1)

                RightDarkenGradientView()
                    .ignoresSafeArea()
                    .zIndex(2)
            }

            // Tighten the vertical stack so the playback controls retain room
            // at the bottom of shorter windows without shrinking the artwork.
            VStack(spacing: 12) {

            HStack(alignment: .top, spacing: 18) {

                if appController.settings.playerUI == .vinyl {
                    VinylTurntableView(
                        coverImage: coverImage,
                        playbackState: player.playbackState,
                        playbackPosition: playbackProgress.position,
                        isApplicationActive: appController.isApplicationActive
                    )
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.black.opacity(0.75))

                        if let coverImage {
                            Image(nsImage: coverImage)
                                .resizable()
                                .scaledToFill()
                                .clipShape(
                                    RoundedRectangle(cornerRadius: 8)
                                )
                        } else {
                            GlowText("COVER")
                                .font(.headline)
                                .foregroundStyle(.white.opacity(0.75))
                        }
                    }
                    .frame(width: 180, height: 180)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 8)
                    )
                    .modifier(SpotlightBorderBeam(
                        cornerRadius: 8,
                        tint: Color(rgbHex: appController.settings.animationGlowColorHex),
                        isEnabled: appController.isEnhancedAnimationEnabled
                    ))
                }

                currentTrackInfo
                    .padding(.top, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)

                PlaybackContextView()
                    .frame(width: 220)
            }

            parameterSection(
                title: "Pitch",
                valueText: pitchValueText,
                value: Binding(
                    get: { player.pitch },
                    set: { player.pitch = $0 }
                ),
                range: -12...12,
                step: pitchAdjustmentStep,
                visualUnit: 1,
                reset: { player.pitch = 0 }
            )
            .disabled(
                player.playbackProcessingMode == .native
                || pitchCyclesAreActive
            )

            parameterSection(
                title: "Speed",
                valueText: String(
                    format: "%.0f%%",
                    player.speed * 100
                ),
                value: Binding(
                    get: { player.speed * 100 },
                    set: { player.speed = $0 / 100 }
                ),
                range: 10...300,
                step: appController.settings.speedAdjustmentStep * 100,
                visualUnit: 10,
                reset: { player.speed = 1.0 }
            )
            .disabled(player.playbackProcessingMode == .native)

            parameterSection(
                title: "Volume",
                valueText: String(
                    format: "%.0f%%",
                    player.volume * 100
                ),
                value: Binding(
                    get: { player.volume * 100 },
                    set: { player.volume = $0 / 100 }
                ),
                range: 0...100,
                step: appController.settings.volumeAdjustmentStep * 100,
                visualUnit: 10,
                reset: { player.volume = 1.0 }
            )

            if appController.isEnhancedAnimationEnabled {
                AudioVisualizationView(
                    analysis: waveformAnalysis,
                    progress: isSeeking ? seekPosition : playbackProgress.position,
                    duration: playbackProgress.duration,
                    themeHex: appController.settings.animationThemeColorHex,
                    secondaryHex: appController.settings.animationGlowColorHex,
                    onScrub: { position in
                        seekPosition = position
                        isSeeking = true
                    },
                    onSeek: { position in
                        appController.seek(to: position)
                        playbackProgress.update(
                            position: position,
                            duration: playbackProgress.duration
                        )
                        isSeeking = false
                    }
                )
                .disabled(playbackProgress.duration <= 0)

                HStack(spacing: 10) {
                    GlowText("\(Int(isSeeking ? seekPosition : playbackProgress.position))s")
                        .font(.body)
                        .foregroundStyle(.primary)
                        .frame(width: 48, alignment: .leading)

                    Spacer(minLength: 8)

                    primaryTransportControls

                    Spacer(minLength: 8)

                    GlowText("\(Int(playbackProgress.duration))s")
                        .font(.body)
                        .foregroundStyle(.primary)
                        .frame(width: 48, alignment: .trailing)
                }
                // Keep the transport row centered; lift it slightly farther
                // than the secondary row to use the space opened by the waveform.
                .offset(y: -14)

                Spacer(minLength: 4)

                secondaryTransportControls
                    .offset(y: -16)
            } else {
                VStack(spacing: 5) {
                    HStack {
                        GlowText("\(Int(isSeeking ? seekPosition : playbackProgress.position))s")
                        Spacer()
                        GlowText("\(Int(playbackProgress.duration))s")
                    }
                    .font(.body)
                    .foregroundStyle(.primary)

                    WakeSlider(
                        value: Binding(
                            get: {
                                isSeeking
                                    ? seekPosition
                                    : playbackProgress.position
                            },
                            set: {
                                seekPosition = $0
                                isSeeking = true
                            }
                        ),
                        in: 0...max(playbackProgress.duration, 0.001),
                        accessibilityLabel: "Playback position",
                        onEditingChanged: { editing in
                            if editing {
                                seekPosition = playbackProgress.position
                                isSeeking = true
                            } else {
                                appController.seek(to: seekPosition)
                                playbackProgress.update(
                                    position: seekPosition,
                                    duration: playbackProgress.duration
                                )
                                isSeeking = false
                            }
                        }
                    )
                    .disabled(playbackProgress.duration <= 0)
                }

                Spacer(minLength: 4)

                primaryTransportControls
                secondaryTransportControls
            }
        }
        .padding(.horizontal, 30)
        .padding(.top, 30)
        .padding(.bottom, 22)
        .frame(
            minWidth: 500,
            minHeight: 500
        )
        .zIndex(3)
        .task(id: appController.isApplicationActive) {
            guard appController.isApplicationActive else {
                return
            }

            while !Task.isCancelled,
                  appController.isApplicationActive {
                updatePlaybackProgress()
                try? await Task.sleep(
                    for: .milliseconds(100)
                )
            }
        }
        }
    }

    private var primaryTransportControls: some View {
        HStack(spacing: 24) {
            Button {
                appController.previous()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.title2)
                    .frame(width: 20, height: 20)
            }
            .modifier(EnhancedToolbarButtonChrome())

            Button {
                togglePlayPause()
            } label: {
                Image(
                    systemName: player.playbackState == .playing
                        ? "pause.fill"
                        : "play.fill"
                )
                .font(.title2)
                    .frame(width: 20, height: 20)
            }
            .modifier(EnhancedToolbarButtonChrome())

            Button {
                appController.next()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.title2)
                    .frame(width: 20, height: 20)
            }
            .modifier(EnhancedToolbarButtonChrome())
        }
        .foregroundStyle(appController.isEnhancedAnimationEnabled ? Color.white : Color.primary)
        .tint(appController.isEnhancedAnimationEnabled ? .white : nil)
    }

    private var secondaryTransportControls: some View {
        HStack(alignment: .center, spacing: 12) {
            Button {
                replay()
            } label: {
                Image(systemName: "backward.end.fill")
                    .font(.title3)
            }
            .modifier(EnhancedToolbarButtonChrome(nativeBordered: true))
            .offset(x: -2)

            PlaybackModeControl(
                playbackMode: appController.playbackMode,
                onSelect: { mode in
                    appController.setPlaybackMode(mode)
                }
            )
            .offset(x: -1)

            PitchCyclesControl(
                isEnabled: appController.pitchCycles.isEnabled,
                onSelect: { enabled in
                    appController.setPitchCyclesEnabled(enabled)
                }
            )
            .offset(x: 1)

            Button {
                exportCurrentTrack()
            } label: {
                Label(
                    isExporting ? "Exporting..." : "Export",
                    systemImage: "square.and.arrow.up"
                )
            }
            .modifier(EnhancedToolbarButtonChrome(nativeBordered: true))
            .offset(x: 3)
            .disabled(player.currentTrackURL == nil || isExporting)
        }
        .frame(maxWidth: .infinity)
        .foregroundStyle(appController.isEnhancedAnimationEnabled ? Color.white : Color.primary)
        .tint(appController.isEnhancedAnimationEnabled ? .white : nil)
    }

    private func persistSection(
        _ section: NowPlayingSection
    ) {

        let value: String

        switch section {

        case .playlists:
            value = "playlists"

        case .currentlyPlaying:
            value = "currentlyPlaying"

        case .pitchCycles:
            value = "pitchCycles"
        }

        var appState = appController.persistence.appState
        appState.nowPlayingSection = value
        appController.persistence.reportApp(appState)
    }

    @ViewBuilder
    private func parameterSection(
        title: String,
        valueText: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double?,
        visualUnit: Double? = nil,
        reset: @escaping () -> Void
    ) -> some View {

        HStack(spacing: 12) {

            VStack(
                alignment: .leading,
                spacing: appController.isEnhancedAnimationEnabled ? 4 : 8
            ) {

                GlowText("\(title): \(valueText)")

                if let step {

                    WakeSlider(
                        value: value,
                        in: range,
                        step: step,
                        visualUnit: visualUnit,
                        accessibilityLabel: title
                    )

                } else {

                    WakeSlider(
                        value: value,
                        in: range,
                        accessibilityLabel: title
                    )
                }
            }

            ResetButton(action: reset)
        }
    }


    private func togglePlayPause() {
        player.togglePlayPause()
    }

    private func updatePlaybackProgress() {

        guard !isSeeking else {
            return
        }

        let duration = player.currentTrackDuration
        let isPlaying = player.playbackState == .playing
            && appController.isApplicationActive
        let playbackRate = player.playbackProcessingMode == .native
            ? 1.0
            : player.speed
        let position = player.currentPlaybackPosition(
            shouldAutoSave: false
        ) ?? playbackProgress.position

        playbackProgress.update(
            position: position,
            duration: duration,
            isPlaying: isPlaying,
            playbackRate: playbackRate
        )
    }
    private var playbackModeTitle: String {
        switch appController.playbackMode {
        case .single:
            return "Single Track"
        case .repeatOne:
            return "Repeat Track"
        case .list:
            return "Single List"
        case .repeatList:
            return "Repeat List"
        }
    }

    private var playbackModeIcon: String {
        switch appController.playbackMode {
        case .single:
            return "play"
        case .repeatOne:
            return "repeat.1"
        case .list:
            return "list.number"
        case .repeatList:
            return "repeat"
        }
    }

    private func exportCurrentTrack() {
        guard let sourceURL = player.currentTrackURL else {
            return
        }

        let panel = NSSavePanel()
        panel.title = "Export Audio"
        panel.prompt = "Export"
        panel.nameFieldLabel = "Export As:"
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.allowsOtherFileTypes = false
        panel.allowedContentTypes = [
            .wav,
            .aiff,
            .mpeg4Audio,
            UTType(filenameExtension: "mp3"),
            UTType(filenameExtension: "flac"),
            UTType(filenameExtension: "ogg"),
            UTType(filenameExtension: "aac")
        ].compactMap { $0 }

        let defaultBaseName =
            currentTrack?.title
            ?? sourceURL.deletingPathExtension().lastPathComponent

        panel.nameFieldStringValue =
            "\(defaultBaseName).wav"

        let formatPopup = NSPopUpButton(
            frame: NSRect(
                x: 0,
                y: 0,
                width: 220,
                height: 28
            )
        )
        formatPopup.addItems(
            withTitles: AudioExportFormat.allCases.map(\.displayName)
        )
        formatPopup.selectItem(at: 0)
        let formatHandler = ExportFormatSelectionHandler(panel: panel)
        formatPopup.target = formatHandler
        formatPopup.action = #selector(ExportFormatSelectionHandler.formatChanged(_:))

        let accessory = NSStackView(
            frame: NSRect(
                x: 0,
                y: 0,
                width: 320,
                height: 36
            )
        )
        accessory.orientation = .horizontal
        accessory.spacing = 10

        let formatLabel = NSTextField(
            labelWithString: "Format:"
        )
        accessory.addArrangedSubview(formatLabel)
        accessory.addArrangedSubview(formatPopup)
        panel.accessoryView = accessory
        panel.setContentSize(NSSize(width: 720, height: 500))

        guard panel.runModal() == .OK,
              let selectedURL = panel.url else {
            return
        }

        let formatIndex = formatPopup.indexOfSelectedItem
        guard AudioExportFormat.allCases.indices.contains(formatIndex) else {
            return
        }

        let format = AudioExportFormat.allCases[formatIndex]
        let destinationURL =
            selectedURL
                .deletingPathExtension()
                .appendingPathExtension(format.fileExtension)

        let algorithm =
            appController.settings.audioProcessingAlgorithm
        let pitch = player.pitch
        let speed = player.speed
        let volume = player.volume

        isExporting = true

        Task.detached(priority: .userInitiated) {
            do {
                try AudioExporter.export(
                    sourceURL: sourceURL,
                    destinationURL: destinationURL,
                    format: format,
                    algorithm: algorithm,
                    pitch: pitch,
                    speed: speed,
                    volume: volume
                )

                await MainActor.run {
                    isExporting = false
                    exportSuccessMessage = "\(destinationURL.lastPathComponent) was exported successfully."
                }
            } catch {
                await MainActor.run {
                    isExporting = false
                    exportErrorMessage =
                        error.localizedDescription
                }
            }
        }
    }

    private func replay() {

        do {

            try player.restart()

        } catch {

            print(
                "Failed to replay:",
                error
            )
        }
    }
}

@MainActor
private final class ExportFormatSelectionHandler: NSObject {
    weak var panel: NSSavePanel?

    init(panel: NSSavePanel) {
        self.panel = panel
    }

    @objc func formatChanged(_ sender: NSPopUpButton) {
        guard let panel else { return }
        let formats = AudioExportFormat.allCases
        let index = sender.indexOfSelectedItem
        guard formats.indices.contains(index) else { return }

        let currentName = panel.nameFieldStringValue
        let baseName = (currentName as NSString).deletingPathExtension
        guard !baseName.isEmpty else { return }
        panel.nameFieldStringValue =
            "\(baseName).\(formats[index].fileExtension)"
    }
}

private struct PlaybackModeControl: View {

    @Environment(AppController.self) private var appController
    let playbackMode: PlaybackMode
    let onSelect: (PlaybackMode) -> Void

    @State private var isPresented = false

    private let options: [(PlaybackMode, String)] = [
        (.single, "Single Track"),
        (.repeatOne, "Repeat Track"),
        (.list, "Single List"),
        (.repeatList, "Repeat List")
    ]

    var body: some View {

        Button {
            isPresented.toggle()
        } label: {
            Label(
                title,
                systemImage: icon
            )
            .font(.body)
            .lineLimit(1)
            .frame(width: 130)
        }
        .modifier(EnhancedToolbarButtonChrome(nativeBordered: true))
        .popover(
            isPresented: $isPresented,
            arrowEdge: .bottom
        ) {
            VStack(spacing: 4) {
                ForEach(options, id: \.0) { option in
                    optionRow(
                        title: option.1,
                        mode: option.0
                    )
                }
            }
            .padding(8)
            .frame(width: 220)
            .background(popoverSurfaceColor, in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private var popoverSurfaceColor: Color {
        appController.isEnhancedAnimationEnabled
            ? EnhancedPalette.panel(themeHex: appController.settings.animationThemeColorHex)
            : Color(nsColor: .controlBackgroundColor)
    }

    private func optionRow(
        title: String,
        mode: PlaybackMode
    ) -> some View {
        PlaybackModeOptionRow(
            title: title,
            mode: mode,
            playbackMode: playbackMode,
            onSelect: { selectedMode in
                onSelect(selectedMode)
                isPresented = false
            }
        )
    }

    private var title: String {
        switch playbackMode {
        case .single:
            return "Single Track"
        case .repeatOne:
            return "Repeat Track"
        case .list:
            return "Single List"
        case .repeatList:
            return "Repeat List"
        }
    }

    private var icon: String {
        switch playbackMode {
        case .single:
            return "play"
        case .repeatOne:
            return "repeat.1"
        case .list:
            return "list.number"
        case .repeatList:
            return "repeat"
        }
    }
}

private struct PitchCyclesControl: View {

    @Environment(AppController.self) private var appController
    let isEnabled: Bool
    let onSelect: (Bool) -> Void

    @State private var isPresented = false

    private let options: [(Bool, String)] = [
        (true, "Pitch Cycles On"),
        (false, "Pitch Cycles Off")
    ]

    var body: some View {

        Button {
            isPresented.toggle()
        } label: {
            Label(
                title,
                systemImage: "arrow.triangle.2.circlepath"
            )
            .font(.body)
            .lineLimit(1)
            .frame(width: 130)
        }
        .modifier(EnhancedToolbarButtonChrome(nativeBordered: true))
        .frame(width: 130)
        .popover(
            isPresented: $isPresented,
            arrowEdge: .bottom
        ) {
            VStack(spacing: 4) {
                ForEach(options, id: \.0) { option in
                    optionRow(
                        title: option.1,
                        enabled: option.0
                    )
                }
            }
            .padding(8)
            .frame(width: 220)
            .background(popoverSurfaceColor, in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private var popoverSurfaceColor: Color {
        appController.isEnhancedAnimationEnabled
            ? EnhancedPalette.panel(themeHex: appController.settings.animationThemeColorHex)
            : Color(nsColor: .controlBackgroundColor)
    }

    private func optionRow(
        title: String,
        enabled: Bool
    ) -> some View {
        PitchCyclesOptionRow(
            title: title,
            enabled: enabled,
            isEnabled: isEnabled,
            onSelect: { selected in
                onSelect(selected)
                isPresented = false
            }
        )
    }

    private var title: String {
        isEnabled
            ? "Pitch Cycles On"
            : "Pitch Cycles Off"
    }
}

private struct PitchCyclesOptionRow: View {

    @Environment(AppController.self) private var appController
    let title: String
    let enabled: Bool
    let isEnabled: Bool
    let onSelect: (Bool) -> Void

    @State private var isHovered = false

    private var optionBackground: Color {
        if appController.isEnhancedAnimationEnabled {
            if isEnabled == enabled {
                return EnhancedPalette.hover(themeHex: appController.settings.animationThemeColorHex)
            }
            if isHovered {
                return EnhancedPalette.raised(themeHex: appController.settings.animationThemeColorHex)
            }
            return .clear
        }
        return Color.secondary.opacity(backgroundOpacity)
    }

    private var backgroundOpacity: Double {
        if isEnabled == enabled {
            return 0.50
        }

        if isHovered {
            return 0.25
        }

        return 0.0
    }

    var body: some View {

        Button {
            onSelect(enabled)
        } label: {
            HStack {
                GlowText(title)
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .background {
                RoundedRectangle(cornerRadius: 6)
                    .fill(optionBackground)
            }
            .contentShape(
                RoundedRectangle(cornerRadius: 6)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

private struct PlaybackModeOptionRow: View {

    @Environment(AppController.self) private var appController
    let title: String
    let mode: PlaybackMode
    let playbackMode: PlaybackMode
    let onSelect: (PlaybackMode) -> Void

    @State private var isHovered = false

    private var isSelected: Bool {
        playbackMode == mode
    }

    private var optionBackground: Color {
        if appController.isEnhancedAnimationEnabled {
            if isSelected {
                return EnhancedPalette.hover(themeHex: appController.settings.animationThemeColorHex)
            }
            if isHovered {
                return EnhancedPalette.raised(themeHex: appController.settings.animationThemeColorHex)
            }
            return .clear
        }
        return Color.secondary.opacity(backgroundOpacity)
    }

    private var backgroundOpacity: Double {
        if isSelected {
            return 0.50
        }

        if isHovered {
            return 0.25
        }

        return 0.0
    }

    var body: some View {
        Button {
            onSelect(mode)
        } label: {
            HStack {
                GlowText(title)
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .background {
                RoundedRectangle(cornerRadius: 6)
                    .fill(optionBackground)
            }
            .contentShape(
                RoundedRectangle(cornerRadius: 6)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

private struct ResetButton: View {

    let action: () -> Void

    @State private var isHovered = false
    @State private var isActivated = false

    var body: some View {
        Button {
            action()
            withAnimation(.easeOut(duration: 0.08)) {
                isActivated = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                withAnimation(.easeOut(duration: 0.12)) {
                    isActivated = false
                }
            }
        } label: {
            Image(systemName: "arrow.counterclockwise")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.white)
                .frame(width: 32, height: 32)
                .background {
                    Circle()
                        .fill(isHovered || isActivated ? Color(rgbHex: 0x202020) : Color.black)
                }
                .overlay {
                    Circle()
                        .strokeBorder(Color.white.opacity(0.92), lineWidth: 1)
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.1)) { isHovered = hovering }
        }
        .help("Reset")
    }
}
