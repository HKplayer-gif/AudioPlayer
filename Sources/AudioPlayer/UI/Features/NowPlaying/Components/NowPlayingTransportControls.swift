import SwiftUI

struct NowPlayingTransportControls: View {
    enum Group {
        case primary
        case secondary
    }

    let player: Player
    let group: Group

    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle

    @ViewBuilder
    var body: some View {
        switch group {
        case .primary:
            primaryControls
        case .secondary:
            secondaryControls
        }
    }

    private var primaryControls: some View {
        HStack(spacing: visualStyle.usesEnhancedAppearance ? 24 : 40) {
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
        .foregroundStyle(visualStyle.usesEnhancedAppearance ? Color.white : Color.primary)
        .tint(visualStyle.usesEnhancedAppearance ? .white : nil)
    }

    private var secondaryControls: some View {
        HStack(alignment: .center, spacing: 12) {
            if appController.settings.showEffectToggleStateInCurrentPlayingTab {
                ScreenEffectBeatRateControl()
                ScreenEffectControl()
            }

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

            AudioExportControl(
                sourceURL: player.currentTrackURL,
                defaultBaseName: appController.library.tracks.first {
                    $0.id == player.currentTrackURL && !$0.title.isEmpty
                }?.title,
                algorithm: appController.settings.audioProcessingAlgorithm,
                pitch: player.pitch,
                speed: player.speed,
                volume: player.volume
            )

        }
        .frame(maxWidth: .infinity)
        .foregroundStyle(visualStyle.usesEnhancedAppearance ? Color.white : Color.primary)
        .tint(visualStyle.usesEnhancedAppearance ? .white : nil)
    }


    private func togglePlayPause() {
        player.togglePlayPause()
    }

    private func replay() {
        do {
            try player.restart()
        } catch {
            NSLog("Audio Player replay failed: %@", String(describing: error))
        }
    }
}
