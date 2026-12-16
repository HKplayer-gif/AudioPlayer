import SwiftUI

struct NowPlayingView: View {

    private enum NowPlayingSection: Hashable {
        case playlists
        case currentlyPlaying
        case pitchCycles
    }

    private let player: Player

    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle

    @State private var selectedSection: NowPlayingSection

    @State private var playbackTimeline: PlaybackTimelineModel
    @State private var waveformPresentation = WaveformPresentationModel()
    @State private var currentTrackPresentation = CurrentTrackPresentationModel()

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

        _playbackTimeline = State(initialValue: PlaybackTimelineModel(player: player))
    }

    var body: some View {
        VStack(spacing: 0) {

            if visualStyle.usesEnhancedAppearance {
                JellyRadioBar(
                    options: [
                        JellyRadioOption(value: NowPlayingSection.currentlyPlaying, title: "Current Playing"),
                        JellyRadioOption(value: NowPlayingSection.playlists, title: "Playlists"),
                        JellyRadioOption(value: NowPlayingSection.pitchCycles, title: "Pitch Cycles")
                    ],
                    selection: selectedSection,
                    isEnabled: visualStyle.effects.liquidGlassEnabled
                ) { section in
                    selectSection(section)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
            } else {
                NativeSectionSelector(
                    options: [
                        NativeSectionOption(value: NowPlayingSection.currentlyPlaying, title: "Currently Playing"),
                        NativeSectionOption(value: NowPlayingSection.playlists, title: "Playlists"),
                        NativeSectionOption(value: NowPlayingSection.pitchCycles, title: "Pitch Cycles")
                    ],
                    selection: selectedSection
                ) { section in
                    selectSection(section)
                }
            }

            Divider()

            Group {
                switch selectedSection {
                case .playlists:
                    PlaylistHomeView()

                case .currentlyPlaying:
                    CurrentlyPlayingSectionView(
                        player: player,
                        playbackTimeline: playbackTimeline,
                        waveformPresentation: waveformPresentation,
                        currentTrackPresentation: currentTrackPresentation
                    )

                case .pitchCycles:
                    PitchCyclesSectionView(coverImage: currentTrackPresentation.coverImage) {
                        CurrentTrackInfoView(
                            player: player,
                            track: currentTrackPresentation.track
                        )
                    }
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
        .onChange(of: appController.isWindowVisible) { _, _ in
            syncSpectrumMonitoring()
        }
        .onChange(of: visualStyle.usesEnhancedAppearance) { _, _ in
            syncSpectrumMonitoring()
        }
        .onChange(of: appController.playbackUIRefreshToken) { _, _ in
            playbackTimeline.update(
                from: player,
                isApplicationActive: appController.isVisualWorkAllowed
            )
        }
        .onChange(of: player.playbackSessionGeneration) { _, _ in
            // A direct replay of the same URL does not change currentTrackURL,
            // so URL-only observation would leave the previous progress anchor.
            playbackTimeline.resetForTrackChange(player: player)
        }
        .task(id: player.currentTrackURL) {
            playbackTimeline.resetForTrackChange(player: player)
            await currentTrackPresentation.load(
                url: player.currentTrackURL,
                duration: player.currentTrackDuration,
                libraryTracks: appController.library.tracks
            )
        }
        .task(id: waveformTaskID) {
            await waveformPresentation.load(
                url: player.currentTrackURL,
                isEnabled: visualStyle.usesEnhancedAppearance
            )
        }
    }

    private var waveformTaskID: String {
        "\(player.currentTrackURL?.absoluteString ?? "none")|\(visualStyle.usesEnhancedAppearance)"
    }

    private func selectSection(_ section: NowPlayingSection) {
        if selectedSection == .pitchCycles, section != .pitchCycles {
            appController.pitchCycles.restoreLastSaved()
        }
        selectedSection = section
    }

    private func syncSpectrumMonitoring() {
        player.setSpectrumVisualizationActive(
            selectedSection == .currentlyPlaying
            && appController.isVisualWorkAllowed
            && visualStyle.usesEnhancedAppearance
        )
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


}
