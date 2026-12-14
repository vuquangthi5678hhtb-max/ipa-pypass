import SwiftUI
import LocalAuthentication
import PhotosUI
import UIKit

struct HugiemBankRootView: View {
    @State private var isAuthenticated = false
    @State private var selectedTheme: BankTheme = .darkCyan
    @State private var screenTone: ScreenTone = .dark

    @AppStorage("hgb_has_account") private var hasCreatedAccount: Bool = false
    @AppStorage("hgb_account_logged_once") private var accountVerifiedOnce: Bool = false
    @AppStorage("hgb_saved_username") private var savedUsername: String = ""
    @AppStorage("hgb_saved_password") private var savedPassword: String = ""
    @AppStorage("hgb_saved_holder") private var savedHolder: String = ""
    @AppStorage("hgb_faceid_enabled") private var faceIDEnabled: Bool = false

    private var isLight: Bool { screenTone == .light }

    var body: some View {
        ZStack {
            selectedTheme.backgroundGradient(for: screenTone)
                .ignoresSafeArea()

            if isAuthenticated && hasCreatedAccount && accountVerifiedOnce {
                HugiemHomeView(
                    theme: $selectedTheme,
                    screenTone: $screenTone,
                    accountHolder: $savedHolder,
                    faceIDEnabled: $faceIDEnabled,
                    onLogout: { isAuthenticated = false }
                )
                .transition(.opacity)
            } else {
                LoginView(
                    theme: $selectedTheme,
                    screenTone: $screenTone,
                    hasCreatedAccount: $hasCreatedAccount,
                    accountVerifiedOnce: $accountVerifiedOnce,
                    savedUsername: $savedUsername,
                    savedPassword: $savedPassword,
                    savedHolder: $savedHolder,
                    faceIDEnabled: $faceIDEnabled,
                    onSuccess: {
                        accountVerifiedOnce = true
                        withAnimation(.easeInOut(duration: 0.25)) {
                            isAuthenticated = true
                        }
                    }
                )
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(isLight ? .light : .dark)
    }
}

struct LoginView: View {
    @Binding var theme: BankTheme
    @Binding var screenTone: ScreenTone
    @Binding var hasCreatedAccount: Bool
    @Binding var accountVerifiedOnce: Bool
    @Binding var savedUsername: String
    @Binding var savedPassword: String
    @Binding var savedHolder: String
    @Binding var faceIDEnabled: Bool
    let onSuccess: () -> Void

    @State private var isRegisterMode = true
    @State private var fullNameInput = ""
    @State private var usernameInput = ""
    @State private var passwordInput = ""
    @State private var statusMessage: String?
    @State private var isError = false

    private var isLight: Bool { screenTone == .light }
    private var accent: Color { theme.accentColor(for: screenTone) }
    private var surface: Color { theme.cardSurface(for: screenTone) }
    private var primaryText: Color { isLight ? Color(red: 0.08, green: 0.10, blue: 0.14) : .white }
    private var secondaryText: Color { isLight ? Color(red: 0.08, green: 0.10, blue: 0.14).opacity(0.65) : .white.opacity(0.68) }
    private var canUseFaceID: Bool {
        hasCreatedAccount && accountVerifiedOnce && faceIDEnabled && !savedUsername.isEmpty && !savedPassword.isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack {
                    Spacer()
                    Picker("Màn hình", selection: $screenTone) {
                        ForEach(ScreenTone.allCases) { tone in
                            Text(tone.rawValue).tag(tone)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 190)
                }

                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(accent.opacity(0.16))
                            .frame(width: 72, height: 72)
                        Image(systemName: "building.columns.fill")
                            .font(.system(size: 30))
                            .foregroundColor(accent)
                    }

                    Text("HugiemBank")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(primaryText)

                    Text(hasCreatedAccount ? "Tài khoản: \(savedUsername)" : "Chưa có tài khoản • Vui lòng tạo tài khoản")
                        .font(.caption.monospaced())
                        .foregroundColor(secondaryText)
                }

                Picker("Chế độ", selection: $isRegisterMode) {
                    Text("Tạo tài khoản").tag(true)
                    Text("Đăng nhập").tag(false)
                }
                .pickerStyle(.segmented)

                VStack(spacing: 12) {
                    if isRegisterMode {
                        TextField("Họ và tên chủ tài khoản", text: $fullNameInput)
                            .textInputAutocapitalization(.words)
                            .padding(13)
                            .background(surface)
                            .cornerRadius(12)
                            .foregroundColor(primaryText)
                    }

                    TextField("Tên đăng nhập", text: $usernameInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(13)
                        .background(surface)
                        .cornerRadius(12)
                        .foregroundColor(primaryText)

                    SecureField("Mật khẩu", text: $passwordInput)
                        .padding(13)
                        .background(surface)
                        .cornerRadius(12)
                        .foregroundColor(primaryText)

                    if isRegisterMode {
                        Toggle(isOn: $faceIDEnabled) {
                            Text("Bật mở Face ID sau khi đăng nhập tài khoản")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(primaryText)
                        }
                        .tint(accent)
                        .padding(12)
                        .background(surface)
                        .cornerRadius(12)
                    }

                    if let msg = statusMessage {
                        Text(msg)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(isError ? .red : .green)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button(action: isRegisterMode ? createAccount : checkCredentials) {
                        Text(isRegisterMode ? "Tạo tài khoản" : "Đăng nhập bằng tài khoản")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(13)
                            .background(accent)
                            .foregroundColor(isLight ? .white : .black)
                            .cornerRadius(12)
                    }

                    if !isRegisterMode && canUseFaceID {
                        Button(action: authenticateWithFaceID) {
                            HStack(spacing: 8) {
                                Image(systemName: "faceid")
                                Text("Mở bằng Face ID")
                            }
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(12)
                            .background(surface)
                            .foregroundColor(primaryText)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(accent.opacity(0.45), lineWidth: 1)
                            )
                        }
                    }
                }
            }
            .padding(18)
        }
        .onAppear {
            isRegisterMode = !hasCreatedAccount
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func createAccount() {
        let u = usernameInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let p = passwordInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let h = fullNameInput.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !u.isEmpty, !p.isEmpty else {
            isError = true
            statusMessage = "Vui lòng nhập tên đăng nhập và mật khẩu."
            return
        }

        savedUsername = u
        savedPassword = p
        savedHolder = h.isEmpty ? u.uppercased() : h.uppercased()
        hasCreatedAccount = true
        accountVerifiedOnce = false
        isRegisterMode = false
        passwordInput = ""
        isError = false
        statusMessage = "Đã tạo tài khoản \(u). Hãy đăng nhập đúng tài khoản/mật khẩu để kích hoạt Face ID."
    }

    private func checkCredentials() {
        guard hasCreatedAccount else {
            isError = true
            statusMessage = "Chưa có tài khoản. Hãy tạo tài khoản trước."
            return
        }

        let u = usernameInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if u == savedUsername && passwordInput == savedPassword {
            isError = false
            statusMessage = nil
            onSuccess()
        } else {
            isError = true
            statusMessage = "Sai tên đăng nhập hoặc mật khẩu."
        }
    }

    private func authenticateWithFaceID() {
        guard canUseFaceID else {
            isError = true
            statusMessage = "Cần tạo tài khoản và đăng nhập thành công trước khi dùng Face ID."
            return
        }

        let context = LAContext()
        var authError: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &authError) else {
            isError = true
            statusMessage = authError?.localizedDescription ?? "Thiết bị không hỗ trợ hoặc chưa bật Face ID."
            return
        }

        let targetUser = savedUsername
        context.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: "Xác thực Face ID cho tài khoản \(targetUser)"
        ) { success, err in
            let message = err?.localizedDescription ?? "Xác thực Face ID thất bại."
            Task { @MainActor in
                if success {
                    isError = false
                    statusMessage = nil
                    onSuccess()
                } else {
                    isError = true
                    statusMessage = message
                }
            }
        }
    }
}

struct HugiemHomeView: View {
    @Binding var theme: BankTheme
    @Binding var screenTone: ScreenTone
    @Binding var accountHolder: String
    @Binding var faceIDEnabled: Bool
    let onLogout: () -> Void

    private static let balanceKey = "hgb_balance_v4"
    private static let historyKey = "hgb_history_v4"

    @State private var accountNumber = "8888 2406 2026"
    @State private var balance: Double = 15_000_000
    @State private var hideBalance = false

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var avatarImage: UIImage?

    @State private var scanPhotoItem: PhotosPickerItem?
    @State private var detectedQRResult: String?

    @State private var showAddMoneySheet = false
    @State private var showTransferSheet = false
    @State private var addMoneyInput = ""
    @State private var addMoneyNote = ""

    @State private var targetBank = "MB Bank"
    @State private var targetRecipientName = ""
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

    private var isLight: Bool { screenTone == .light }
    private var accent: Color { theme.accentColor(for: screenTone) }
    private var surface: Color { theme.cardSurface(for: screenTone) }
    private var primaryText: Color { isLight ? Color(red: 0.08, green: 0.10, blue: 0.14) : .white }
    private var secondaryText: Color { isLight ? Color(red: 0.08, green: 0.10, blue: 0.14).opacity(0.65) : .white.opacity(0.68) }
    private var inputBg: Color { isLight ? Color.black.opacity(0.06) : Color.black.opacity(0.28) }
    private var dividerColor: Color { isLight ? Color.black.opacity(0.1) : Color.white.opacity(0.12) }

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
                theme.backgroundGradient(for: screenTone)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 14) {
                        headerSection
                        balanceCard
                        quickActionsRow
                        settingsSection
                        historySection
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if let banner = statusBanner {
                    HStack(spacing: 10) {
                        Image(systemName: banner.isCredit ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                            .foregroundColor(banner.isCredit ? .green : .red)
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
                        .foregroundColor(accent)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Khoá") {
                        onLogout()
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(accent)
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
                addMoneySheetView
            }
            .sheet(isPresented: $showTransferSheet) {
                transferSheetView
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
                            .frame(width: 48, height: 48)
                            .clipShape(Circle())
                    } else {
                        Circle()
                            .fill(accent.opacity(0.18))
                            .frame(width: 48, height: 48)
                            .overlay(
                                Text("H")
                                    .font(.headline.bold())
                                    .foregroundColor(accent)
                            )
                    }

                    Image(systemName: "camera.circle.fill")
                        .foregroundColor(primaryText)
                        .background(Circle().fill(surface))
                        .font(.caption)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Xin chào,")
                    .font(.caption2)
                    .foregroundColor(secondaryText)
                Text(accountHolder.isEmpty ? "CHỦ TÀI KHOẢN" : accountHolder)
                    .font(.subheadline.bold())
                    .foregroundColor(primaryText)
                    .lineLimit(1)
            }

            Spacer()
        }
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("STK: \(accountNumber)")
                    .font(.caption.monospaced())
                    .foregroundColor(secondaryText)
                Spacer()
                Button {
                    hideBalance.toggle()
                } label: {
                    Image(systemName: hideBalance ? "eye.slash" : "eye")
                        .font(.subheadline)
                        .foregroundColor(accent)
                }
            }

            Text("Số dư khả dụng")
                .font(.caption2)
                .foregroundColor(secondaryText)

            Text(hideBalance ? "••••••••" : CurrencyFormatter.vnd(balance))
                .font(.system(size: 21, weight: .bold, design: .rounded))
                .foregroundColor(primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(surface)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(accent.opacity(0.35), lineWidth: 1)
        )
    }

    private var quickActionsRow: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                Button {
                    addMoneyInput = ""
                    addMoneyNote = ""
                    showAddMoneySheet = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus.circle.fill")
                        Text("Cộng tiền")
                    }
                    .font(.caption.bold())
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(accent)
                    .foregroundColor(isLight ? .white : .black)
                    .cornerRadius(12)
                }

                Button {
                    showTransferSheet = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "paperplane.fill")
                        Text("Chuyển tiền")
                    }
                    .font(.caption.bold())
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(surface)
                    .foregroundColor(primaryText)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(accent.opacity(0.45), lineWidth: 1)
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
                .background(surface)
                .foregroundColor(primaryText)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(accent.opacity(0.3), lineWidth: 1)
                )
            }
        }
    }

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Cài đặt hiển thị & bảo mật")
                .font(.subheadline.bold())
                .foregroundColor(primaryText)

            Picker("Chế độ màn hình", selection: $screenTone) {
                ForEach(ScreenTone.allCases) { tone in
                    Text(tone.rawValue).tag(tone)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 8) {
                ForEach(BankTheme.allCases) { item in
                    let itemAccent = item.accentColor(for: screenTone)
                    Button {
                        withAnimation { theme = item }
                    } label: {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(itemAccent)
                                .frame(width: 9, height: 9)
                            Text(item.rawValue)
                                .font(.caption2.bold())
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(theme == item ? itemAccent.opacity(0.2) : inputBg)
                        .foregroundColor(primaryText)
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(theme == item ? itemAccent : Color.clear, lineWidth: 1.5)
                        )
                    }
                }
            }

            Toggle(isOn: $faceIDEnabled) {
                Text("Mở khoá bằng Face ID")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(primaryText)
            }
            .tint(accent)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(inputBg)
            .cornerRadius(10)

            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                HStack {
                    Image(systemName: "photo.on.rectangle.angled")
                    Text("Đổi ảnh đại diện")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                }
                .font(.caption.weight(.semibold))
                .padding(11)
                .background(inputBg)
                .foregroundColor(primaryText)
                .cornerRadius(10)
            }
        }
        .padding(14)
        .background(surface)
        .cornerRadius(16)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Lịch sử giao dịch")
                    .font(.subheadline.bold())
                    .foregroundColor(primaryText)
                Spacer()
                Picker("Lọc", selection: $historyFilter) {
                    ForEach(HistoryFilter.allCases) { f in
                        Text(f.rawValue).tag(f)
                    }
                }
                .pickerStyle(.menu)
                .tint(accent)
            }

            if filteredHistory.isEmpty {
                Text("Chưa có giao dịch.")
                    .font(.caption)
                    .foregroundColor(secondaryText)
                    .padding(.vertical, 6)
            } else {
                ForEach(filteredHistory) { tx in
                    Button {
                        activeBill = TransferBill(
                            referenceCode: tx.referenceCode,
                            senderAccount: accountNumber,
                            recipientName: tx.recipientName,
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
                                Text(tx.isCredit ? tx.recipientName : "\(tx.recipientName) • \(tx.recipientAccount)")
                                    .font(.caption.bold())
                                    .foregroundColor(primaryText)
                                    .lineLimit(1)
                                Text("\(tx.note) • \(tx.timestamp)")
                                    .font(.caption2)
                                    .foregroundColor(secondaryText)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 8)
                            Text("\(tx.isCredit ? "+" : "-")\(CurrencyFormatter.vnd(tx.amount))")
                                .font(.caption.bold())
                                .foregroundColor(tx.isCredit ? .green : .red)
                        }
                        .padding(.vertical, 6)
                    }
                    Divider().background(dividerColor)
                }
            }
        }
        .padding(14)
        .background(surface)
        .cornerRadius(16)
    }

    private var addMoneySheetView: some View {
        NavigationStack {
            VStack(spacing: 14) {
                TextField("Số tiền muốn cộng (VND)", text: $addMoneyInput)
                    .keyboardType(.numberPad)
                    .padding(12)
                    .background(inputBg)
                    .cornerRadius(12)
                    .foregroundColor(primaryText)

                TextField("Nội dung ghi chú (tuỳ chọn)", text: $addMoneyNote)
                    .padding(12)
                    .background(inputBg)
                    .cornerRadius(12)
                    .foregroundColor(primaryText)

                HStack(spacing: 8) {
                    ForEach([500_000, 1_000_000, 5_000_000], id: \.self) { presetInt in
                        let preset = Double(presetInt)
                        Button("+\(presetInt / 1_000)k") {
                            addFunds(amount: preset, note: addMoneyNote)
                            showAddMoneySheet = false
                        }
                        .font(.caption.bold())
                        .frame(maxWidth: .infinity)
                        .padding(10)
                        .background(accent.opacity(0.18))
                        .foregroundColor(primaryText)
                        .cornerRadius(10)
                    }
                }

                Button("Xác nhận cộng tiền") {
                    let clean = addMoneyInput.replacingOccurrences(of: "[^0-9]", with: "", options: .regularExpression)
                    if let val = Double(clean), val > 0 {
                        addFunds(amount: val, note: addMoneyNote)
                        showAddMoneySheet = false
                    }
                }
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(13)
                .background(accent)
                .foregroundColor(isLight ? .white : .black)
                .cornerRadius(12)

                Spacer()
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.backgroundGradient(for: screenTone).ignoresSafeArea())
            .navigationTitle("Cộng tiền")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { showAddMoneySheet = false }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(isLight ? .light : .dark)
    }

    private var transferSheetView: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    TextField("Tên người nhận", text: $targetRecipientName)
                        .textInputAutocapitalization(.words)
                        .padding(12)
                        .background(inputBg)
                        .cornerRadius(12)
                        .foregroundColor(primaryText)

                    TextField("Số tài khoản nhận", text: $targetAccount)
                        .keyboardType(.numberPad)
                        .padding(12)
                        .background(inputBg)
                        .cornerRadius(12)
                        .foregroundColor(primaryText)

                    TextField("Ngân hàng nhận (VD: MB Bank, Vietcombank)", text: $targetBank)
                        .padding(12)
                        .background(inputBg)
                        .cornerRadius(12)
                        .foregroundColor(primaryText)

                    TextField("Số tiền chuyển (VND)", text: $targetAmountText)
                        .keyboardType(.numberPad)
                        .padding(12)
                        .background(inputBg)
                        .cornerRadius(12)
                        .foregroundColor(primaryText)

                    TextField("Nội dung chuyển khoản / Ghi chú", text: $targetNote)
                        .padding(12)
                        .background(inputBg)
                        .cornerRadius(12)
                        .foregroundColor(primaryText)

                    Button(action: performTransferAndOpenBill) {
                        Text("Chuyển khoản & Xem bill")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(13)
                            .background(accent)
                            .foregroundColor(isLight ? .white : .black)
                            .cornerRadius(12)
                    }
                }
                .padding()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.backgroundGradient(for: screenTone).ignoresSafeArea())
            .navigationTitle("Chuyển tiền")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { showTransferSheet = false }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(isLight ? .light : .dark)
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
                            .background(inputBg)
                            .cornerRadius(10)
                            .foregroundColor(primaryText)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(QRBackgroundStyle.allCases) { style in
                                    Button(style.rawValue) {
                                        selectedQRBg = style
                                    }
                                    .font(.caption.bold())
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(selectedQRBg == style ? accent : inputBg)
                                    .foregroundColor(selectedQRBg == style ? (isLight ? .white : .black) : primaryText)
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
                        .background(accent.opacity(0.2))
                        .foregroundColor(primaryText)
                        .cornerRadius(10)

                        QRCodeBoxView(
                            payload: customQRPayload.isEmpty ? "HGB-QR-\(accountNumber.replacingOccurrences(of: " ", with: ""))" : customQRPayload,
                            accent: accent,
                            bgStyle: selectedQRBg
                        )
                    } else {
                        LiveQRScannerView { scanned in
                            handleScannedQR(scanned)
                        }
                        .frame(height: 210)
                        .cornerRadius(14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(accent, lineWidth: 1.5)
                        )

                        PhotosPicker(selection: $scanPhotoItem, matching: .images) {
                            HStack {
                                Image(systemName: "doc.viewfinder")
                                Text("Nhận dạng mã QR từ ảnh thư viện")
                            }
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity)
                            .padding(12)
                            .background(inputBg)
                            .foregroundColor(primaryText)
                            .cornerRadius(10)
                        }

                        if let decoded = detectedQRResult {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Đã nhận dạng mã QR:")
                                    .font(.caption2)
                                    .foregroundColor(secondaryText)
                                Text(decoded)
                                    .font(.caption.monospaced().bold())
                                    .foregroundColor(primaryText)

                                Button("Điền thông tin vào form chuyển tiền") {
                                    applyQRToTransferForm(decoded)
                                    showQRToolsSheet = false
                                    showTransferSheet = true
                                }
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(10)
                                .background(accent)
                                .foregroundColor(isLight ? .white : .black)
                                .cornerRadius(10)
                            }
                            .padding(12)
                            .background(surface)
                            .cornerRadius(12)
                        }
                    }
                }
                .padding()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.backgroundGradient(for: screenTone).ignoresSafeArea())
            .navigationTitle("Tiện ích QR")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Xong") { showQRToolsSheet = false }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(isLight ? .light : .dark)
    }

    private func billDetailSheet(bill: TransferBill) -> some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 44))
                        .foregroundColor(.green)

                    Text("CHUYỂN TIỀN THÀNH CÔNG")
                        .font(.headline)
                        .foregroundColor(primaryText)

                    Text(CurrencyFormatter.vnd(bill.amount))
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(accent)

                    VStack(spacing: 8) {
                        billRow("Mã giao dịch", bill.referenceCode)
                        billRow("Người nhận", bill.recipientName)
                        billRow("STK nhận", bill.recipientAccount)
                        billRow("Ngân hàng nhận", bill.bankName)
                        billRow("STK nguồn", bill.senderAccount)
                        billRow("Nội dung / Ghi chú", bill.note)
                        billRow("Thời gian", bill.timestamp)
                    }
                    .padding(14)
                    .background(surface)
                    .cornerRadius(14)

                    QRCodeBoxView(
                        payload: bill.qrPayload,
                        accent: accent,
                        bgStyle: selectedQRBg
                    )
                }
                .padding()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.backgroundGradient(for: screenTone).ignoresSafeArea())
            .navigationTitle("Biên lai chuyển tiền")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Xong") { activeBill = nil }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(isLight ? .light : .dark)
    }

    private func billRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.caption)
                .foregroundColor(secondaryText)
            Spacer()
            Text(value)
                .font(.caption.bold())
                .foregroundColor(primaryText)
                .multilineTextAlignment(.trailing)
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

    private func addFunds(amount: Double, note: String) {
        balance += amount
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalNote = trimmedNote.isEmpty ? "Cộng tiền tài khoản" : trimmedNote
        let ref = CurrencyFormatter.makeRefCode()
        let now = CurrencyFormatter.nowString()

        let tx = BankTransaction(
            referenceCode: ref,
            recipientName: finalNote,
            recipientAccount: accountNumber,
            bankName: "HugiemBank",
            note: finalNote,
            amount: amount,
            isCredit: true,
            timestamp: now,
            qrPayload: "HGB|CREDIT|\(ref)|\(Int(amount))"
        )
        history.insert(tx, at: 0)
        savePersistedState()
        showBanner("Biến động: +\(CurrencyFormatter.vnd(amount)) • \(finalNote)", isCredit: true)
    }

    private func performTransferAndOpenBill() {
        let recipient = targetRecipientName.trimmingCharacters(in: .whitespacesAndNewlines)
        let acct = targetAccount.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNum = targetAmountText.replacingOccurrences(of: "[^0-9]", with: "", options: .regularExpression)

        guard !recipient.isEmpty else {
            showBanner("Vui lòng nhập tên người nhận.", isCredit: false)
            return
        }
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
            recipientName: recipient.uppercased(),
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

        let createdBill = TransferBill(
            referenceCode: ref,
            senderAccount: accountNumber,
            recipientName: recipient.uppercased(),
            recipientAccount: acct,
            bankName: bank,
            amount: amount,
            note: noteText,
            timestamp: now,
            qrPayload: qrCode
        )

        showBanner("Biến động: -\(CurrencyFormatter.vnd(amount)) • \(recipient.uppercased())", isCredit: false)

        targetRecipientName = ""
        targetAccount = ""
        targetAmountText = ""
        targetNote = ""

        showTransferSheet = false
        activeBill = createdBill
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
