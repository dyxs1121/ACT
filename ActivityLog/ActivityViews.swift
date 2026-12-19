import SwiftUI

private enum ActivityFilter: String, CaseIterable, Identifiable, Hashable {
    case all
    case incomplete
    case completed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "全部"
        case .incomplete: return "未完成"
        case .completed: return "已完成"
        }
    }
}

struct ActivityListView: View {
    @ObservedObject var store: AppStore
    @State private var selectedMonth = MonthSelection.current
    @State private var showMonthPicker = false
    @State private var showAdd = false
    @State private var showHistory = false
    @State private var editingActivity: Activity?
    @State private var progressActivity: Activity?
    @State private var searchText = ""
    @State private var filter: ActivityFilter = .all

    private var monthActivities: [Activity] {
        store.activities(for: selectedMonth)
    }

    private var completedCount: Int {
        monthActivities.filter { $0.isCompleted }.count
    }

    private var incompleteCount: Int {
        monthActivities.count - completedCount
    }

    private var visibleActivities: [Activity] {
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return monthActivities.filter { activity in
            let matchesFilter: Bool
            switch filter {
            case .all: matchesFilter = true
            case .incomplete: matchesFilter = !activity.isCompleted
            case .completed: matchesFilter = activity.isCompleted
            }
            let matchesKeyword = keyword.isEmpty || activity.title.localizedCaseInsensitiveContains(keyword)
            return matchesFilter && matchesKeyword
        }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                Button {
                    showMonthPicker = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "calendar")
                        Text(selectedMonth.title)
                            .font(.body.weight(.semibold))
                        Image(systemName: "chevron.down")
                            .font(.caption)
                    }
                    .foregroundColor(.primary)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 11)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(Capsule())
                }
                .padding(.top, 8)
                .padding(.bottom, 10)

                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        TextField("搜索活动关键词", text: $searchText)
                            .disableAutocorrection(true)
                        if !searchText.isEmpty {
                            Button {
                                searchText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("清空搜索")
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                    Picker("显示活动", selection: $filter) {
                        ForEach(ActivityFilter.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()

                    Text("已完成 \(completedCount) · 未完成 \(incompleteCount)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 8)

                if visibleActivities.isEmpty {
                    Spacer()
                    VStack(spacing: 14) {
                        Image(systemName: "checklist")
                            .font(.system(size: 42, weight: .light))
                            .foregroundColor(.secondary)
                        Text(monthActivities.isEmpty ? "本月还没有活动" : "没有符合条件的活动")
                            .foregroundColor(.secondary)
                        if monthActivities.isEmpty {
                            Button("添加活动") { showAdd = true }
                                .buttonStyle(.borderedProminent)
                        }
                    }
                    Spacer()
                } else {
                    List {
                        ForEach(visibleActivities) { activity in
                            ActivityCardView(
                                activity: activity,
                                action: { editingActivity = activity },
                                onAddProgress: { progressActivity = activity }
                            )
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                            .listRowBackground(Color.clear)
                        }
                        .onDelete { offsets in
                            let ids = Set(offsets.compactMap {
                                visibleActivities.indices.contains($0) ? visibleActivities[$0].id : nil
                            })
                            store.deleteActivities(ids: ids)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("活动")
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        showHistory = true
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                    .accessibilityLabel("历史添加记录")

                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("添加活动")
                }
            }
        }
        .navigationViewStyle(.stack)
        .sheet(isPresented: $showMonthPicker) {
            MonthPickerView(selection: $selectedMonth)
        }
        .sheet(isPresented: $showAdd) {
            ActivityEditorView(month: selectedMonth, activity: nil) { title, target, progress, unit in
                store.addActivity(title: title, target: target, progress: progress, unit: unit, month: selectedMonth)
            }
        }
        .sheet(isPresented: $showHistory) {
            ActivityHistoryView(activities: store.activities) { template in
                store.addToMonth(template, month: selectedMonth)
            }
        }
        .sheet(item: $editingActivity) { activity in
            ActivityEditorView(month: selectedMonth, activity: activity) { title, target, progress, unit in
                var updated = activity
                updated.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
                updated.target = target
                updated.progress = progress
                updated.unit = unit.trimmingCharacters(in: .whitespacesAndNewlines)
                store.updateActivity(updated)
            }
        }
        .sheet(item: $progressActivity) { activity in
            QuickProgressView(activity: activity) { increment in
                var updated = activity
                updated.progress += increment
                store.updateActivity(updated)
            }
        }
    }
}

private struct ActivityCardView: View {
    let activity: Activity
    let action: () -> Void
    let onAddProgress: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Text(activity.title)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .lineLimit(2)
                Spacer()
                if activity.isCompleted {
                    Label("已完成", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.green)
                } else {
                    Text("进行中")
                        .font(.subheadline)
                        .foregroundColor(.blue)
                }
                Button(action: onAddProgress) {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.blue)
                        .frame(width: 32, height: 32)
                        .background(Color.blue.opacity(0.12))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("添加进度")
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(.systemGray5))
                    RoundedRectangle(cornerRadius: 4)
                        .fill(activity.isCompleted ? Color.green : Color.blue)
                        .frame(width: geometry.size.width * CGFloat(activity.completionRatio))
                }
            }
            .frame(height: 8)

            HStack {
                Text("进度  \(Formatting.numberString(activity.progress)) / \(Formatting.numberString(activity.target))\(activity.unit.isEmpty ? "" : " \(activity.unit)")")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(Int(activity.completionRatio * 100))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onTapGesture(perform: action)
    }
}

private struct QuickProgressView: View {
    @Environment(\.dismiss) private var dismiss
    @FocusState private var inputFocused: Bool
    let activity: Activity
    let onSave: (Double) -> Void
    @State private var incrementText = ""

    private var unitSuffix: String {
        activity.unit.isEmpty ? "" : " \(activity.unit)"
    }

    private var incrementValue: Double {
        let text = incrementText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        return Double(text) ?? 0
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("活动")) {
                    Text(activity.title)
                }
                Section(header: Text("当前进度")) {
                    Text("\(Formatting.numberString(activity.progress)) / \(Formatting.numberString(activity.target))\(unitSuffix)")
                }
                Section(
                    header: Text("本次增加"),
                    footer: Text(
                        incrementText.isEmpty
                            ? "输入本次要增加的金额或次数"
                            : "添加后：\(Formatting.numberString(activity.progress + incrementValue))\(unitSuffix)"
                    )
                ) {
                    HStack {
                        TextField("输入金额或次数", text: $incrementText)
                            .keyboardType(.decimalPad)
                            .focused($inputFocused)
                        if !activity.unit.isEmpty {
                            Text(activity.unit)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    inputFocused = true
                }
            }
            .navigationTitle("添加进度")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("添加") {
                        let value = incrementValue
                        guard value > 0 else { return }
                        onSave(value)
                        dismiss()
                    }
                    .disabled(incrementValue <= 0)
                }
            }
        }
    }
}

private struct MonthPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selection: MonthSelection
    private var years: [Int] {
        let current = Calendar.current.component(.year, from: Date())
        return Array((current - 20)...(current + 20))
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 12) {
                Text("选择活动所属年月")
                    .font(.headline)
                    .padding(.top, 24)

                HStack(spacing: 0) {
                    Picker("年份", selection: $selection.year) {
                        ForEach(years, id: \.self) { year in
                            Text("\(year)年").tag(year)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(maxWidth: .infinity)

                    Picker("月份", selection: $selection.month) {
                        ForEach(1...12, id: \.self) { month in
                            Text("\(month)月").tag(month)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(maxWidth: .infinity)
                }
                .labelsHidden()
                Spacer()
            }
            .navigationTitle("选择年月")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}

private struct ActivityEditorView: View {
    @Environment(\.dismiss) private var dismiss
    let month: MonthSelection
    let activity: Activity?
    let onSave: (String, Double, Double, String) -> Void

    @State private var title: String
    @State private var target: Double
    @State private var progress: Double
    @State private var unit: String

    init(month: MonthSelection, activity: Activity?, onSave: @escaping (String, Double, Double, String) -> Void) {
        self.month = month
        self.activity = activity
        self.onSave = onSave
        _title = State(initialValue: activity?.title ?? "")
        _target = State(initialValue: activity?.target ?? 0)
        _progress = State(initialValue: activity?.progress ?? 0)
        _unit = State(initialValue: activity?.unit ?? "")
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && target > 0 && progress >= 0
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("所属月份")) {
                    Text(month.title)
                        .foregroundColor(.secondary)
                }
                Section(header: Text("活动内容")) {
                    TextField("例如：本月储蓄", text: $title)
                }
                Section(header: Text("活动完成条件"), footer: Text("当前进度达到完成条件后，活动会自动标记为已完成。")) {
                    HStack {
                        Text("完成条件")
                        Spacer()
                        TextField("必填", value: $target, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    TextField("单位（可选，如：元、次）", text: $unit)
                }
                Section(header: Text("当前进度")) {
                    TextField("填写金额或次数", value: $progress, format: .number)
                        .keyboardType(.decimalPad)
                }
            }
            .navigationTitle(activity == nil ? "添加活动" : "编辑进度")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(title, target, progress, unit)
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}

private struct ActivityHistoryView: View {
    @Environment(\.dismiss) private var dismiss
    let activities: [Activity]
    let onSelect: (Activity) -> Void

    private var sortedActivities: [Activity] {
        activities.sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        NavigationView {
            Group {
                if sortedActivities.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "clock")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        Text("暂无历史活动")
                            .foregroundColor(.secondary)
                    }
                } else {
                    List(sortedActivities) { activity in
                        Button {
                            onSelect(activity)
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(activity.title)
                                        .foregroundColor(.primary)
                                    Text("完成条件：\(Formatting.numberString(activity.target))\(activity.unit.isEmpty ? "" : " \(activity.unit)") · \(activity.year)年\(activity.month)月")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Text("添加")
                                    .font(.subheadline.weight(.semibold))
                            }
                        }
                    }
                }
            }
            .navigationTitle("历史添加记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}
