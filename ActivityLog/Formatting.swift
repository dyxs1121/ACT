import Foundation

enum Formatting {
    static let number: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 0
        return formatter
    }()

    static let date: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy/MM/dd"
        return formatter
    }()

    static func numberString(_ value: Double) -> String {
        number.string(from: NSNumber(value: value)) ?? "0"
    }

    static func amountString(_ value: Double) -> String {
        "¥" + numberString(value)
    }
}
