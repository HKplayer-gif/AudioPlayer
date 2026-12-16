import Foundation
import Darwin

enum FileAvailability: Equatable {
    case available
    case confirmedMissing
    case temporarilyUnavailable

    static func isDirectory(_ url: URL) -> Bool? {
        let path = resolveSymlinks(in: url.standardizedFileURL.path)
        var info = stat()
        let result = path.withCString { stat($0, &info) }
        guard result == 0 else { return nil }
        return (info.st_mode & S_IFMT) == S_IFDIR
    }

    static func check(_ url: URL) -> FileAvailability {
        // Resolve existing symlink components manually. Foundation's resolver
        // can leave a broken symlinked parent lexical when its target volume
        // is unmounted, which would otherwise look like a missing local path.
        let path = resolveSymlinks(in: url.standardizedFileURL.path)
        var info = stat()
        let result = path.withCString { stat($0, &info) }

        if result == 0 {
            let requiredAccess = (info.st_mode & S_IFMT) == S_IFDIR
                ? R_OK | X_OK
                : R_OK
            return access(path, requiredAccess) == 0
                ? .available
                : .temporarilyUnavailable
        }

        guard errno == ENOENT || errno == ENOTDIR else {
            return .temporarilyUnavailable
        }

        // macOS normally mounts removable volumes under /Volumes. If the
        // expected mount point is absent, the path is not evidence of deletion.
        if isUnmountedVolumePath(path) {
            return .temporarilyUnavailable
        }

        guard hasAccessibleExistingAncestor(of: path) else {
            return .temporarilyUnavailable
        }

        return .confirmedMissing
    }

    private static func resolveSymlinks(in path: String) -> String {
        var pending = pathComponents(of: path)
        var current = ""
        var depth = 0

        while !pending.isEmpty {
            let component = pending.removeFirst()
            let candidate = current.isEmpty ? "/" + component : current + "/" + component
            var info = stat()
            let result = candidate.withCString { lstat($0, &info) }

            if result == 0, (info.st_mode & S_IFMT) == S_IFLNK {
                var buffer = [CChar](repeating: 0, count: 4096)
                let count = candidate.withCString { pathPointer in
                    buffer.withUnsafeMutableBufferPointer { pointer in
                        readlink(pathPointer, pointer.baseAddress!, pointer.count)
                    }
                }
                guard count >= 0 else { return candidate }

                let target = String(
                    decoding: buffer.prefix(Int(count)).map { UInt8(bitPattern: $0) },
                    as: UTF8.self
                )
                let targetPath = target.hasPrefix("/")
                    ? target
                    : (current.isEmpty ? "/" : current + "/") + target
                let suffix = pending.isEmpty ? "" : "/" + pending.joined(separator: "/")
                let combinedPath = normalizePath(targetPath + suffix)

                depth += 1
                guard depth <= 32 else { return combinedPath }
                pending = pathComponents(of: combinedPath)
                current = ""
            } else {
                current = candidate
            }
        }

        return current.isEmpty ? "/" : current
    }

    private static func pathComponents(of path: String) -> [String] {
        normalizePath(path)
            .split(separator: "/")
            .map(String.init)
    }

    private static func normalizePath(_ path: String) -> String {
        var components: [String] = []
        for component in path.split(separator: "/") {
            switch component {
            case ".":
                continue
            case "..":
                if !components.isEmpty { components.removeLast() }
            default:
                components.append(String(component))
            }
        }
        return "/" + components.joined(separator: "/")
    }

    private static func isUnmountedVolumePath(_ path: String) -> Bool {
        let prefix = "/Volumes/"
        guard path.hasPrefix(prefix) else { return false }

        let remainder = path.dropFirst(prefix.count)
        guard let volumeName = remainder.split(separator: "/").first else {
            return false
        }

        let expectedMountPath = prefix + volumeName
        let mountedPaths = FileManager.default.mountedVolumeURLs(
            includingResourceValuesForKeys: nil,
            options: []
        )?.map { $0.standardizedFileURL.path }

        guard let mountedPaths else { return true }
        return !mountedPaths.contains(expectedMountPath)
    }

    private static func hasAccessibleExistingAncestor(of path: String) -> Bool {
        var candidate = URL(fileURLWithPath: path).deletingLastPathComponent()

        while true {
            var info = stat()
            let result = candidate.path.withCString { stat($0, &info) }

            if result == 0 {
                guard (info.st_mode & S_IFMT) == S_IFDIR else {
                    return false
                }
                return access(candidate.path, R_OK | X_OK) == 0
            }

            guard errno == ENOENT || errno == ENOTDIR else {
                return false
            }

            let parent = candidate.deletingLastPathComponent()
            guard parent.path != candidate.path else { return false }
            candidate = parent
        }
    }
}
