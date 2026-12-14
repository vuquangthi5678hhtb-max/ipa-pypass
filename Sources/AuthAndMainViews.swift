import SwiftUI
import LocalAuthentication
import PhotosUI
import UIKit

struct HugiemBankRootView: View {
    @State private var isAuthenticated = false
    @State private var selectedTheme: BankTheme = .darkCyan

    var body: some View {
        ZStack {
            selectedTheme.backgroundGradient
                .ignoresSafeArea()

            if isAuthenticated {
                HugiemHomeView(
                    theme: $selectedTheme,
                    onLogout: { isAuthenticated = false }
                )
                .transition(.opacity)
            } else {
                LoginView(
                    theme: $selectedTheme,
                    onSuccess: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            isAuthenticated = true
                        }
                    }
                )
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(selectedTheme.isLight ? .light : .dark)
    }
}

struct LoginView: View {
    @Binding var theme: BankTheme
    let onSuccess: () -> Void

    @State private var username = ""
    @State private var password = ""
    @State private var errorText: String?

    private let validUser = "hungiem"
    private let validPass = "240626"

    var body: some View {
        VStack(spacing: 22) {
            Spacer()

            VStack(spacing: 10) {
                ZStack(alignment: .bottomTrailing) {
                    Circle()
                        .fill(theme.accentColor.opacity(0.18))
                        .frame(width: 82, height: 82)
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 34))
                        .foregroundColor(theme.accentColor)

                    Image(systemName: "dog.fill")
                        .font(.system(size: 13, weight: .bold))
                        .padding(6)
                        .background(theme.accentColor)
                        .foregroundColor(theme.isLight ? .white : .black)
                        .clipShape(Circle())
                        .offset(x: 4, y: 4)
                }

                Text("HugiemBank")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(theme.primaryText)

                Text("Linh thú hộ mệnh: Cún Vàng • TK: hungiem")
                    .font(.caption.monospaced())
                    .foregroundColor(theme.secondaryText)
            }

            VStack(spacing: 12) {
                TextField("Tên đăng nhập", text: $username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(13)
                    .background(theme.cardSurface)
                    .cornerRadius(12)
                    .foregroundColor(theme.primaryText)

                SecureField("Mật khẩu", text: $password)
                    .padding(13)
                    .background(theme.cardSurface)
                    .cornerRadius(12)
                    .foregroundColor(theme.primaryText)

                if let errorText {
                    Text(errorText)
                        .font(.footnote)
                        .foregroundColor(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(action: checkCredentials) {
                    Text("Đăng nhập")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(13)
                        .background(theme.accentColor)
                        .foregroundColor(theme.isLight ? .white : .black)
                        .cornerRadius(12)
                }

                Button(action: authenticateWithFaceID) {
                    HStack(spacing: 8) {
                        Image(systemName: "faceid")
                        Text("Đăng nhập bằng Face ID")
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .background(theme.cardSurface)
                    .foregroundColor(theme.primaryText)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(theme.accentColor.opacity(0.45), lineWidth: 1)
                    )
                }
            }
            .padding(.horizontal, 20)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func checkCredentials() {
        let u = username.trimmingCharacters(in: .whitespacesAndNewlines)
        if u == validUser && password == validPass {
            errorText = nil
            onSuccess()
        } else {
            errorText = "Sai tên đăng nhập hoặc mật khẩu."
        }
    }

    private func authenticateWithFaceID() {
        let context = LAContext()
        var authError: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &authError) else {
            errorText = authError?.localizedDescription ?? "Thiết bị chưa bật sinh trắc học."
            return
        }

        context.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: "Xác thực Face ID để mở HugiemBank"
        ) { success, err in
            DispatchQueue.main.async {
                if success {
                    errorText = nil
                    onSuccess()
                } else {
                    errorText = err?.localizedDescription ?? "Xác thực Face ID thất bại."
                }
            }
        }
    }
}

struct HugiemHomeView: View {
    @Binding var theme: BankTheme
    let onLogout: () -> Void

    private static let balanceKey = "hgb_balance_v1"
    private static let historyKey = "hgb_history_v1"

    @State private var accountHolder = "PHAM NGOC HUNG ANH"
    @State private var accountNumber = "8888 2406 2026"
    @State private var balance: Double = 15_000_000
    @State private var hideBalance = false
    @State private var showMascot = true

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var avatarImage: UIImage?

    @State private var scanPhotoItem: PhotosPickerItem?
    @State private var detectedQRResult: String?

    @State private var showAddMoneySheet = false
    @State private var showSubtractMoneySheet = false
    @State private var moneyDeltaInput = ""
    @State private var moneyDeltaNote = ""

    @State private var targetBank = "MB Bank"
    @State private var targetAccount = ""
    @State private var targetAmountText = ""
    @State private var targetNote = ""
    @State private var customQRPayload = ""
    @State private var selectedQRBg: QRBackgroundStyle = .classicWhite

    @State private var showQRToolsSheet = false
    @State private var qrModeTab = 0

    @State private var activeBill: TransferBill?
    @State private var statusBanner: (text: String, isCredit: Bool)?
    @State private var historyFilter: HistoryFilter = .all

    @State private var history: [BankTransaction] = [
        BankTransaction(
            referenceCode: "HGB100001",
            recipientName: "Hệ thống khởi tạo",
            recipientAccount: "8888 2406 2026",
            bankName: "HugiemBank",
            note: "Số dư khởi đầu",
            amount: 15_000_000,
            isCredit: true,
            timestamp: "08:00:00 • 14/12/2026",
            qrPayload: "HGB|INIT|888824062026|15000000"
        )
    ]

    private var filteredHistory: [BankTransaction] {
        switch historyFilter {
        case .all:
            return history
        case .credit:
            return history.filter { $0.isCredit }
        case .debit:
            return history.filter { !$0.isCredit }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                theme.backgroundGradient
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 14) {
                        headerSection
                        balanceCard
                        quickActionsRow
                        customizeSection
                        transferSection
                        historySection
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if let banner = statusBanner {
                    HStack(spacing: 10) {
                        Image(systemName: banner.isCredit ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                            .foregroundColor(banner.isCredit ? .green : .red)
                            .font(.body)
                        Text(banner.text)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.white)
                            .lineLimit(2)
                        Spacer()
                        Button {
                            withAnimation { statusBanner = nil }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.caption2.bold())
                                .foregroundColor(.white.opacity(0.75))
                        }
                    }
                    .padding(12)
                    .background(banner.isCredit ? Color(red: 0.06, green: 0.22, blue: 0.14) : Color(red: 0.24, green: 0.07, blue: 0.09))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke((banner.isCredit ? Color.green : Color.red).opacity(0.5), lineWidth: 1)
                    )
                    .cornerRadius(12)
                    .padding(.horizontal, 14)
                    .padding(.top, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .navigationTitle("HugiemBank")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        UIPasteboard.general.string = accountNumber.replacingOccurrences(of: " ", with: "")
                        showBanner("Đã sao chép STK \(accountNumber)", isCredit: true)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "doc.on.doc")
                            Text("STK")
                        }
                        .font(.caption.bold())
                        .foregroundColor(theme.accentColor)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Khoá") {
                        onLogout()
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(theme.accentColor)
                }
            }
            .onAppear {
                loadPersistedState()
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let item = newItem else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let uiImg = UIImage(data: data) {
                        await MainActor.run {
                            avatarImage = uiImg
                        }
                    }
                }
            }
            .onChange(of: scanPhotoItem) { _, newItem in
                guard let item = newItem else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let uiImg = UIImage(data: data) {
                        let decoded = QRRecognizer.decode(from: uiImg)
                        await MainActor.run {
                            handleScannedQR(decoded)
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddMoneySheet) {
                deltaMoneySheetView(isAdding: true)
            }
            .sheet(isPresented: $showSubtractMoneySheet) {
                deltaMoneySheetView(isAdding: false)
            }
            .sheet(isPresented: $showQRToolsSheet) {
                qrToolsSheetView
            }
            .sheet(item: $activeBill) { bill in
                billDetailSheet(bill: bill)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var headerSection: some View {
        HStack(spacing: 12) {
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                ZStack(alignment: .bottomTrailing) {
                    if let avatarImage {
                        Image(uiImage: avatarImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 50, height: 50)
                            .clipShape(Circle())
                    } else {
                        Circle()
                            .fill(theme.accentColor.opacity(0.2))
                            .frame(width: 50, height: 50)
                            .overlay(
                                Text("H")
                                    .font(.title3.bold())
                                    .foregroundColor(theme.accentColor)
                            )
                    }

                    Image(systemName: "camera.circle.fill")
                        .foregroundColor(theme.primaryText)
                        .background(Circle().fill(theme.cardSurface))
                        .font(.caption)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Xin chào,")
                    .font(.caption2)
                    .foregroundColor(theme.secondaryText)
                Text(accountHolder)
                    .font(.subheadline.bold())
                    .foregroundColor(theme.primaryText)
                    .lineLimit(1)
            }

            Spacer()

            if showMascot {
                HStack(spacing: 5) {
                    Image(systemName: "dog.fill")
                        .font(.caption)
                    Text("Cún")
                        .font(.caption2.bold())
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(theme.accentColor.opacity(0.18))
                .foregroundColor(theme.accentColor)
                .clipShape(Capsule())
            }
        }
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("STK: \(accountNumber)")
                    .font(.caption.monospaced())
                    .foregroundColor(theme.secondaryText)
                Spacer()
                Button {
                    hideBalance.toggle()
                } label: {
                    Image(systemName: hideBalance ? "eye.slash" : "eye")
                        .font(.subheadline)
                        .foregroundColor(theme.accentColor)
                }
            }

            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Số dư khả dụng")
                        .font(.caption2)
                        .foregroundColor(theme.secondaryText)

                    Text(hideBalance ? "••••••••" : CurrencyFormatter.vnd(balance))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(theme.primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }

                Spacer()

                if showMascot {
                    Image(systemName: "dog.fill")
                        .font(.system(size: 28))
                        .foregroundColor(theme.accentColor.opacity(0.85))
                        .padding(10)
                        .background(theme.inputBackground)
                        .clipShape(Circle())
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.cardSurface)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(theme.accentColor.opacity(0.35), lineWidth: 1)
        )
    }

    private var quickActionsRow: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button {
                    moneyDeltaInput = ""
                    moneyDeltaNote = ""
                    showAddMoneySheet = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "plus.circle.fill")
                        Text("Cộng tiền")
                    }
                    .font(.caption.bold())
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .padding(.horizontal, 6)
                    .background(theme.accentColor)
                    .foregroundColor(theme.isLight ? .white : .black)
                    .cornerRadius(12)
                }

                Button {
                    moneyDeltaInput = ""
                    moneyDeltaNote = ""
                    showSubtractMoneySheet = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "minus.circle.fill")
                        Text("Trừ tiền")
                    }
                    .font(.caption.bold())
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .padding(.horizontal, 6)
                    .background(Color.red.opacity(0.18))
                    .foregroundColor(.red)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.red.opacity(0.45), lineWidth: 1)
                    )
                }
            }

            Button {
                qrModeTab = 0
                detectedQRResult = nil
                showQRToolsSheet = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "qrcode.viewfinder")
                    Text("Tạo QR đổi nền & Nhận dạng mã QR")
                }
                .font(.caption.bold())
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(theme.cardSurface)
                .foregroundColor(theme.primaryText)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(theme.accentColor.opacity(0.35), lineWidth: 1)
                )
            }
        }
    }

    private var customizeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Giao diện, Linh thú & Ảnh")
                    .font(.subheadline.bold())
                    .foregroundColor(theme.primaryText)
                Spacer()
                Toggle(isOn: $showMascot) {
                    Text("Linh thú chó")
                        .font(.caption2)
                        .foregroundColor(theme.secondaryText)
                }
                .labelsHidden()
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(BankTheme.allCases) { item in
                    Button {
                        withAnimation { theme = item }
                    } label: {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(item.accentColor)
                                .frame(width: 9, height: 9)
                            Text(item.rawValue)
                                .font(.caption2.bold())
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(theme == item ? item.accentColor.opacity(0.22) : theme.inputBackground)
                        .foregroundColor(theme.primaryText)
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(theme == item ? item.accentColor : Color.clear, lineWidth: 1.5)
                        )
                    }
                }
            }

            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                HStack {
                    Image(systemName: "photo.on.rectangle.angled")
                    Text("Đổi ảnh đại diện từ thư viện")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                }
                .font(.caption.weight(.semibold))
                .padding(11)
                .background(theme.inputBackground)
                .foregroundColor(theme.primaryText)
                .cornerRadius(10)
            }
        }
        .padding(14)
        .background(theme.cardSurface)
        .cornerRadius(16)
    }

    private var transferSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Chuyển tiền")
                .font(.subheadline.bold())
                .foregroundColor(theme.primaryText)

            TextField("Ngân hàng nhận (VD: Vietcombank, MB)", text: $targetBank)
                .font(.subheadline)
                .padding(11)
                .background(theme.inputBackground)
                .cornerRadius(10)
                .foregroundColor(theme.primaryText)

            TextField("Số tài khoản nhận", text: $targetAccount)
                .font(.subheadline)
                .keyboardType(.numberPad)
                .padding(11)
                .background(theme.inputBackground)
                .cornerRadius(10)
                .foregroundColor(theme.primaryText)

            TextField("Số tiền chuyển (VND)", text: $targetAmountText)
                .font(.subheadline)
                .keyboardType(.numberPad)
                .padding(11)
                .background(theme.inputBackground)
                .cornerRadius(10)
                .foregroundColor(theme.primaryText)

            TextField("Nội dung chuyển khoản", text: $targetNote)
                .font(.subheadline)
                .padding(11)
                .background(theme.inputBackground)
                .cornerRadius(10)
                .foregroundColor(theme.primaryText)

            Button(action: performTransfer) {
                Text("Chuyển tiền & Xuất bill")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .background(theme.accentColor)
                    .foregroundColor(theme.isLight ? .white : .black)
                    .cornerRadius(12)
            }
        }
        .padding(14)
        .background(theme.cardSurface)
        .cornerRadius(16)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Lịch sử giao dịch")
                    .font(.subheadline.bold())
                    .foregroundColor(theme.primaryText)
                Spacer()
                Picker("Lọc", selection: $historyFilter) {
                    ForEach(HistoryFilter.allCases) { f in
                        Text(f.rawValue).tag(f)
                    }
                }
                .pickerStyle(.menu)
                .tint(theme.accentColor)
            }

            if filteredHistory.isEmpty {
                Text("Chưa có giao dịch thuộc mục này.")
                    .font(.caption)
                    .foregroundColor(theme.secondaryText)
                    .padding(.vertical, 8)
            } else {
                ForEach(filteredHistory) { tx in
                    Button {
                        activeBill = TransferBill(
                            referenceCode: tx.referenceCode,
                            senderAccount: accountNumber,
                            recipientAccount: tx.recipientAccount,
                            bankName: tx.bankName,
                            amount: tx.amount,
                            note: tx.note,
                            timestamp: tx.timestamp,
                            qrPayload: tx.qrPayload
                        )
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(tx.isCredit ? tx.recipientName : "\(tx.bankName) • \(tx.recipientAccount)")
                                    .font(.caption.bold())
                                    .foregroundColor(theme.primaryText)
                                    .lineLimit(1)
                                Text("\(tx.note) • \(tx.timestamp)")
                                    .font(.caption2)
                                    .foregroundColor(theme.secondaryText)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 8)
                            Text("\(tx.isCredit ? "+" : "-")\(CurrencyFormatter.vnd(tx.amount))")
                                .font(.caption.bold())
                                .foregroundColor(tx.isCredit ? .green : .red)
                        }
                        .padding(.vertical, 6)
                    }
                    Divider().background(theme.dividerColor)
                }
            }
        }
        .padding(14)
        .background(theme.cardSurface)
        .cornerRadius(16)
    }

    private func deltaMoneySheetView(isAdding: Bool) -> some View {
        NavigationStack {
            VStack(spacing: 14) {
                Text(isAdding ? "Nhập số tiền muốn cộng" : "Nhập số tiền muốn trừ")
                    .font(.headline)
                    .foregroundColor(theme.primaryText)

                TextField("Ví dụ: 2000000", text: $moneyDeltaInput)
                    .keyboardType(.numberPad)
                    .padding(12)
                    .background(theme.inputBackground)
                    .cornerRadius(12)
                    .foregroundColor(theme.primaryText)

                TextField("Ghi chú (tuỳ chọn)", text: $moneyDeltaNote)
                    .padding(12)
                    .background(theme.inputBackground)
                    .cornerRadius(12)
                    .foregroundColor(theme.primaryText)

                HStack(spacing: 8) {
                    ForEach([500_000, 1_000_000, 5_000_000], id: \.self) { presetInt in
                        let preset = Double(presetInt)
                        let label = isAdding ? "+\(presetInt / 1_000)k" : "-\(presetInt / 1_000)k"
                        Button(label) {
                            applyBalanceDelta(amount: preset, isAdding: isAdding, customNote: moneyDeltaNote)
                            showAddMoneySheet = false
                            showSubtractMoneySheet = false
                        }
                        .font(.caption.bold())
                        .frame(maxWidth: .infinity)
                        .padding(10)
                        .background(theme.accentColor.opacity(0.18))
                        .foregroundColor(theme.primaryText)
                        .cornerRadius(10)
                    }
                }

                Button(isAdding ? "Xác nhận cộng tiền" : "Xác nhận trừ tiền") {
                    let clean = moneyDeltaInput.replacingOccurrences(of: "[^0-9]", with: "", options: .regularExpression)
                    if let val = Double(clean), val > 0 {
                        applyBalanceDelta(amount: val, isAdding: isAdding, customNote: moneyDeltaNote)
                        showAddMoneySheet = false
                        showSubtractMoneySheet = false
                    }
                }
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(13)
                .background(isAdding ? theme.accentColor : Color.red)
                .foregroundColor(isAdding ? (theme.isLight ? .white : .black) : .white)
                .cornerRadius(12)

                Spacer()
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.backgroundGradient.ignoresSafeArea())
            .navigationTitle(isAdding ? "Cộng tiền" : "Trừ tiền")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") {
                        showAddMoneySheet = false
                        showSubtractMoneySheet = false
                    }
                }
            }
        }
        .preferredColorScheme(theme.isLight ? .light : .dark)
    }

    private var qrToolsSheetView: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("Chế độ", selection: $qrModeTab) {
                        Text("Tạo & Đổi nền QR").tag(0)
                        Text("Nhận dạng QR").tag(1)
                    }
                    .pickerStyle(.segmented)

                    if qrModeTab == 0 {
                        TextField("Nhập nội dung hoặc STK để tạo QR", text: $customQRPayload)
                            .padding(12)
                            .background(theme.inputBackground)
                            .cornerRadius(10)
                            .foregroundColor(theme.primaryText)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(QRBackgroundStyle.allCases) { style in
                                    Button(style.rawValue) {
                                        selectedQRBg = style
                                    }
                                    .font(.caption.bold())
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(selectedQRBg == style ? theme.accentColor : theme.inputBackground)
                                    .foregroundColor(selectedQRBg == style ? (theme.isLight ? .white : .black) : theme.primaryText)
                                    .cornerRadius(9)
                                }
                            }
                        }

                        Button("Sinh mã QR mới") {
                            let base = customQRPayload.trimmingCharacters(in: .whitespacesAndNewlines)
                            let prefix = base.isEmpty ? "HGB-QR" : base
                            customQRPayload = "\(prefix)-\(Int.random(in: 10000...99999))"
                        }
                        .font(.caption.bold())
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(theme.accentColor.opacity(0.2))
                        .foregroundColor(theme.primaryText)
                        .cornerRadius(10)

                        QRCodeBoxView(
                            payload: customQRPayload.isEmpty ? "HGB-QR-\(accountNumber.replacingOccurrences(of: " ", with: ""))" : customQRPayload,
                            accent: theme.accentColor,
                            bgStyle: selectedQRBg,
                            showMascotBadge: showMascot
                        )
                    } else {
                        LiveQRScannerView { scanned in
                            handleScannedQR(scanned)
                        }
                        .frame(height: 210)
                        .cornerRadius(14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(theme.accentColor, lineWidth: 1.5)
                        )

                        PhotosPicker(selection: $scanPhotoItem, matching: .images) {
                            HStack {
                                Image(systemName: "doc.viewfinder")
                                Text("Nhận dạng mã QR từ ảnh thư viện")
                            }
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity)
                            .padding(12)
                            .background(theme.inputBackground)
                            .foregroundColor(theme.primaryText)
                            .cornerRadius(10)
                        }

                        if let decoded = detectedQRResult {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Đã nhận dạng mã QR:")
                                    .font(.caption2)
                                    .foregroundColor(theme.secondaryText)
                                Text(decoded)
                                    .font(.caption.monospaced().bold())
                                    .foregroundColor(theme.primaryText)

                                Button("Điền thông tin vào form chuyển tiền") {
                                    applyQRToTransferForm(decoded)
                                    showQRToolsSheet = false
                                }
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(10)
                                .background(theme.accentColor)
                                .foregroundColor(theme.isLight ? .white : .black)
                                .cornerRadius(10)
                            }
                            .padding(12)
                            .background(theme.cardSurface)
                            .cornerRadius(12)
                        }
                    }
                }
                .padding()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Tiện ích QR")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Xong") { showQRToolsSheet = false }
                }
            }
        }
        .preferredColorScheme(theme.isLight ? .light : .dark)
    }

    private func billDetailSheet(bill: TransferBill) -> some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 42))
                        .foregroundColor(.green)

                    Text("BIÊN LAI GIAO DỊCH")
                        .font(.headline)
                        .foregroundColor(theme.primaryText)

                    Text(CurrencyFormatter.vnd(bill.amount))
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(theme.accentColor)

                    VStack(spacing: 8) {
                        billRow("Mã giao dịch", bill.referenceCode)
                        billRow("Ngân hàng nhận", bill.bankName)
                        billRow("STK nhận", bill.recipientAccount)
                        billRow("STK nguồn", bill.senderAccount)
                        billRow("Nội dung", bill.note.isEmpty ? "Chuyển khoản HugiemBank" : bill.note)
                        billRow("Thời gian", bill.timestamp)
                    }
                    .padding(14)
                    .background(theme.cardSurface)
                    .cornerRadius(14)

                    QRCodeBoxView(
                        payload: bill.qrPayload,
                        accent: theme.accentColor,
                        bgStyle: selectedQRBg,
                        showMascotBadge: showMascot
                    )
                }
                .padding()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Biên lai")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { activeBill = nil }
                }
            }
        }
        .preferredColorScheme(theme.isLight ? .light : .dark)
    }

    private func billRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.caption)
                .foregroundColor(theme.secondaryText)
            Spacer()
            Text(value)
                .font(.caption.bold())
                .foregroundColor(theme.primaryText)
        }
    }

    private func handleScannedQR(_ raw: String?) {
        guard let code = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !code.isEmpty else {
            showBanner("Không nhận dạng được mã QR trong ảnh.", isCredit: false)
            return
        }
        detectedQRResult = code
        showBanner("Đã nhận dạng QR: \(code)", isCredit: true)
    }

    private func applyQRToTransferForm(_ raw: String) {
        let parts = raw.split(separator: "|").map(String.init)
        if parts.count >= 4 {
            targetBank = parts[2]
            targetAccount = parts[3]
            if parts.count >= 5, Int(parts[4]) != nil {
                targetAmountText = parts[4]
            }
        } else {
            let digits = raw.replacingOccurrences(of: "[^0-9]", with: "", options: .regularExpression)
            if !digits.isEmpty {
                targetAccount = digits
            }
            targetNote = "QR: \(raw)"
        }
    }

    private func applyBalanceDelta(amount: Double, isAdding: Bool, customNote: String) {
        if !isAdding && amount > balance {
            showBanner("Số dư không đủ để trừ \(CurrencyFormatter.vnd(amount)).", isCredit: false)
            return
        }

        if isAdding {
            balance += amount
        } else {
            balance -= amount
        }

        let trimmed = customNote.trimmingCharacters(in: .whitespacesAndNewlines)
        let defaultNote = isAdding ? "Cộng tiền tài khoản" : "Trừ tiền tài khoản"
        let noteText = trimmed.isEmpty ? defaultNote : trimmed
        let ref = CurrencyFormatter.makeRefCode()
        let now = CurrencyFormatter.nowString()

        let tx = BankTransaction(
            referenceCode: ref,
            recipientName: noteText,
            recipientAccount: accountNumber,
            bankName: "HugiemBank",
            note: noteText,
            amount: amount,
            isCredit: isAdding,
            timestamp: now,
            qrPayload: "HGB|\(isAdding ? "CREDIT" : "DEBIT")|\(ref)|\(Int(amount))"
        )
        history.insert(tx, at: 0)
        savePersistedState()
        showBanner("Biến động: \(isAdding ? "+" : "-")\(CurrencyFormatter.vnd(amount)) • \(noteText)", isCredit: isAdding)
    }

    private func performTransfer() {
        let acct = targetAccount.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNum = targetAmountText.replacingOccurrences(of: "[^0-9]", with: "", options: .regularExpression)
        guard !acct.isEmpty else {
            showBanner("Vui lòng nhập số tài khoản nhận.", isCredit: false)
            return
        }
        guard let amount = Double(cleanNum), amount > 0 else {
            showBanner("Số tiền chuyển không hợp lệ.", isCredit: false)
            return
        }
        guard amount <= balance else {
            showBanner("Số dư không đủ để chuyển tiền.", isCredit: false)
            return
        }

        balance -= amount
        let now = CurrencyFormatter.nowString()
        let ref = CurrencyFormatter.makeRefCode()
        let bank = targetBank.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "HugiemBank"
            : targetBank.trimmingCharacters(in: .whitespacesAndNewlines)
        let noteText = targetNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Chuyen tien HugiemBank"
            : targetNote.trimmingCharacters(in: .whitespacesAndNewlines)
        let qrCode = "HGB|\(ref)|\(bank)|\(acct)|\(Int(amount))"

        let tx = BankTransaction(
            referenceCode: ref,
            recipientName: accountHolder,
            recipientAccount: acct,
            bankName: bank,
            note: noteText,
            amount: amount,
            isCredit: false,
            timestamp: now,
            qrPayload: qrCode
        )
        history.insert(tx, at: 0)
        savePersistedState()

        activeBill = TransferBill(
            referenceCode: ref,
            senderAccount: accountNumber,
            recipientAccount: acct,
            bankName: bank,
            amount: amount,
            note: noteText,
            timestamp: now,
            qrPayload: qrCode
        )

        showBanner("Biến động số dư: -\(CurrencyFormatter.vnd(amount)) • STK \(acct)", isCredit: false)

        targetAccount = ""
        targetAmountText = ""
        targetNote = ""
    }

    private func showBanner(_ text: String, isCredit: Bool) {
        withAnimation(.spring()) {
            statusBanner = (text, isCredit)
        }
    }

    private func savePersistedState() {
        UserDefaults.standard.set(balance, forKey: Self.balanceKey)
        if let encoded = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(encoded, forKey: Self.historyKey)
        }
    }

    private func loadPersistedState() {
        if UserDefaults.standard.object(forKey: Self.balanceKey) != nil {
            balance = UserDefaults.standard.double(forKey: Self.balanceKey)
        }
        if let data = UserDefaults.standard.data(forKey: Self.historyKey),
           let decoded = try? JSONDecoder().decode([BankTransaction].self, from: data),
           !decoded.isEmpty {
            history = decoded
        }
    }
}
