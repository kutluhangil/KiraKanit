import KiraKanitCore
import SwiftUI

struct ApprovalView: View {
    let services: AppServices
    let flow: RoomFlow

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turn = -38.0

    private var store: KiraKanitStore { services.store }

    var body: some View {
        ScrollView {
            if let report = store.activeReport {
                let isLocked = report.status == .locked
                VStack(spacing: KiraKanitTokens.Spacing.md) {
                    ScreenHeading(
                        title: isLocked ? L.approvalTitleLocked : L.approvalTitleOpen,
                        subtitle: isLocked ? L.approvalSubtitleLocked : L.approvalSubtitleOpen
                    )
                    if horizontalSizeClass == .regular {
                        HStack(alignment: .top, spacing: 28) {
                            model(report, isLocked: isLocked, height: 520)
                            cards(report, isLocked: isLocked).frame(maxWidth: 420)
                        }
                    } else {
                        model(report, isLocked: isLocked, height: 320)
                        cards(report, isLocked: isLocked)
                    }
                }
                .padding(KiraKanitTokens.Spacing.lg)
                .animation(.kira(reduceMotion: reduceMotion), value: isLocked)
            } else {
                EmptyHome(title: L.emptyReportTitle, message: L.emptyApprovalMessage)
            }
        }
        .maketScreen()
        .sensoryFeedback(.success, trigger: store.activeReport?.status == .locked) { _, locked in locked }
    }

    private func model(_ report: InspectionReport, isLocked: Bool, height: CGFloat) -> some View {
        HomeModelView(rooms: report.rooms, turn: $turn, showsRoof: true, roofClosed: isLocked)
            .frame(height: height)
            .id(report.id)
    }

    private func cards(_ report: InspectionReport, isLocked: Bool) -> some View {
        VStack(spacing: KiraKanitTokens.Spacing.md) {
            VStack(spacing: 0) {
                ForEach(partyRows(report), id: \.title) { row in
                    HStack {
                        Text(row.title).font(KiraFont.headline)
                        Spacer(minLength: 12)
                        Text(row.state)
                            .font(KiraFont.text(15, .bold))
                            .foregroundStyle(row.isDone ? KK.ink : KK.pendingText)
                    }
                    .padding(.vertical, 10)
                    .frame(minHeight: 56)
                    Divider().overlay(KK.divider)
                }
                VStack(spacing: 10) {
                    if isLocked {
                        Button(L.actionNewVersion(report.version + 1)) { store.createNewVersion(fromReportId: report.id) }
                            .buttonStyle(.maket(.ink))
                    } else {
                        Button(L.actionFaceToFace) { flow.sheet = .faceToFace }.buttonStyle(.maket())
                        Button { flow.sheet = .share } label: { Label(L.actionSendLink, systemImage: "link") }
                            .buttonStyle(.maket(.quiet))
                    }
                }
                .padding(.vertical, KiraKanitTokens.Spacing.md)
            }
            .padding(.horizontal, KiraKanitTokens.Spacing.lg)
            .background(KK.surface, in: .rect(cornerRadius: KiraKanitTokens.Radius.card))

            VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.sm) {
                Text(L.pdfTitle).font(KiraFont.section)
                Text(L.pdfSubtitle)
                    .font(KiraFont.callout)
                    .foregroundStyle(KK.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    if services.purchases.canExportOrShare(isDemoReport: report.isDemo) {
                        flow.sheet = .pdf
                    } else {
                        flow.sheet = .paywall
                    }
                } label: {
                    Label(L.actionPdf, systemImage: "doc.richtext")
                }
                .buttonStyle(.maket(.ink))
                if report.kind == .moveOut {
                    Button { flow.sheet = .handover } label: { Label(L.handoverTitle, systemImage: "key.fill") }
                        .buttonStyle(.maket(.quiet))
                }
            }
            .maketCard()

            if !report.approvals.isEmpty { history(report) }

            VStack(alignment: .leading, spacing: 6) {
                Text(L.fingerprintTitle).font(KiraFont.headline)
                Text(report.manifestSha256 ?? report.computeCurrentManifest())
                    .font(KiraFont.hash)
                    .textSelection(.enabled)
                Text(L.integrityFooterNote).font(KiraFont.caption).foregroundStyle(KK.muted)
                Text(L.legalBoundary).font(KiraFont.caption).foregroundStyle(KK.muted)
            }
            .maketCard()
        }
    }

    private struct PartyRow {
        let title: String
        let state: String
        let isDone: Bool
    }

    /// One row per named party; the latest decision under the same name wins.
    private func partyRows(_ report: InspectionReport) -> [PartyRow] {
        let named = report.parties.isEmpty ? [(L.partyOther, L.partyOther)] : report.parties.map { ($0.name, L.partyRow($0.role.label, $0.name)) }
        return named.map { name, title in
            let decision = report.approvals.last { $0.partyName.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
            switch decision?.decision {
            case "approved": return PartyRow(title: title, state: L.statusApproved, isDone: true)
            case "disputed": return PartyRow(title: title, state: L.statusDisputed, isDone: false)
            default:
                return report.status == .locked
                    ? PartyRow(title: title, state: L.statusPrepared, isDone: true)
                    : PartyRow(title: title, state: L.statusSent, isDone: false)
            }
        }
    }

    private func history(_ report: InspectionReport) -> some View {
        VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.sm) {
            Text(L.historyTitle).font(KiraFont.section)
            ForEach(report.approvals) { item in
                VStack(alignment: .leading, spacing: 2) {
                    Text(L.historyRow(item.partyName, item.decision == "approved" ? L.statusApproved : L.statusDisputed))
                        .font(KiraFont.headline)
                    Text(item.decidedAt.formatted(date: .long, time: .shortened))
                        .font(KiraFont.caption)
                        .foregroundStyle(KK.muted)
                    Text(item.ipPrefix == "unknown" ? L.historyLocal : L.historyRemote(item.verifiedEmail, item.ipPrefix))
                        .font(KiraFont.caption)
                        .foregroundStyle(KK.muted)
                    if let note = item.note {
                        Text(note).font(KiraFont.callout).foregroundStyle(KK.pendingText)
                    }
                }
            }
        }
        .maketCard()
    }
}

/// Both people are in the room: each reads the report and approves under their own name.
struct FaceToFaceSheet: View {
    let store: KiraKanitStore
    let report: InspectionReport

    @Environment(\.dismiss) private var dismiss
    @State private var tenant: String
    @State private var landlord: String
    @State private var tenantApproves = false
    @State private var landlordApproves = false
    @State private var objector: PartyRole = .landlord
    @State private var objection = ""

    init(store: KiraKanitStore, report: InspectionReport) {
        self.store = store
        self.report = report
        _tenant = State(initialValue: report.parties.first { $0.role == .tenant }?.name ?? "")
        _landlord = State(initialValue: report.parties.first { $0.role == .landlord }?.name ?? "")
    }

    private var bothApprove: Bool {
        tenantApproves && landlordApproves && !tenant.isBlank && !landlord.isBlank
    }

    private var objectorName: String { objector == .tenant ? tenant : landlord }

    var body: some View {
        NavigationStack {
            Form {
                party(.tenant, name: $tenant, approves: $tenantApproves)
                party(.landlord, name: $landlord, approves: $landlordApproves, footer: L.faceToFaceFooter)
                Section {
                    Button(L.actionApproveLock) {
                        store.recordJointApproval(reportId: report.id, partyNames: [tenant, landlord])
                        dismiss()
                    }
                    .buttonStyle(.maket())
                    .disabled(!bothApprove)
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                MaketSection(title: L.objectionTitle, footer: L.objectionFooter) {
                    Picker(L.objectionWho, selection: $objector) {
                        ForEach([PartyRole.tenant, .landlord], id: \.self) { Text($0.label).tag($0) }
                    }
                    TextField(L.objectionPlaceholder, text: $objection, axis: .vertical).lineLimit(3...6)
                }
                Section {
                    Button(L.actionObject, action: recordObjection)
                        .buttonStyle(.maket(.danger))
                        .disabled(objectorName.isBlank || objection.trimmingCharacters(in: .whitespacesAndNewlines).count < 3)
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
            .maketForm()
            .navigationTitle(L.faceToFaceTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.actionCancel) { dismiss() } }
            }
        }
    }

    private func party(_ role: PartyRole, name: Binding<String>, approves: Binding<Bool>, footer: String? = nil) -> some View {
        MaketSection(title: role.label, footer: footer) {
            TextField(L.fieldPartyName, text: name).textContentType(.name)
            Toggle(L.faceToFaceConfirm, isOn: approves)
        }
    }

    private func recordObjection() {
        store.recordApproval(
            reportId: report.id,
            partyName: objectorName.trimmingCharacters(in: .whitespacesAndNewlines),
            decision: "disputed",
            note: objection.trimmingCharacters(in: .whitespacesAndNewlines),
            verifiedEmail: "yüz yüze, e-posta doğrulanmadı",
            ipAddress: "local-device"
        )
        dismiss()
    }
}

extension String {
    var isBlank: Bool { trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}

struct ShareLinkSheet: View {
    let services: AppServices
    let reportId: String

    @Environment(\.dismiss) private var dismiss
    @State private var recipient = ""
    @State private var recipientPartyId: String?
    @State private var shareURL: URL?
    @State private var message: String?
    @State private var isOutdated = false
    @State private var isWorking = false
    @State private var showsPaywall = false
    @State private var showsAccount = false

    private var report: InspectionReport? { services.store.reports.first { $0.id == reportId } }

    var body: some View {
        NavigationStack {
            Form {
                if let report {
                    if report.isDemo {
                        MaketSection(title: L.shareLinkTitle, footer: L.shareDemoFooter) {
                            ShareLink(item: KiraKanitServerConfig.current().baseURL.appending(path: "onay/demo")) {
                                Label(L.actionShareDemo, systemImage: "square.and.arrow.up")
                            }
                        }
                    } else {
                        linkSection(report)
                        if services.auth.isSignedIn {
                            MaketSection(title: L.shareStatusTitle) {
                                Button { Task { await refresh() } } label: {
                                    Label(L.actionRefreshStatus, systemImage: "arrow.triangle.2.circlepath")
                                }
                                .disabled(isWorking)
                            }
                        }
                    }
                }
                if let message {
                    Section {
                        Text(message).font(KiraFont.callout).listRowBackground(KK.surface)
                        if isOutdated, let report {
                            Button(L.actionNewVersion(report.version + 1)) {
                                if services.store.createNewVersion(fromReportId: report.id) != nil { dismiss() }
                            }
                            .listRowBackground(KK.surface)
                        }
                    }
                }
            }
            .maketForm()
            .navigationTitle(L.shareLinkTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.actionClose) { dismiss() } }
            }
            .sheet(isPresented: $showsPaywall) { PaywallSheet(purchaseManager: services.purchases) }
            .sheet(isPresented: $showsAccount) { SettingsSheet(services: services) }
        }
    }

    @ViewBuilder
    private func linkSection(_ report: InspectionReport) -> some View {
        if services.auth.isSignedIn {
            MaketSection(title: L.shareRecipientTitle, footer: L.shareLinkFooter) {
                if report.parties.count > 1 {
                    Picker(L.fieldRecipientParty, selection: $recipientPartyId) {
                        ForEach(report.parties) { party in
                            Text(party.name.isBlank ? party.role.label : party.name).tag(Optional(party.id))
                        }
                    }
                }
                TextField(L.fieldRecipientEmail, text: $recipient)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button {
                    guard services.purchases.canExportOrShare(isDemoReport: false) else {
                        showsPaywall = true
                        return
                    }
                    Task { await createLink(report) }
                } label: {
                    HStack {
                        Label(isWorking ? L.shareWorking : L.actionCreateLink, systemImage: "link.badge.plus")
                        if isWorking {
                            Spacer()
                            ProgressView()
                        }
                    }
                }
                .disabled(isWorking)
                if let shareURL {
                    ShareLink(item: CloudSyncService.buildWhatsAppShareText(report: report, shareURL: shareURL.absoluteString)) {
                        Label(L.actionShareLink, systemImage: "square.and.arrow.up")
                    }
                    Text(shareURL.absoluteString).font(KiraFont.hash).textSelection(.enabled)
                }
            }
            .onAppear {
                guard recipientPartyId == nil else { return }
                recipientPartyId = (report.parties.first { $0.role != .tenant } ?? report.parties.first)?.id
            }
            .onChange(of: recipientPartyId, initial: true) { _, id in
                let hint = report.parties.first { $0.id == id }?.contactHint ?? ""
                recipient = EmailValidation.isValid(hint) ? hint : ""
            }
        } else {
            MaketSection(title: L.shareSignInTitle, footer: L.shareSignInFooter) {
                Button { showsAccount = true } label: { Label(L.actionSignIn, systemImage: "person.crop.circle") }
            }
        }
    }

    private func createLink(_ report: InspectionReport) async {
        guard let session = services.auth.session else { return }
        isWorking = true
        message = nil
        defer { isWorking = false }
        do {
            let response = try await CloudSyncService.syncAndCreateShareLink(
                report: report,
                store: services.store,
                uploadQueue: services.uploads,
                authManager: services.auth,
                session: session,
                recipientEmail: recipient,
                recipientPartyId: recipientPartyId
            )
            shareURL = URL(string: response.share_url)
            message = L.shareLinkReady
        } catch {
            message = error.localizedDescription
        }
    }

    private func refresh() async {
        guard let session = services.auth.session else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            let isCurrent = try await CloudSyncService.refreshReportStatus(
                reportId: reportId,
                store: services.store,
                authManager: services.auth,
                session: session
            )
            isOutdated = !isCurrent
            message = isCurrent ? L.shareStatusNow(report?.status.label ?? "") : L.shareStatusOutdated
        } catch {
            message = error.localizedDescription
        }
    }
}
