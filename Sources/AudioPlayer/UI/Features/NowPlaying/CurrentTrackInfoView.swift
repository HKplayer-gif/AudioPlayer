import SwiftUI

struct CurrentTrackInfoView: View {
    @Environment(AppController.self) private var appController
    @Environment(\.visualStyleContext) private var visualStyle

    let player: Player
    let track: Track?

    private var revealKey: String {
        player.currentTrackURL?.absoluteString ?? "no-track"
    }

    private func metadataValue(_ value: String?) -> String {
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "Unknown" : trimmed
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            CurrentPlayingSplitText(text: track?.title ?? player.currentTrackURL?.deletingPathExtension().lastPathComponent ?? "No Track Playing", maxLines: 2, revealDelay: 0, revealKey: revealKey)
                .modifier(EnhancedTextGlow())
                .font(.title2)
                .fontWeight(.semibold)
                .lineLimit(2)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    CurrentPlayingSplitText(text: "Artist:", revealDelay: 0.25, revealKey: revealKey)
                        .modifier(EnhancedTextGlow())
                        .font(.body)
                        .foregroundStyle(.secondary)

                    CurrentPlayingSplitText(text: metadataValue(track?.artist), revealDelay: 0.25, revealKey: revealKey)
                        .modifier(EnhancedTextGlow())
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                HStack(spacing: 4) {
                    CurrentPlayingSplitText(text: "Album:", revealDelay: 0.50, revealKey: revealKey)
                        .modifier(EnhancedTextGlow())
                        .font(.body)
                        .foregroundStyle(.secondary)

                    CurrentPlayingSplitText(text: metadataValue(track?.album), revealDelay: 0.50, revealKey: revealKey)
                        .modifier(EnhancedTextGlow())
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                if appController.settings.bpmKeyEnabled {
                    HStack(spacing: 4) {
                        CurrentPlayingSplitText(text: "Key:", revealDelay: 0.75, revealKey: revealKey)
                            .modifier(EnhancedTextGlow())
                            .font(.body)
                            .foregroundStyle(.secondary)

                        CurrentPlayingSplitText(
                            text: appController.bpmKeyAnalysisResult.map {
                                "\($0.key) \($0.scale.capitalized)"
                            } ?? appController.bpmKeyAnalysisStatus.displayMessage,
                            revealDelay: 0.75,
                            revealKey: revealKey
                        )
                        .modifier(EnhancedTextGlow())
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    }

                    HStack(spacing: 4) {
                        CurrentPlayingSplitText(text: "BPM:", revealDelay: 1.00, revealKey: revealKey)
                            .modifier(EnhancedTextGlow())
                            .font(.body)
                            .foregroundStyle(.secondary)

                        CurrentPlayingReveal(revealKey: revealKey, delay: 1.00) { isRevealed in
                            Group {
                                if let result = appController.bpmKeyAnalysisResult {
                                    if visualStyle.usesEnhancedAppearance {
                                        HStack(spacing: 2) {
                                            CountUpNumberText(
                                                value: result.bpm * player.speed,
                                                initialDelay: 0,
                                                isRevealed: isRevealed
                                            )
                                            if abs(player.speed - 1.0) >= 0.0001 {
                                                Text("(")
                                                CountUpNumberText(
                                                    value: result.bpm,
                                                    initialDelay: 0,
                                                    isRevealed: isRevealed
                                                )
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


            }
        }
    }
}
