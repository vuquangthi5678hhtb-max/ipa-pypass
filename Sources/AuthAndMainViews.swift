import SwiftUI
import LocalAuthentication
import PhotosUI

struct HugiemBankRootView: View {
    @State private var isAuthenticated = false
    @State private var selectedTheme: BankTheme = .darkCyan

    var body: some View {
        ZStack {
            selectedTheme.backgroundGradient.ignoresSafeArea()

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
        .preferredColorScheme(.dark)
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
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(theme.accentColor.opacity(0.18))
                        .frame(width: 78, height: 78)
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 34))
                        .foregroundColor(theme.accentColor)
                }

                Text("HugiemBank")
                    .font(.largeTitle.bold())
                    .foregroundColor(.white)

                Text("TK test: hungiem  •  MK: 240626")
                    .font(.caption.monospaced())
                    .foregroundColor(.white.opacity(0.6))
            }

            VStack(spacing: 14) {
                TextField("Tên đăng nhập", text: $username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(14)
                    .background(theme.cardSurface)
                    .cornerRadius(12)
                    .foregroundColor(.white)

                SecureField("Mật khẩu", text: $password)
                    .padding(14)
                    .background(theme.cardSurface)
                    .cornerRadius(12)
                    .foregroundColor(.white)

                if let errorText {
                    Text(errorText)
                        .font(.footnote)
                        .foregroundColor(.red.opacity(0.9))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(action: checkCredentials) {
                    Text("Đăng nhập")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(14)
                        .background(theme.accentColor)
                        .foregroundColor(.black)
                        .cornerRadius(12)
                }

                Button(action: authenticateWithFaceID) {
                    HStack(spacing: 8) {
                        Image(systemName: "faceid")
                        Text("Đăng nhập bằng Face ID")
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(13)
                    .background(theme.cardSurface)
                    .foregroundColor(theme.accentColor)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(theme.accentColor.opacity(0.4), lineWidth: 1)
                    )
                }
            }
            .padding(.horizontal, 20)

            Spacer()
        }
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

    @State private var accountHolder = "PHAM NGOC HUNG ANH"
    @State private var accountNumber = "8888 2406 2026"
    @State private var balance: Double = 15_000_000
    @State private var hideBalance = false

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var avatarImage: UIImage?

    @State private var showAddMoneySheet = false
    @State private var addMoneyInput = ""

    @State private var targetBank = "MB Bank"
    @State private var targetAccount = ""
    @State private var targetAmountText = ""
    @State private var targetNote = ""
    @State private var customQRPayload = ""

    @State private var showQRToolsSheet = false
    @State private var qrModeTab = 0

    @State private var activeBill: TransferBill?
    @State private var debitBannerText: String?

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

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                theme.backgroundGradient.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        headerSection
                        balanceCard
                        quickActionsRow
                        customizeSection
                        transferSection
                        historySection
                    }
                    .padding()
                }

                if let banner = debitBannerText {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.down.circle.fill")
                            .foregroundColor(.red)
                            .font(.title3)
                        Text(banner)
                            .font(.footnote.weight(.semibold))
                            .foregroundColor(.white)
                        Spacer()
                        Button {
                            withAnimation { debitBannerText = nil }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.caption.bold())
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                    .padding(14)
                    .background(Color(red: 0.22, green: 0.07, blue: 0.09))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.red.opacity(0.5), lineWidth: 1)
                    )
                    .cornerRadius(14)
                    .padding(.horizontal)
                    .padding(.top, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .navigationTitle("HugiemBank")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Khoá") {
                        onLogout()
                    }
                    .foregroundColor(theme.accentColor)
                }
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
            .sheet(isPresented: $showAddMoneySheet) {
                addMoneySheetView
            }
            .sheet(isPresented: $showQRToolsSheet) {
                qrToolsSheetView
            }
            .sheet(item: $activeBill) { bill in
                billDetailSheet(bill: bill)
            }
        }
    }

    private var headerSection: some View {
        HStack(spacing: 12) {
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                ZStack(alignment: .bottomTrailing) {
                    if let avatarImage {
                        Image(uiImage: avatarImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 54, height: 54)
                            .clipShape(Circle())
                    } else {
                        Circle()
                            .fill(theme.accentColor.opacity(0.22))
                            .frame(width: 54, height: 54)
                            .overlay(
                                Text("H")
                                    .font(.title2.bold())
                                    .foregroundColor(theme.accentColor)
                            )
                    }

                    Image(systemName: "camera.circle.fill")
                        .foregroundColor(.white)
                        .background(Circle().fill(Color.black))
                        .font(.subheadline)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Xin chào,")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.65))
                Text(accountHolder)
                    .font(.headline)
                    .foregroundColor(.white)
            }

            Spacer()
        }
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("STK: \(accountNumber)")
                    .font(.caption.monospaced())
                    .foregroundColor(.white.opacity(0.75))
                Spacer()
                Button {
                    hideBalance.toggle()
                } label: {
                    Image(systemName: hideBalance ? "eye.slash" : "eye")
                        .foregroundColor(theme.accentColor)
                }
            }

            Text("Số dư khả dụng")
                .font(.caption)
                .foregroundColor(.white.opacity(0.65))

            Text(hideBalance ? "••••••••••" : CurrencyFormatter.vnd(balance))
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.cardSurface)
        .cornerRadius(18)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(theme.accentColor.opacity(0.35), lineWidth: 1)
        )
    }

    private var quickActionsRow: some View {
        HStack(spacing: 12) {
            Button {
                addMoneyInput = ""
                showAddMoneySheet = true
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Cộng tiền")
                }
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(14)
                .background(theme.accentColor)
                .foregroundColor(.black)
                .cornerRadius(14)
            }

            Button {
                qrModeTab = 0
                showQRToolsSheet = true
            } label: {
                HStack {
                    Image(systemName: "qrcode.viewfinder")
                    Text("QR & Quét mã")
                }
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(14)
                .background(theme.cardSurface)
                .foregroundColor(.white)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(theme.accentColor.opacity(0.3), lineWidth: 1)
                )
            }
        }
    }

    private var customizeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Giao diện & Ảnh đại diện")
                .font(.headline)
                .foregroundColor(.white)

            HStack(spacing: 10) {
                ForEach(BankTheme.allCases) { item in
                    Button {
                        withAnimation { theme = item }
                    } label: {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(item.accentColor)
                                .frame(width: 10, height: 10)
                            Text(item.rawValue)
                                .font(.caption.bold())
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .frame(maxWidth: .infinity)
                        .background(theme == item ? item.accentColor.opacity(0.22) : theme.cardSurface)
                        .foregroundColor(.white)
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
                        .font(.caption)
                }
                .font(.subheadline)
                .padding(12)
                .background(theme.cardSurface)
                .foregroundColor(.white.opacity(0.9))
                .cornerRadius(12)
            }
        }
        .padding(16)
        .background(theme.cardSurface)
        .cornerRadius(16)
    }

    private var transferSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Chuyển tiền")
                .font(.headline)
                .foregroundColor(.white)

            TextField("Ngân hàng nhận (VD: Vietcombank, MB, Techcombank)", text: $targetBank)
                .padding(12)
                .background(Color.black.opacity(0.25))
                .cornerRadius(10)
                .foregroundColor(.white)

            TextField("Số tài khoản nhận", text: $targetAccount)
                .keyboardType(.numberPad)
                .padding(12)
                .background(Color.black.opacity(0.25))
                .cornerRadius(10)
                .foregroundColor(.white)

            TextField("Số tiền chuyển (VND)", text: $targetAmountText)
                .keyboardType(.numberPad)
                .padding(12)
                .background(Color.black.opacity(0.25))
                .cornerRadius(10)
                .foregroundColor(.white)

            TextField("Nội dung chuyển khoản", text: $targetNote)
                .padding(12)
                .background(Color.black.opacity(0.25))
                .cornerRadius(10)
                .foregroundColor(.white)

            Button(action: performTransfer) {
                Text("Chuyển tiền & Xuất bill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(14)
                    .background(theme.accentColor)
                    .foregroundColor(.black)
                    .cornerRadius(12)
            }
        }
        .padding(16)
        .background(theme.cardSurface)
        .cornerRadius(16)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Lịch sử giao dịch")
                .font(.headline)
                .foregroundColor(.white)

            ForEach(history) { tx in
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
                        VStack(alignment: .leading, spacing: 3) {
                            Text(tx.isCredit ? tx.recipientName : "\(tx.bankName) • \(tx.recipientAccount)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.white)
                            Text(tx.timestamp)
                                .font(.caption2)
                                .foregroundColor(.white.opacity(0.6))
                        }
                        Spacer()
                        Text("\(tx.isCredit ? "+" : "-")\(CurrencyFormatter.vnd(tx.amount))")
                            .font(.subheadline.bold())
                            .foregroundColor(tx.isCredit ? .green : .red)
                    }
                    .padding(.vertical, 8)
                }
                Divider().background(Color.white.opacity(0.1))
            }
        }
        .padding(16)
        .background(theme.cardSurface)
        .cornerRadius(16)
    }

    private var addMoneySheetView: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("Nhập số tiền muốn cộng vào tài khoản")
                    .font(.headline)
                    .foregroundColor(.white)

                TextField("Ví dụ: 5000000", text: $addMoneyInput)
                    .keyboardType(.numberPad)
                    .padding(14)
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(12)
                    .foregroundColor(.white)

                HStack(spacing: 10) {
                    ForEach([1_000_000, 5_000_000, 10_000_000], id: \.self) { presetMil in
                        let preset = Double(presetMil)
                        Button("+\(presetMil / 1_000_000)tr") {
                            balance += preset
                            recordCredit(amount: preset, note: "Cộng tiền nhanh")
                            showAddMoneySheet = false
                        }
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(10)
                        .background(theme.accentColor.opacity(0.2))
                        .foregroundColor(theme.accentColor)
                        .cornerRadius(10)
                    }
                }

                Button("Xác nhận cộng tiền") {
                    let clean = addMoneyInput.replacingOccurrences(of: "[^0-9]", with: "", options: .regularExpression)
                    if let val = Double(clean), val > 0 {
                        balance += val
                        recordCredit(amount: val, note: "Cộng tiền thủ công")
                        showAddMoneySheet = false
                    }
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(14)
                .background(theme.accentColor)
                .foregroundColor(.black)
                .cornerRadius(12)

                Spacer()
            }
            .padding()
            .background(Color(red: 0.07, green: 0.09, blue: 0.14).ignoresSafeArea())
            .navigationTitle("Cộng tiền")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { showAddMoneySheet = false }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var qrToolsSheetView: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Picker("Chế độ", selection: $qrModeTab) {
                    Text("Tạo mã QR").tag(0)
                    Text("Quét mã QR").tag(1)
                }
                .pickerStyle(.segmented)

                if qrModeTab == 0 {
                    TextField("Nhập nội dung hoặc STK để tạo QR ngẫu nhiên", text: $customQRPayload)
                        .padding(12)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(10)
                        .foregroundColor(.white)

                    Button("Sinh mã QR mới") {
                        let base = customQRPayload.trimmingCharacters(in: .whitespacesAndNewlines)
                        let prefix = base.isEmpty ? "HGB-QR" : base
                        customQRPayload = "\(prefix)-\(Int.random(in: 10000...99999))"
                    }
                    .font(.subheadline.bold())
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(theme.accentColor.opacity(0.2))
                    .foregroundColor(theme.accentColor)
                    .cornerRadius(10)

                    QRCodeBoxView(
                        payload: customQRPayload.isEmpty ? "HGB-QR-\(Int.random(in: 10000...99999))" : customQRPayload,
                        accent: theme.accentColor
                    )
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 18)
                            .fill(Color.black.opacity(0.55))
                            .frame(height: 240)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18)
                                    .stroke(theme.accentColor, style: StrokeStyle(lineWidth: 2, dash: [8]))
                            )

                        VStack(spacing: 10) {
                            Image(systemName: "viewfinder")
                                .font(.system(size: 46))
                                .foregroundColor(theme.accentColor)
                            Text("Khung quét mã QR")
                                .font(.headline)
                                .foregroundColor(.white)
                            Text("Bấm nút dưới để điền nhanh STK mẫu từ mã QR")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.65))
                        }
                    }

                    Button("Điền STK mẫu từ mã QR") {
                        targetBank = "MB Bank"
                        targetAccount = "0987654321"
                        showQRToolsSheet = false
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(14)
                    .background(theme.accentColor)
                    .foregroundColor(.black)
                    .cornerRadius(12)
                }

                Spacer()
            }
            .padding()
            .background(Color(red: 0.07, green: 0.09, blue: 0.14).ignoresSafeArea())
            .navigationTitle("Tiện ích QR")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Xong") { showQRToolsSheet = false }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func billDetailSheet(bill: TransferBill) -> some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 48))
                        .foregroundColor(.green)

                    Text("CHUYỂN TIỀN THÀNH CÔNG")
                        .font(.headline)
                        .foregroundColor(.white)

                    Text(CurrencyFormatter.vnd(bill.amount))
                        .font(.system(size: 30, weight: .bold))
                        .foregroundColor(theme.accentColor)

                    VStack(spacing: 10) {
                        billRow("Mã giao dịch", bill.referenceCode)
                        billRow("Ngân hàng nhận", bill.bankName)
                        billRow("STK nhận", bill.recipientAccount)
                        billRow("STK nguồn", bill.senderAccount)
                        billRow("Nội dung", bill.note.isEmpty ? "Chuyển khoản HugiemBank" : bill.note)
                        billRow("Thời gian", bill.timestamp)
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(14)

                    QRCodeBoxView(payload: bill.qrPayload, accent: theme.accentColor)
                }
                .padding()
            }
            .background(Color(red: 0.07, green: 0.09, blue: 0.14).ignoresSafeArea())
            .navigationTitle("Biên lai giao dịch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { activeBill = nil }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func billRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
            Spacer()
            Text(value)
                .font(.caption.bold())
                .foregroundColor(.white)
        }
    }

    private func performTransfer() {
        let acct = targetAccount.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNum = targetAmountText.replacingOccurrences(of: "[^0-9]", with: "", options: .regularExpression)
        guard !acct.isEmpty, let amount = Double(cleanNum), amount > 0, amount <= balance else { return }

        balance -= amount
        let now = CurrencyFormatter.nowString()
        let ref = CurrencyFormatter.makeRefCode()
        let noteText = targetNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Chuyen tien HugiemBank"
            : targetNote.trimmingCharacters(in: .whitespacesAndNewlines)
        let qrCode = "HGB|\(ref)|\(targetBank)|\(acct)|\(Int(amount))"

        let tx = BankTransaction(
            referenceCode: ref,
            recipientName: accountHolder,
            recipientAccount: acct,
            bankName: targetBank.isEmpty ? "HugiemBank" : targetBank,
            note: noteText,
            amount: amount,
            isCredit: false,
            timestamp: now,
            qrPayload: qrCode
        )
        history.insert(tx, at: 0)

        activeBill = TransferBill(
            referenceCode: ref,
            senderAccount: accountNumber,
            recipientAccount: acct,
            bankName: tx.bankName,
            amount: amount,
            note: noteText,
            timestamp: now,
            qrPayload: qrCode
        )

        withAnimation(.spring()) {
            debitBannerText = "Biến động số dư: -\(CurrencyFormatter.vnd(amount)) • STK \(acct)"
        }

        targetAccount = ""
        targetAmountText = ""
        targetNote = ""
    }

    private func recordCredit(amount: Double, note: String) {
        let tx = BankTransaction(
            referenceCode: CurrencyFormatter.makeRefCode(),
            recipientName: note,
            recipientAccount: accountNumber,
            bankName: "HugiemBank",
            note: note,
            amount: amount,
            isCredit: true,
            timestamp: CurrencyFormatter.nowString(),
            qrPayload: "HGB|CREDIT|\(Int(amount))|\(UUID().uuidString.prefix(6))"
        )
        history.insert(tx, at: 0)
    }
}
