import SwiftUI
import AppKit
import UniformTypeIdentifiers
import Observation

struct AudioExportControl: View {
    let sourceURL: URL?
    let defaultBaseName: String?
    let algorithm: AudioProcessingAlgorithm
    let pitch: Double
    let speed: Double
    let volume: Double

    @State private var coordinator = AudioExportCoordinator()

    var body: some View {
        Button {
            coordinator.beginExport(
                sourceURL: sourceURL,
                defaultBaseName: defaultBaseName,
                algorithm: algorithm,
                pitch: pitch,
                speed: speed,
                volume: volume
            )
        } label: {
            Label(
                coordinator.isExporting ? "Exporting..." : "Export",
                systemImage: "square.and.arrow.up"
            )
        }
        .modifier(EnhancedToolbarButtonChrome(nativeBordered: true))
        .disabled(sourceURL == nil || coordinator.isExporting)
        .alert(
            coordinator.errorMessage == nil ? "Export Complete" : "Export Failed",
            isPresented: Binding(
                get: {
                    coordinator.errorMessage != nil
                    || coordinator.successMessage != nil
                },
                set: { visible in
                    if !visible {
                        coordinator.dismissResult()
                    }
                }
            )
        ) {
            Button("OK") {
                coordinator.dismissResult()
            }
        } message: {
            GlowText(coordinator.errorMessage ?? coordinator.successMessage ?? "")
        }
    }
}

@MainActor
@Observable
private final class AudioExportCoordinator {
    private(set) var isExporting = false
    private(set) var errorMessage: String?
    private(set) var successMessage: String?

    private var exportTask: Task<Void, Never>?

    func dismissResult() {
        errorMessage = nil
        successMessage = nil
    }

    func beginExport(
        sourceURL: URL?,
        defaultBaseName: String?,
        algorithm: AudioProcessingAlgorithm,
        pitch: Double,
        speed: Double,
        volume: Double
    ) {
        guard !isExporting, let sourceURL else { return }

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

        panel.nameFieldStringValue = "\(defaultBaseName ?? sourceURL.deletingPathExtension().lastPathComponent).wav"

        let formatPopup = NSPopUpButton(
            frame: NSRect(x: 0, y: 0, width: 220, height: 28)
        )
        formatPopup.addItems(withTitles: AudioExportFormat.allCases.map(\.displayName))
        formatPopup.selectItem(at: 0)

        let formatHandler = ExportFormatSelectionHandler(panel: panel)
        formatPopup.target = formatHandler
        formatPopup.action = #selector(ExportFormatSelectionHandler.formatChanged(_:))

        let accessory = NSStackView(
            frame: NSRect(x: 0, y: 0, width: 320, height: 36)
        )
        accessory.orientation = .horizontal
        accessory.spacing = 10
        accessory.addArrangedSubview(NSTextField(labelWithString: "Format:"))
        accessory.addArrangedSubview(formatPopup)
        panel.accessoryView = accessory
        panel.setContentSize(NSSize(width: 720, height: 500))

        guard panel.runModal() == .OK, let selectedURL = panel.url else {
            return
        }

        let formatIndex = formatPopup.indexOfSelectedItem
        guard AudioExportFormat.allCases.indices.contains(formatIndex) else {
            return
        }

        let format = AudioExportFormat.allCases[formatIndex]
        let destinationURL = selectedURL
            .deletingPathExtension()
            .appendingPathExtension(format.fileExtension)

        // Snapshot all processing parameters at confirmation time. Later playback
        // changes must not mutate an export that is already in progress.
        let exportPitch = pitch
        let exportSpeed = speed
        let exportVolume = volume
        let exportAlgorithm = algorithm

        isExporting = true
        dismissResult()

        // Retain the coordinator until the user-initiated export finishes.
        // Clearing exportTask on either terminal path releases this task cycle.
        exportTask = Task { @MainActor in
            do {
                try await Task.detached(priority: .userInitiated) {
                    try AudioExporter.export(
                        sourceURL: sourceURL,
                        destinationURL: destinationURL,
                        format: format,
                        algorithm: exportAlgorithm,
                        pitch: exportPitch,
                        speed: exportSpeed,
                        volume: exportVolume
                    )
                }.value

                self.isExporting = false
                self.successMessage = "\(destinationURL.lastPathComponent) was exported successfully."
                self.exportTask = nil
            } catch {
                self.isExporting = false
                self.errorMessage = error.localizedDescription
                self.exportTask = nil
            }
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
        panel.nameFieldStringValue = "\(baseName).\(formats[index].fileExtension)"
    }
}
