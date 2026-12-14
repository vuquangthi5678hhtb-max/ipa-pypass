import SwiftUI
import Foundation

enum BankTheme: String, CaseIterable, Identifiable {
    case darkCyan = "Cyan"
    case emerald = "Emerald"
    case violet = "Violet"
    case pureBlack = "Đen"
    case pureWhite = "Trắng"

    var id: String { rawValue }

    var isLight: Bool {
        self == .pureWhite
    }

    var primaryText: Color {
        isLight ? Color(red: 0.08, green: 0.10, blue: 0.14) : .white
    }

    var secondaryText: Color {
        isLight ? Color(red: 0.08, green: 0.10, blue: 0.14).opacity(0.65) : .white.opacity(0.68)
    }

    var inputBackground: Color {
        isLight ? Color.black.opacity(0.06) : Color.black.opacity(0.26)
    }

    var dividerColor: Color {
        isLight ? Color.black.opacity(0.1) : Color.white.opacity(0.12)
    }

    var accentColor: Color {
        switch self {
        case .darkCyan:
            return Color(red: 0.10, green: 0.82, blue: 0.94)
        case .emerald:
            return Color(red: 0.14, green: 0.84, blue: 0.54)
        case .violet:
            return Color(red: 0.65, green: 0.44, blue: 0.98)
        case .pureBlack:
            return Color.white
        case .pureWhite:
            return Color(red: 0.09, green: 0.12, blue: 0.18)
        }
    }

    var cardSurface: Color {
        switch self {
        case .darkCyan:
            return Color(red: 0.11, green: 0.16, blue: 0.24)
        case .emerald:
            return Color(red: 0.09, green: 0.18, blue: 0.15)
        case .violet:
            return Color(red: 0.15, green: 0.12, blue: 0.24)
        case .pureBlack:
            return Color(red: 0.08, green: 0.08, blue: 0.09)
        case .pureWhite:
            return Color(red: 0.95, green: 0.96, blue: 0.98)
        }
    }

    var backgroundGradient: LinearGradient {
        switch self {
        case .darkCyan:
            return LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.08, blue: 0.14),
                    Color(red: 0.08, green: 0.14, blue: 0.22)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .emerald:
            return LinearGradient(
                colors: [
                    Color(red: 0.04, green: 0.10, blue: 0.08),
                    Color(red: 0.07, green: 0.17, blue: 0.14)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .violet:
            return LinearGradient(
                colors: [
                    Color(red: 0.07, green: 0.05, blue: 0.13),
                    Color(red: 0.14, green: 0.10, blue: 0.23)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .pureBlack:
            return LinearGradient(
                colors: [Color.black, Color(red: 0.03, green: 0.03, blue: 0.04)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .pureWhite:
            return LinearGradient(
                colors: [Color.white, Color(red: 0.91, green: 0.93, blue: 0.96)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

enum QRBackgroundStyle: String, CaseIterable, Identifiable {
    case classicWhite = "Trắng chuẩn"
    case darkSlate = "Đen nhám"
    case cyanGlow = "Xanh ngọc"
    case goldChampagne = "Vàng kim"

    var id: String { rawValue }

    var colors: [Color] {
        switch self {
        case .classicWhite:
            return [.white, Color(red: 0.96, green: 0.97, blue: 0.99)]
        case .darkSlate:
            return [Color(red: 0.10, green: 0.12, blue: 0.16), Color(red: 0.16, green: 0.19, blue: 0.25)]
        case .cyanGlow:
            return [Color(red: 0.07, green: 0.24, blue: 0.29), Color(red: 0.10, green: 0.36, blue: 0.38)]
        case .goldChampagne:
            return [Color(red: 0.26, green: 0.20, blue: 0.08), Color(red: 0.38, green: 0.29, blue: 0.11)]
        }
    }

    var captionColor: Color {
        switch self {
        case .classicWhite:
            return Color(red: 0.12, green: 0.15, blue: 0.22)
        case .darkSlate, .cyanGlow, .goldChampagne:
            return .white
        }
    }
}

enum HistoryFilter: String, CaseIterable, Identifiable {
    case all = "Tất cả"
    case credit = "Cộng tiền"
    case debit = "Trừ / Chuyển"

    var id: String { rawValue }
}

struct BankTransaction: Identifiable, Codable {
    let id: UUID
    let referenceCode: String
    let recipientName: String
    let recipientAccount: String
    let bankName: String
    let note: String
    let amount: Double
    let isCredit: Bool
    let timestamp: String
    let qrPayload: String

    init(
        id: UUID = UUID(),
        referenceCode: String,
        recipientName: String,
        recipientAccount: String,
        bankName: String,
        note: String,
        amount: Double,
        isCredit: Bool,
        timestamp: String,
        qrPayload: String
    ) {
        self.id = id
        self.referenceCode = referenceCode
        self.recipientName = recipientName
        self.recipientAccount = recipientAccount
        self.bankName = bankName
        self.note = note
        self.amount = amount
        self.isCredit = isCredit
        self.timestamp = timestamp
        self.qrPayload = qrPayload
    }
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
