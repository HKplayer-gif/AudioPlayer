import AppKit
import Darwin
import Dispatch
import Foundation

/// Low-frequency diagnostics for investigating audio/UI contention.
/// The audio render callback itself only updates lock-free counters in the C bridge.
@MainActor
final class AudioDiagnosticsProbe {
    static let shared = AudioDiagnosticsProbe()

    private weak var player: Player?
    private let ioQueue = DispatchQueue(label: "com.audioplayer.diagnostics-log", qos: .utility)
    private var timer: Timer?
    private var memoryPressureSource: DispatchSourceMemoryPressure?
    private var pointerEventCount: UInt64 = 0
    private var maximumPointerHandlerNanoseconds: UInt64 = 0
    private var lastPointerEventNanoseconds: UInt64 = 0
    private var maximumPointerIntervalNanoseconds: UInt64 = 0
    private var animationEnabled = false
    private var activeSection = "unknown"

    static var logURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/AudioPlayer/AudioDiagnostics.log")
    }

    private init() {}

    func start(player: Player) {
        guard timer == nil else { return }
        self.player = player
        do {
            try FileManager.default.createDirectory(
                at: Self.logURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown"
            let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "unknown"
            append("\n=== Audio Diagnostics session started: \(ISO8601DateFormatter().string(from: Date())) version=\(version) build=\(build) ===\n")
        } catch {
            NSLog("Audio Player diagnostics log could not be created: %@", String(describing: error))
        }

        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.writeSnapshot() }
        }
        timer?.tolerance = 1

        let source = DispatchSource.makeMemoryPressureSource(
            eventMask: [.warning, .critical],
            queue: .main
        )
        source.setEventHandler { [weak self] in
            guard let self else { return }
            self.append("\(ISO8601DateFormatter().string(from: Date())) MEMORY_PRESSURE eventMask=\(source.data)\n")
        }
        memoryPressureSource = source
        source.resume()
        writeSnapshot()
    }

    func recordUIState(animationEnabled: Bool, section: String) {
        self.animationEnabled = animationEnabled
        self.activeSection = section
    }

    func recordPointerUpdate(durationNanoseconds: UInt64) {
        pointerEventCount &+= 1
        maximumPointerHandlerNanoseconds = max(maximumPointerHandlerNanoseconds, durationNanoseconds)
        let now = DispatchTime.now().uptimeNanoseconds
        if lastPointerEventNanoseconds > 0 {
            maximumPointerIntervalNanoseconds = max(
                maximumPointerIntervalNanoseconds,
                now &- lastPointerEventNanoseconds
            )
        }
        lastPointerEventNanoseconds = now
    }

    func openLog() {
        do {
            try FileManager.default.createDirectory(
                at: Self.logURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            ioQueue.sync {
                if !FileManager.default.fileExists(atPath: Self.logURL.path) {
                    try? Data("Audio Player diagnostics log\n".utf8).write(to: Self.logURL)
                }
            }
            NSWorkspace.shared.open(Self.logURL)
        } catch {
            NSLog("Audio Player diagnostics log could not be opened: %@", String(describing: error))
        }
    }

    private func writeSnapshot() {
        var usage = rusage()
        let usageResult = getrusage(RUSAGE_SELF, &usage)
        let residentPeakBytes = usageResult == 0 ? UInt64(max(usage.ru_maxrss, 0)) : 0
        var vmInfo = task_vm_info_data_t()
        var vmInfoCount = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let vmInfoResult = withUnsafeMutablePointer(to: &vmInfo) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(vmInfoCount)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &vmInfoCount)
            }
        }
        let physicalFootprintBytes = vmInfoResult == KERN_SUCCESS ? UInt64(vmInfo.phys_footprint) : 0
        let audio = player?.audioTapDiagnosticsSnapshot()
        let now = ISO8601DateFormatter().string(from: Date())
        let line = String(
            format: "%@ SNAPSHOT rss_peak=%.1fMB physical_footprint=%.1fMB physical_ram=%.1fGB thermal=%@ pointer_events=%llu pointer_handler_max=%.3fms pointer_interval_max=%.1fms audio_tap_callbacks=%llu audio_tap_callback_max=%.3fms audio_tap_late_intervals=%llu audio_tap_interval_max=%.1fms analysis_dropped_frames=%llu playback_state=%@ processing_mode=%@ processing_algorithm=%@ animation=%@ section=%@\n",
            now,
            Double(residentPeakBytes) / 1_048_576,
            Double(physicalFootprintBytes) / 1_048_576,
            Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824,
            String(describing: ProcessInfo.processInfo.thermalState),
            pointerEventCount,
            Double(maximumPointerHandlerNanoseconds) / 1_000_000,
            Double(maximumPointerIntervalNanoseconds) / 1_000_000,
            audio?.callbackCount ?? 0,
            Double(audio?.maxCallbackDurationNanoseconds ?? 0) / 1_000_000,
            audio?.lateIntervals ?? 0,
            Double(audio?.maxIntervalNanoseconds ?? 0) / 1_000_000,
            audio?.analysisDroppedFrames ?? 0,
            audio?.playbackState ?? "unknown",
            audio?.processingMode ?? "unknown",
            audio?.processingAlgorithm ?? "unknown",
            animationEnabled ? "on" : "off",
            activeSection
        )
        append(line)
        pointerEventCount = 0
        maximumPointerHandlerNanoseconds = 0
        maximumPointerIntervalNanoseconds = 0
    }

    private func append(_ line: String) {
        let url = Self.logURL
        let data = Data(line.utf8)
        ioQueue.async {
            do {
                try FileManager.default.createDirectory(
                    at: url.deletingLastPathComponent(),
                    withIntermediateDirectories: true
                )
                if FileManager.default.fileExists(atPath: url.path) {
                    let handle = try FileHandle(forWritingTo: url)
                    try handle.seekToEnd()
                    try handle.write(contentsOf: data)
                    try handle.close()
                } else {
                    try data.write(to: url, options: .atomic)
                }
            } catch {
                NSLog("Audio Player diagnostics write failed: %@", String(describing: error))
            }
        }
    }
}
