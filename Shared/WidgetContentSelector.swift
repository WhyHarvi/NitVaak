import Foundation

struct WidgetContentSelector: Sendable {
    private let store: GurbaniWidgetStore

    init(store: GurbaniWidgetStore = GurbaniWidgetStore()) {
        self.store = store
    }

    func content(
        for size: GurbaniWidgetSize,
        date: Date,
        frequency: RotationFrequency = .daily
    ) -> ShortGurbani? {
        let suitable = store.all().filter { entry in
            isSuitable(.short(entry), for: size)
                && (size != .lockScreen || entry.length == .veryShort)
        }
        guard !suitable.isEmpty else { return nil }
        let period = RotationSchedule.periodIndex(for: date, frequency: frequency)
        let index = ((period % suitable.count) + suitable.count) % suitable.count
        return suitable[index]
    }
}
