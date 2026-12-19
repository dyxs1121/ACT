import SwiftUI

struct RecordBookListView: View {
    @ObservedObject var store: AppStore
    @State private var showAdd = false
    @State private var deletingBook: RecordBook?

    var body: some View {
        NavigationView {
            Group {
                if store.books.isEmpty {
                    VStack(spacing: 14) {
                        Spacer()
                        Image(systemName: "tablecells")
                            .font(.system(size: 42, weight: .light))
                            .foregroundColor(.secondary)
                        Text("还没有记录表格")
                            .foregroundColor(.secondary)
                        Button("添加表格") { showAdd = true }
                            .buttonStyle(.borderedProminent)
                        Spacer()
                    }
                } else {
                    List {
                        ForEach(store.books) { book in
                            NavigationLink {
                                RecordTableView(store: store, bookID: book.id)
                            } label: {
                                HStack {
                                    Image(systemName: "tablecells")
                                        .foregroundColor(.blue)
                                    Text(book.name)
                                        .font(.headline)
                                    Spacer()
                                    Text("\(book.entries.count)条")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding(.vertical, 8)
                            }
                        }
                        .onDelete { offsets in
                            if let index = offsets.first, store.books.indices.contains(index) {
                                deletingBook = store.books[index]
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("记录")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showAdd = true } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("添加记录表格")
                }
            }
        }
        .navigationViewStyle(.stack)
        .sheet(isPresented: $showAdd) {
            RecordBookNameView { name in
                store.addBook(named: name)
            }
        }
        .alert(item: $deletingBook) { book in
            Alert(
                title: Text("删除“\(book.name)”？"),
                message: Text("表格内的全部记录也会删除，且无法恢复。"),
                primaryButton: .destructive(Text("删除")) { store.deleteBook(id: book.id) },
                secondaryButton: .cancel()
            )
        }
    }
}

private struct RecordBookNameView: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (String) -> Void
    @State private var name = ""

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("表格名称")) {
                    TextField("例如：12月返款记录", text: $name)
                }
            }
            .navigationTitle("添加记录表格")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        onSave(name)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

private struct RecordTableView: View {
    @ObservedObject var store: AppStore
    let bookID: UUID
    @State private var showAdd = false
    @State private var editingEntry: RecordEntry?

    private var book: RecordBook? {
        store.books.first { $0.id == bookID }
    }

    private var entries: [RecordEntry] {
        (book?.entries ?? []).sorted { $0.date > $1.date }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Text("时间")
                    .frame(width: 80, alignment: .leading)
                Text("活动明细")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("金额")
                    .frame(width: 70, alignment: .trailing)
                Text("是否返款")
                    .frame(width: 72)
            }
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .foregroundColor(.secondary)
            .padding(.horizontal, 16)
            .frame(height: 46)
            .background(Color(.secondarySystemGroupedBackground))

            if entries.isEmpty {
                Spacer()
                VStack(spacing: 12) {
                    Text("暂无记录")
                        .foregroundColor(.secondary)
                    Button("添加记录") { showAdd = true }
                        .buttonStyle(.borderedProminent)
                }
                Spacer()
            } else {
                List {
                    ForEach(entries) { entry in
                        RecordEntryRow(
                            entry: entry,
                            onEdit: { editingEntry = entry },
                            onRefundChange: { isRefunded in
                                var updated = entry
                                updated.isRefunded = isRefunded
                                store.updateEntry(updated, in: bookID)
                            }
                        )
                        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                    }
                    .onDelete { store.deleteEntries(at: $0, in: bookID) }
                }
                .listStyle(.plain)
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(book?.name ?? "记录")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("添加记录")
            }
        }
        .sheet(isPresented: $showAdd) {
            RecordEntryEditorView(entry: nil) { date, detail, amount, isRefunded in
                store.addEntry(to: bookID, date: date, detail: detail, amount: amount, isRefunded: isRefunded)
            }
        }
        .sheet(item: $editingEntry) { entry in
            RecordEntryEditorView(entry: entry) { date, detail, amount, isRefunded in
                var updated = entry
                updated.date = date
                updated.detail = detail.trimmingCharacters(in: .whitespacesAndNewlines)
                updated.amount = amount
                updated.isRefunded = isRefunded
                store.updateEntry(updated, in: bookID)
            }
        }
    }
}

private struct RecordEntryRow: View {
    let entry: RecordEntry
    let onEdit: () -> Void
    let onRefundChange: (Bool) -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text(Formatting.date.string(from: entry.date))
                .font(.footnote)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: 80, alignment: .leading)
            Text(entry.detail.isEmpty ? "—" : entry.detail)
                .font(.subheadline)
                .foregroundColor(entry.detail.isEmpty ? .secondary : .primary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(Formatting.amountString(entry.amount))
                .font(.subheadline)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: 70, alignment: .trailing)
            HStack(spacing: 8) {
                RefundCircleButton(color: .red, selected: !entry.isRefunded, label: "未返款") {
                    onRefundChange(false)
                }
                RefundCircleButton(color: .green, selected: entry.isRefunded, label: "已返款") {
                    onRefundChange(true)
                }
            }
            .frame(width: 72)
        }
        .frame(minHeight: 56)
        .contentShape(Rectangle())
        .onTapGesture(perform: onEdit)
    }
}

private struct RefundCircleButton: View {
    let color: Color
    let selected: Bool
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(color.opacity(selected ? 1 : 0.16))
                if selected {
                    Image(systemName: "checkmark")
                        .font(.caption.bold())
                        .foregroundColor(.white)
                } else {
                    Circle()
                        .stroke(color, lineWidth: 1.5)
                        .padding(4)
                }
            }
            .frame(width: 30, height: 30)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct RecordEntryEditorView: View {
    @Environment(\.dismiss) private var dismiss
    let entry: RecordEntry?
    let onSave: (Date, String, Double, Bool) -> Void
    @State private var date: Date
    @State private var detail: String
    @State private var amount: Double
    @State private var isRefunded: Bool

    init(entry: RecordEntry?, onSave: @escaping (Date, String, Double, Bool) -> Void) {
        self.entry = entry
        self.onSave = onSave
        _date = State(initialValue: entry?.date ?? Date())
        _detail = State(initialValue: entry?.detail ?? "")
        _amount = State(initialValue: entry?.amount ?? 0)
        _isRefunded = State(initialValue: entry?.isRefunded ?? false)
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("时间")) {
                    DatePicker("时间", selection: $date, displayedComponents: .date)
                }
                Section(header: Text("活动明细")) {
                    TextField("填写活动明细（可选）", text: $detail)
                }
                Section(header: Text("金额")) {
                    HStack {
                        Text("¥")
                            .foregroundColor(.secondary)
                        TextField("0.00", value: $amount, format: .number)
                            .keyboardType(.decimalPad)
                    }
                }
                Section(header: Text("是否返款")) {
                    HStack(spacing: 12) {
                        RefundChoiceButton(title: "未返款", color: .red, selected: !isRefunded) {
                            isRefunded = false
                        }
                        RefundChoiceButton(title: "已返款", color: .green, selected: isRefunded) {
                            isRefunded = true
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle(entry == nil ? "添加记录" : "编辑记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(date, detail, amount, isRefunded)
                        dismiss()
                    }
                    .disabled(amount < 0)
                }
            }
        }
    }
}

private struct RefundChoiceButton: View {
    let title: String
    let color: Color
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(selected ? .white : color)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(color.opacity(selected ? 1 : 0.12))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
