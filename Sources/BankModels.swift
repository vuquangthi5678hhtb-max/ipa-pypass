import SwiftUI
import Foundation

enum BankTheme: String, CaseIterable, Identifiable {
    case darkCyan = "Cyan"
    case emerald = "Emerald"
    case violet = "Violet"

    var id: String { rawValue }

    var accentColor: Color {
        switch self {
        case .darkCyan:
            return Color(red: 0.12, green: 0.85, blue: 0.95)
        case .emerald:
            return Color(red: 0.16, green: 0.88, blue: 0.56)
        case .violet:
            return Color(red: 0.68, green: 0.45, blue: 1.0)
        }
    }

    var cardSurface: Color {
        switch self {
        case .darkCyan:
            return Color(red: 0.11, green: 0.15, blue: 0.22)
        case .emerald:
            return Color(red: 0.09, green: 0.17, blue: 0.15)
        case .violet:
            return Color(red: 0.14, green: 0.11, blue: 0.22)
        }
    }

    var backgroundGradient: LinearGradient {
        switch self {
        case .darkCyan:
            return LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.07, blue: 0.12),
                    Color(red: 0.08, green: 0.13, blue: 0.20)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .emerald:
            return LinearGradient(
                colors: [
                    Color(red: 0.04, green: 0.09, blue: 0.08),
                    Color(red: 0.07, green: 0.16, blue: 0.13)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .violet:
            return LinearGradient(
                colors: [
                    Color(red: 0.07, green: 0.05, blue: 0.12),
                    Color(red: 0.13, green: 0.09, blue: 0.21)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

struct BankTransaction: Identifiable {
    let id = UUID()
    let referenceCode: String
    let recipientName: String
    let recipientAccount: String
    let bankName: String
    let note: String
    let amount: Double
    let isCredit: Bool
    let timestamp: String
    let qrPayload: String
}

struct TransferBill: Identifiable {
    let id = UUID()
    let referenceCode: String
    let senderAccount: String
    let recipientAccount: String
    let bankName: String
    let amount: Double
    let note: String
    let timestamp: String
    let qrPayload: String
}

enum CurrencyFormatter {
    static func vnd(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = "."
        formatter.decimalSeparator = ","
        formatter.maximumFractionDigits = 0
        let formatted = formatter.string(from: NSNumber(value: amount)) ?? "\(Int(amount))"
        return "\(formatted) ₫"
    }

    static func nowString() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.dateFormat = "HH:mm:ss • dd/MM/yyyy"
        return formatter.string(from: Date())
    }

    static func makeRefCode() -> String {
        let randomNum = Int.random(in: 100000...999999)
        return "HGB\(randomNum)"
    }
}
