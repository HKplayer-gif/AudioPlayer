import Foundation
import Observation
import SwiftUI

struct ClickSparkBurst: Identifiable, Equatable {
    let id: UUID
    let position: CGPoint
    let timestamp: Date

    init(position: CGPoint, timestamp: Date = Date()) {
        id = UUID()
        self.position = position
        self.timestamp = timestamp
    }
}

@Observable @MainActor
final class PointerEffectsModel {
    var location: CGPoint?
    var clickBursts: [ClickSparkBurst] = []
    var isVisible = false

    @ObservationIgnored private var fadeClearTask: Task<Void, Never>?
    @ObservationIgnored private var burstRemovalTasks: [UUID: Task<Void, Never>] = [:]

    func scheduleFadeClear(for fadingLocation: CGPoint?) {
        fadeClearTask?.cancel()
        fadeClearTask = Task { @MainActor [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(180))
            } catch {
                return
            }
            guard let self, !Task.isCancelled else { return }
            if !self.isVisible, self.location == fadingLocation {
                self.location = nil
            }
            self.fadeClearTask = nil
        }
    }

    func scheduleBurstRemoval(_ burst: ClickSparkBurst) {
        burstRemovalTasks[burst.id]?.cancel()
        burstRemovalTasks[burst.id] = Task { @MainActor [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(520))
            } catch {
                return
            }
            guard let self, !Task.isCancelled else { return }
            self.clickBursts.removeAll { $0.id == burst.id }
            self.burstRemovalTasks[burst.id] = nil
        }
    }

    func reset() {
        fadeClearTask?.cancel()
        fadeClearTask = nil
        for task in burstRemovalTasks.values {
            task.cancel()
        }
        burstRemovalTasks.removeAll()
        location = nil
        clickBursts.removeAll()
        isVisible = false
    }
}
