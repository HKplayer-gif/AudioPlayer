import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class CurrentTrackPresentationModel {
    private(set) var track: Track?
    private(set) var coverImage: NSImage?

    func load(
        url: URL?,
        duration: TimeInterval,
        libraryTracks: [Track]
    ) async {
        guard let url else {
            track = nil
            coverImage = nil
            return
        }

        let libraryTrack = libraryTracks.first {
            $0.id == url
        }

        // Publish a useful fallback immediately, before asynchronous metadata scanning.
        track = libraryTrack ?? Track(
            id: url,
            title: url.deletingPathExtension().lastPathComponent,
            artist: nil,
            album: nil,
            fileFormat: url.pathExtension.uppercased(),
            duration: duration,
            filePath: url
        )

        let scannedTrack = await LibraryScanner.scanFile(fileURL: url)

        guard !Task.isCancelled else {
            return
        }

        if let libraryTrack {
            if let scannedTrack {
                track = Track(
                    id: libraryTrack.id,
                    title: libraryTrack.title.isEmpty
                        ? scannedTrack.title
                        : libraryTrack.title,
                    artist: libraryTrack.artist ?? scannedTrack.artist,
                    album: libraryTrack.album ?? scannedTrack.album,
                    fileFormat: libraryTrack.fileFormat,
                    duration: libraryTrack.duration,
                    filePath: libraryTrack.filePath
                )
            } else {
                track = libraryTrack
            }
        } else {
            track = scannedTrack
        }

        // Preserve the prior presentation order: clear old artwork after metadata
        // scanning, then publish the new artwork when it is ready.
        coverImage = nil
        let loadedCover = await CoverLoader.load(from: url)

        guard !Task.isCancelled else {
            return
        }

        coverImage = loadedCover.flatMap {
            NSImage(data: $0.data)
        }
    }
}
