import SwiftUI
import UIKit

/// Wraps `UICalendarView` for browsing Hukamnama history: a native month
/// calendar (paging, Dynamic Type, dark mode, and accessibility all "for
/// free") with a dot decoration on days that have a verified Hukamnama.
///
/// Every day is identified by its plain "yyyy-MM-dd" `DateComponents`
/// (year/month/day only, no timezone attached) so it matches exactly what a
/// calendar grid shows regardless of the device's timezone; `HukamnamaDay`
/// is only used at the edges to convert to/from the Amritsar-anchored `Date`
/// the rest of the app works with.
struct MonthCalendarView: UIViewRepresentable {
    var availableDateKeys: Set<String>
    var maximumDate: Date
    var selectedDate: Date
    var onVisibleMonthChange: (String) -> Void
    var onSelect: (Date) -> Void

    func makeUIView(context: Context) -> UICalendarView {
        let calendarView = UICalendarView()
        calendarView.backgroundColor = .clear
        calendarView.tintColor = UIColor(NitVaakTheme.moss)
        calendarView.fontDesign = .serif
        calendarView.availableDateRange = DateInterval(start: .distantPast, end: maximumDate)
        calendarView.delegate = context.coordinator
        let selection = UICalendarSelectionSingleDate(delegate: context.coordinator)
        calendarView.selectionBehavior = selection
        return calendarView
    }

    func updateUIView(_ uiView: UICalendarView, context: Context) {
        context.coordinator.parent = self
        uiView.availableDateRange = DateInterval(start: .distantPast, end: maximumDate)
        if let selection = uiView.selectionBehavior as? UICalendarSelectionSingleDate {
            selection.setSelected(context.coordinator.components(for: selectedDate), animated: false)
        }
        uiView.reloadDecorations(forDateComponents: context.coordinator.decoratedComponents, animated: true)
    }

    /// `UICalendarView` lays out its own month grid, weekday header, and
    /// navigation controls internally — imposing an arbitrary fixed height
    /// from SwiftUI fights that Auto Layout and lets the real content
    /// overflow the given frame instead of being contained by it. Asking the
    /// view for its own fitting size keeps it exactly as tall as it needs to
    /// be for the current month.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UICalendarView, context: Context) -> CGSize? {
        let width = proposal.width ?? uiView.intrinsicContentSize.width
        return uiView.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    final class Coordinator: NSObject, UICalendarViewDelegate, UICalendarSelectionSingleDateDelegate {
        var parent: MonthCalendarView
        // Every `Date` this coordinator converts to components (`selectedDate`,
        // and dates from `HukamnamaDay.date(from:)`) is anchored at Amritsar
        // midnight. Extracting y/m/d with any other timezone (the default here
        // is the device's) shifts the result back a day whenever the device is
        // west of India — the calendar would highlight/decorate the day before
        // the one actually selected.
        private var calendar: Calendar = {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = HukamnamaDay.timeZone
            return calendar
        }()

        init(parent: MonthCalendarView) {
            self.parent = parent
        }

        var decoratedComponents: [DateComponents] {
            parent.availableDateKeys.compactMap { key in
                guard let date = HukamnamaDay.date(from: key) else { return nil }
                return components(for: date)
            }
        }

        func components(for date: Date) -> DateComponents {
            calendar.dateComponents([.year, .month, .day], from: date)
        }

        func calendarView(_ calendarView: UICalendarView, decorationFor dateComponents: DateComponents) -> UICalendarView.Decoration? {
            guard let key = dayKey(from: dateComponents), parent.availableDateKeys.contains(key) else { return nil }
            return .default(color: UIColor(NitVaakTheme.gold), size: .small)
        }

        func calendarView(_ calendarView: UICalendarView, didChangeVisibleDateComponentsFrom previousDateComponents: DateComponents) {
            guard let monthKey = monthKey(from: calendarView.visibleDateComponents) else { return }
            parent.onVisibleMonthChange(monthKey)
        }

        func dateSelection(_ selection: UICalendarSelectionSingleDate, didSelectDate dateComponents: DateComponents?) {
            guard let dateComponents, let key = dayKey(from: dateComponents), let date = HukamnamaDay.date(from: key) else { return }
            parent.onSelect(date)
        }

        private func dayKey(from components: DateComponents) -> String? {
            guard let year = components.year, let month = components.month, let day = components.day else { return nil }
            return String(format: "%04d-%02d-%02d", year, month, day)
        }

        private func monthKey(from components: DateComponents) -> String? {
            guard let year = components.year, let month = components.month else { return nil }
            return String(format: "%04d-%02d", year, month)
        }
    }
}
