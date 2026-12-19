import Foundation

struct MonthSelection: Hashable, Codable {
    var year: Int
    var month: Int

    static var current: MonthSelection {
        let components = Calendar.current.dateComponents([.year, .month], from: Date())
        return MonthSelection(year: components.year ?? 2026, month: components.month ?? 1)
    }

    var title: String { "\(year)年\(month)月" }
}

struct Activity: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var target: Double
    var progress: Double
    var unit: String
    var year: Int
    var month: Int
    var createdAt = Date()

    var isCompleted: Bool { target > 0 && progress >= target }
    var completionRatio: Double {
        guard target > 0 else { return 0 }
        return min(max(progress / target, 0), 1)
    }
}

struct RecordBook: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var createdAt = Date()
    var entries: [RecordEntry] = []
}

struct RecordEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var date: Date
    var amount: Double
    var isRefunded: Bool
}
