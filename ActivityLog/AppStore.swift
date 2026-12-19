import Foundation
import Combine

final class AppStore: ObservableObject {
    @Published private(set) var activities: [Activity] = []
    @Published private(set) var books: [RecordBook] = []

    private let defaults = UserDefaults.standard
    private let activitiesKey = "activity_log.activities.v1"
    private let booksKey = "activity_log.books.v1"

    init() {
        activities = Self.decode([Activity].self, key: activitiesKey, defaults: defaults) ?? []
        books = Self.decode([RecordBook].self, key: booksKey, defaults: defaults) ?? []
    }

    func activities(for month: MonthSelection) -> [Activity] {
        activities
            .filter { $0.year == month.year && $0.month == month.month }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func addActivity(title: String, target: Double, progress: Double, unit: String, month: MonthSelection) {
        let item = Activity(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            target: target,
            progress: progress,
            unit: unit.trimmingCharacters(in: .whitespacesAndNewlines),
            year: month.year,
            month: month.month
        )
        activities.insert(item, at: 0)
        persistActivities()
    }

    func updateActivity(_ item: Activity) {
        guard let index = activities.firstIndex(where: { $0.id == item.id }) else { return }
        activities[index] = item
        persistActivities()
    }

    func deleteActivities(at offsets: IndexSet, in month: MonthSelection) {
        let visible = activities(for: month)
        let ids = offsets.compactMap { visible.indices.contains($0) ? visible[$0].id : nil }
        activities.removeAll { ids.contains($0.id) }
        persistActivities()
    }

    func addToMonth(_ template: Activity, month: MonthSelection) {
        var item = template
        item.id = UUID()
        item.year = month.year
        item.month = month.month
        item.progress = 0
        item.createdAt = Date()
        activities.insert(item, at: 0)
        persistActivities()
    }

    func addBook(named name: String) {
        let book = RecordBook(name: name.trimmingCharacters(in: .whitespacesAndNewlines))
        books.insert(book, at: 0)
        persistBooks()
    }

    func deleteBook(id: UUID) {
        books.removeAll { $0.id == id }
        persistBooks()
    }

    func addEntry(to bookID: UUID, date: Date, detail: String, amount: Double, isRefunded: Bool) {
        guard let index = books.firstIndex(where: { $0.id == bookID }) else { return }
        let entry = RecordEntry(
            date: date,
            detail: detail.trimmingCharacters(in: .whitespacesAndNewlines),
            amount: amount,
            isRefunded: isRefunded
        )
        books[index].entries.insert(entry, at: 0)
        persistBooks()
    }

    func updateEntry(_ entry: RecordEntry, in bookID: UUID) {
        guard let bookIndex = books.firstIndex(where: { $0.id == bookID }),
              let entryIndex = books[bookIndex].entries.firstIndex(where: { $0.id == entry.id }) else { return }
        books[bookIndex].entries[entryIndex] = entry
        persistBooks()
    }

    func deleteEntries(at offsets: IndexSet, in bookID: UUID) {
        guard let bookIndex = books.firstIndex(where: { $0.id == bookID }) else { return }
        let sorted = books[bookIndex].entries.sorted { $0.date > $1.date }
        let ids = offsets.compactMap { sorted.indices.contains($0) ? sorted[$0].id : nil }
        books[bookIndex].entries.removeAll { ids.contains($0.id) }
        persistBooks()
    }

    private func persistActivities() {
        guard let data = try? JSONEncoder().encode(activities) else { return }
        defaults.set(data, forKey: activitiesKey)
    }

    private func persistBooks() {
        guard let data = try? JSONEncoder().encode(books) else { return }
        defaults.set(data, forKey: booksKey)
    }

    private static func decode<T: Decodable>(_ type: T.Type, key: String, defaults: UserDefaults) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
