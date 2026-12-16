import SwiftUI

struct ListTransition<Item: Identifiable, RowContent: View>: View {
    let items: [Item]
    let isInteractionEnabled: (Item) -> Bool
    let isRapidScrolling: Bool
    let rowContent: (Item, Int) -> RowContent
    let transitionID: UUID

    private let rowDelay: UInt64 = 25_000_000
    private let animationDuration: UInt64 = 250_000_000

    @State private var appearedIDs: Set<Item.ID> = []
    @State private var interactiveIDs: Set<Item.ID> = []
    @State private var startedTransitionID: UUID?
    @State private var appearanceTask: Task<Void, Never>?
    @State private var interactionTasks: [Item.ID: Task<Void, Never>] = [:]

    init(
        items: [Item],
        isInteractionEnabled: @escaping (Item) -> Bool,
        isRapidScrolling: Bool,
        transitionID: UUID,
        @ViewBuilder rowContent: @escaping (Item, Int) -> RowContent
    ) {
        self.items = items
        self.isInteractionEnabled = isInteractionEnabled
        self.isRapidScrolling = isRapidScrolling
        self.transitionID = transitionID
        self.rowContent = rowContent
    }

    var body: some View {
        ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
            rowContent(item, index)
                .opacity(appearedIDs.contains(item.id) ? 1 : 0)
                .offset(y: appearedIDs.contains(item.id) ? 0 : 16)
                .allowsHitTesting(
                    isInteractionEnabled(item) && interactiveIDs.contains(item.id)
                )
        }
        .onChange(of: transitionID) {
            resetTransition()
            startTransition()
        }
        .onChange(of: isRapidScrolling) {
            guard isRapidScrolling else { return }
            accelerateRemainingRows()
        }
        .onAppear {
            startTransition()
        }
        .onDisappear {
            cancelScheduledTasks()
            appearedIDs.removeAll()
            interactiveIDs.removeAll()
            startedTransitionID = nil
        }
    }

    private func cancelScheduledTasks() {
        cancelAppearanceTask()
        interactionTasks.values.forEach { $0.cancel() }
        interactionTasks.removeAll()
    }

    private func cancelAppearanceTask() {
        appearanceTask?.cancel()
        appearanceTask = nil
    }

    private func resetTransition() {
        cancelScheduledTasks()
        appearedIDs.removeAll()
        interactiveIDs.removeAll()
        startedTransitionID = nil
    }

    private func startTransition() {
        guard startedTransitionID != transitionID, !items.isEmpty else { return }
        startedTransitionID = transitionID
        let activeTransitionID = transitionID

        let rowSchedule = items.enumerated().map { index, item -> (Item, UInt64) in
            let delay: UInt64
            switch index {
            case 0..<25:
                delay = rowDelay * UInt64(index)
            case 25..<100:
                delay = rowDelay * 24 + 5_000_000 * UInt64(index - 24)
            default:
                delay = rowDelay * 24 + 5_000_000 * 75
            }
            return (item, delay)
        }

        appearanceTask = Task { @MainActor in
            var previousDelay: UInt64 = 0
            for (item, dueTime) in rowSchedule {
                let delay = dueTime > previousDelay ? dueTime - previousDelay : 0
                previousDelay = dueTime

                if delay > 0 {
                    do {
                        try await Task.sleep(nanoseconds: delay)
                    } catch {
                        return
                    }
                }

                guard !Task.isCancelled,
                      self.startedTransitionID == activeTransitionID else { return }
                guard !self.appearedIDs.contains(item.id) else { continue }
                self.startRowAnimation(item, transitionID: activeTransitionID)
            }
            self.appearanceTask = nil
        }
    }

    private func startRowAnimation(_ item: Item, transitionID activeTransitionID: UUID) {
        _ = withAnimation(.easeOut(duration: 0.25)) {
            appearedIDs.insert(item.id)
        }

        interactionTasks[item.id]?.cancel()
        interactionTasks[item.id] = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: animationDuration)
            } catch {
                return
            }
            guard !Task.isCancelled,
                  startedTransitionID == activeTransitionID else { return }
            interactiveIDs.insert(item.id)
            interactionTasks[item.id] = nil
        }
    }

    private func accelerateRemainingRows() {
        guard startedTransitionID == transitionID else { return }
        cancelAppearanceTask()

        let activeTransitionID = transitionID
        for item in items where !appearedIDs.contains(item.id) {
            startRowAnimation(item, transitionID: activeTransitionID)
        }
    }
}
