import LedgerDomain
import SwiftUI

/// Category and date filters. Changes apply at once, behind the sheet.
struct ActivityFilterView: View {
    @Bindable var model: ActivityViewModel
    let categories: [LedgerDomain.Category]

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Dates") {
                    dateRow("From", clear: "Clear From", value: $model.filter.from, range: fromRange)
                    dateRow("To", clear: "Clear To", value: $model.filter.through, range: throughRange)
                }
                Section("Category") {
                    ForEach(categories, id: \.id) { category in
                        categoryRow(category)
                    }
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Clear filters") { model.clearFilters() }
                        .disabled(!model.filter.isActive)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func categoryRow(_ category: LedgerDomain.Category) -> some View {
        let isSelected = model.filter.categoryID == category.id
        return Button {
            model.filter.categoryID = isSelected ? nil : category.id
        } label: {
            HStack(spacing: Metrics.spacing) {
                CategoryBadge(style: CategoryStyle(iconKey: category.iconKey, colorKey: category.colorKey))
                Text(verbatim: category.name)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // Each date limits the other, so a reversed range cannot be chosen.
    private var fromRange: ClosedRange<Date> {
        earliest...max(earliest, model.filter.through.map(date) ?? latest)
    }

    private var throughRange: ClosedRange<Date> {
        let lower = max(earliest, model.filter.from.map(date) ?? earliest)
        return lower...max(lower, latest)
    }

    private var earliest: Date {
        let components = DateComponents(year: LedgerFormat.earliestPickerYear, month: 1, day: 1)
        return model.format.calendar.date(from: components) ?? .distantPast
    }

    private var latest: Date {
        let components = DateComponents(year: LedgerDate.supportedYears.upperBound, month: 12, day: 31)
        return model.format.calendar.date(from: components) ?? .distantFuture
    }

    private func date(_ value: LedgerDate) -> Date {
        value.date(in: model.format.timeZone)
    }

    @ViewBuilder
    private func dateRow(
        _ title: LocalizedStringKey,
        clear: LocalizedStringKey,
        value: Binding<LedgerDate?>,
        range: ClosedRange<Date>
    ) -> some View {
        if let current = value.wrappedValue {
            HStack {
                DatePicker(
                    title,
                    selection: Binding(
                        get: { date(current) },
                        set: { value.wrappedValue = LedgerDate($0, timeZone: model.format.timeZone) }
                    ),
                    in: range,
                    displayedComponents: .date
                )
                .environment(\.calendar, model.format.calendar)
                .environment(\.timeZone, model.format.timeZone)
                Button(clear, systemImage: "xmark.circle.fill") { value.wrappedValue = nil }
                    .labelStyle(.iconOnly)
                    .frame(minWidth: Metrics.minimumTarget, minHeight: Metrics.minimumTarget)
                    .contentShape(.rect)
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)
            }
        } else {
            Button {
                let today = min(max(date(model.today), range.lowerBound), range.upperBound)
                value.wrappedValue = LedgerDate(today, timeZone: model.format.timeZone)
            } label: {
                LabeledContent(title) { Text("Any date") }
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }
}
