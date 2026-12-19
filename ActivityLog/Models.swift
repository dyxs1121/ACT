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
    var id: UUID
    var date: Date
    var detail: String
    var amount: Double
    var isRefunded: Bool

    init(id: UUID = UUID(), date: Date, detail: String = "", amount: Double, isRefunded: Bool) {
        self.id = id
        self.date = date
        self.detail = detail
        self.amount = amount
        self.isRefunded = isRefunded
    }

    private enum CodingKeys: String, CodingKey {
        case id, date, detail, amount, isRefunded
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        date = try container.decode(Date.self, forKey: .date)
        detail = try container.decodeIfPresent(String.self, forKey: .detail) ?? ""
        amount = try container.decode(Double.self, forKey: .amount)
        isRefunded = try container.decode(Bool.self, forKey: .isRefunded)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(date, forKey: .date)
        try container.encode(detail, forKey: .detail)
        try container.encode(amount, forKey: .amount)
        try container.encode(isRefunded, forKey: .isRefunded)
    }
}
