import AuthenticationServices
import KiraKanitCore
import SwiftUI

struct SettingsSheet: View {
    let services: AppServices

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            SettingsView(services: services)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(L.actionClose) { dismiss() } }
                }
        }
    }
}

struct SettingsView: View {
    let services: AppServices

    @Environment(\.colorScheme) private var scheme
    @AppStorage("retentionYears") private var retentionYears = 3
    @State private var email = ""
    @State private var code = ""
    @State private var codeRequested = false
    @State private var appleNonce: String?
    @State private var showsPaywall = false
    @State private var confirmsSignOut = false
    @State private var confirmsDelete = false
    @State private var errorMessage: String?
    @State private var archiveURL: URL?
    @State private var isExporting = false

    private var auth: CloudAuthManager { services.auth }

    var body: some View {
        Form {
            account
            purchases
            data
            about
        }
        .maketForm()
        .navigationTitle(L.tabSettings)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showsPaywall) { PaywallSheet(purchaseManager: services.purchases) }
        .alert(L.signOutTitle, isPresented: $confirmsSignOut) {
            Button(L.actionCancel, role: .cancel) {}
            Button(L.actionSignOut, role: .destructive) {
                Task {
                    await auth.signOut()
                    clearDevice()
                }
            }
        } message: {
            Text(L.signOutMessage)
        }
        .alert(auth.isSignedIn ? L.deleteAccountTitle : L.deleteLocalTitle, isPresented: $confirmsDelete) {
            Button(L.actionCancel, role: .cancel) {}
            Button(L.actionDelete, role: .destructive) { Task { await deleteEverything() } }
        } message: {
            Text(auth.isSignedIn ? L.deleteAccountMessage : L.deleteLocalMessage)
        }
        .alert(L.errorTitle, isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button(L.actionOk, role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: Account

    private var account: some View {
        MaketSection(title: L.settingsAccount, footer: auth.isSignedIn ? nil : L.settingsAccountFooter) {
            if let session = auth.session {
                LabeledContent(
                    session.email.hasSuffix("privaterelay.appleid.com") ? L.accountAppleRelay : L.accountSignedIn,
                    value: session.email
                )
                LabeledContent(L.accountPending, value: services.uploads.pendingCount.formatted())
                Toggle(L.accountWifiOnly, isOn: Binding(
                    get: { services.uploads.wifiOnly },
                    set: { services.uploads.wifiOnly = $0 }
                ))
                Button(L.actionSignOut, role: .destructive) { confirmsSignOut = true }
                    .foregroundStyle(KK.pendingText)
            } else {
                SignInWithAppleButton(.signIn, onRequest: prepareApple, onCompletion: finishApple)
                    .signInWithAppleButtonStyle(scheme == .dark ? .white : .black)
                    .frame(height: 54)
                    .clipShape(.rect(cornerRadius: KiraKanitTokens.Radius.control))
                    .id(scheme)
                TextField(L.fieldEmail, text: $email)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .disabled(codeRequested)
                if codeRequested {
                    TextField(L.fieldCode, text: $code)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                    Button(L.actionVerifyCode) { Task { await verifyCode() } }
                        .buttonStyle(.maket())
                        .disabled(auth.isBusy || code.trimmingCharacters(in: .whitespacesAndNewlines).count != 6)
                    Button(L.actionResendCode) { Task { _ = await auth.sendEmailOtp(email: email) } }
                        .disabled(auth.isBusy)
                    Button(L.actionChangeEmail) {
                        codeRequested = false
                        code = ""
                        auth.statusMessage = nil
                    }
                } else {
                    Button(L.actionSendCode) { Task { codeRequested = await auth.sendEmailOtp(email: email) } }
                        .buttonStyle(.maket(.ink))
                        .disabled(auth.isBusy || !EmailValidation.isValid(email))
                }
            }
            if let message = auth.statusMessage {
                Text(message).font(KiraFont.callout).foregroundStyle(KK.muted)
            }
        }
    }

    private func verifyCode() async {
        guard await auth.verifyEmailOtp(email: email, code: code) else { return }
        codeRequested = false
        code = ""
        await services.processUploads()
    }

    private func prepareApple(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = AppleNonceHelper.randomNonceString()
        appleNonce = nonce
        request.requestedScopes = [.email]
        request.nonce = AppleNonceHelper.sha256(nonce)
    }

    private func finishApple(_ result: Result<ASAuthorization, any Error>) {
        let nonce = appleNonce
        appleNonce = nil
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let token = credential.identityToken.flatMap({ String(data: $0, encoding: .utf8) })
            else {
                auth.statusMessage = L.errorApple
                return
            }
            let authorizationCode = credential.authorizationCode.flatMap { String(data: $0, encoding: .utf8) }
            Task {
                if await auth.signInWithApple(idToken: token, rawNonce: nonce, authorizationCode: authorizationCode) {
                    await services.processUploads()
                }
            }
        case .failure(let error):
            if (error as? ASAuthorizationError)?.code != .canceled { auth.statusMessage = L.errorApple }
        }
    }

    // MARK: Other sections

    private var purchases: some View {
        MaketSection(title: L.settingsPurchase) {
            Button { showsPaywall = true } label: {
                Label(services.purchases.unlockedReportPack ? L.paywallActive : L.actionSeePack, systemImage: "bag")
            }
            Button { Task { await services.purchases.restorePurchases() } } label: {
                Label(L.actionRestore, systemImage: "arrow.clockwise")
            }
            if let message = services.purchases.lastStatusMessage {
                Text(message).font(KiraFont.callout).foregroundStyle(KK.muted)
            }
        }
    }

    private var data: some View {
        MaketSection(title: L.settingsData, footer: L.settingsDataFooter) {
            Picker(L.settingsRetention, selection: $retentionYears) {
                ForEach([1, 2, 3, 5, 10], id: \.self) { Text(L.retentionYears($0)).tag($0) }
                Text(L.retentionNever).tag(0)
            }
            if let archiveURL {
                ShareLink(item: archiveURL) { Label(L.actionShareArchive, systemImage: "square.and.arrow.up") }
            } else {
                Button(action: exportArchive) {
                    Label(isExporting ? L.exportWorking : L.settingsExport, systemImage: "archivebox")
                }
                .disabled(isExporting || services.store.reports.isEmpty)
            }
            Button(auth.isSignedIn ? L.actionDeleteAccount : L.actionDeleteLocal, role: .destructive) { confirmsDelete = true }
                .foregroundStyle(KK.pendingText)
        }
    }

    private var about: some View {
        MaketSection(title: L.settingsAbout, footer: L.legalBoundary) {
            let base = KiraKanitServerConfig.current().baseURL
            Link(L.linkPrivacy, destination: base.appending(path: "gizlilik"))
            Link(L.linkTerms, destination: base.appending(path: "kosullar"))
            if let mail = URL(string: "mailto:destek@kutluhangil.dev") {
                Link(L.linkSupport, destination: mail)
            }
            LabeledContent(L.settingsVersion, value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")
        }
    }

    private func exportArchive() {
        isExporting = true
        Task {
            defer { isExporting = false }
            do { archiveURL = try services.store.exportArchive() } catch { errorMessage = L.errorExport }
        }
    }

    private func deleteEverything() async {
        if auth.isSignedIn, await !auth.deleteCloudAccount() {
            errorMessage = auth.statusMessage ?? L.errorServer(0)
            return
        }
        clearDevice()
    }

    private func clearDevice() {
        services.uploads.clearAll()
        services.store.deleteAllLocalData()
        archiveURL = nil
    }
}
