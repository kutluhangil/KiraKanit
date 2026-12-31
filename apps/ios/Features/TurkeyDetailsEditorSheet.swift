import KiraKanitCore
import SwiftUI

/// The handover fields shared by the new-report form and the later editor.
struct HandoverFields: View {
    @Binding var details: TurkeyHandoverDetails
    var showsRefundNote = false

    var body: some View {
        MaketSection(title: L.sectionPaint, footer: L.sectionPaintFooter) {
            Picker(L.fieldPaint, selection: $details.paintCondition) {
                ForEach(PaintCondition.allCases, id: \.self) { Text(ChoiceLabel.text($0.rawValue)).tag($0) }
            }
            TextField(L.fieldPaintNote, text: $details.paintNote)
        }

        MaketSection(title: L.sectionKeys) {
            Stepper(L.fieldDoorKeys(details.keys.doorKeys), value: $details.keys.doorKeys, in: 0...15)
            Stepper(L.fieldBuildingTags(details.keys.buildingTags), value: $details.keys.buildingTags, in: 0...10)
            Stepper(L.fieldRemotes(details.keys.garageRemotes), value: $details.keys.garageRemotes, in: 0...10)
            Stepper(L.fieldMailboxKeys(details.keys.mailboxKeys), value: $details.keys.mailboxKeys, in: 0...10)
            Stepper(L.fieldSiteCards(details.keys.siteCards), value: $details.keys.siteCards, in: 0...10)
            Toggle(L.fieldLockChanged, isOn: $details.keys.lockChanged)
        }

        MaketSection(title: L.sectionDeposit, footer: L.sectionDepositFooter) {
            HStack {
                TextField(L.fieldDeposit, text: $details.deposit.amount).keyboardType(.decimalPad)
                Picker(L.fieldCurrency, selection: $details.deposit.currency) {
                    ForEach(ChoiceLabel.currencies, id: \.self) { Text(ChoiceLabel.text($0)).tag($0) }
                }
                .labelsHidden()
            }
            Picker(L.fieldPayment, selection: $details.deposit.paymentMethod) {
                ForEach(ChoiceLabel.paymentMethods, id: \.self) { Text(ChoiceLabel.text($0)).tag($0) }
            }
            if showsRefundNote {
                TextField(L.fieldRefundNote, text: $details.deposit.refundNote, axis: .vertical).lineLimit(2...4)
            }
            Toggle(L.fieldDuesCleared, isOn: $details.duesCleared)
            if !details.duesCleared { TextField(L.fieldDuesNote, text: $details.duesNote) }
        }

        MaketSection(title: L.sectionSystems) {
            Picker(L.fieldBoiler, selection: $details.systems.combiStatus) {
                ForEach(ChoiceLabel.systemStatuses, id: \.self) { Text(ChoiceLabel.text($0)).tag($0) }
            }
            LabeledField(L.fieldDamp, text: $details.systems.dampnessStatus)
            LabeledField(L.fieldWindows, text: $details.systems.windowsStatus)
            LabeledField(L.fieldPlumbing, text: $details.systems.plumbingStatus)
        }
    }
}

struct LabeledField: View {
    private let title: String
    @Binding private var text: String

    init(_ title: String, text: Binding<String>) {
        self.title = title
        _text = text
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(KiraFont.caption).foregroundStyle(KK.muted)
            TextField(title, text: $text)
        }
    }
}

struct TurkeyDetailsEditorSheet: View {
    let store: KiraKanitStore
    let report: InspectionReport

    @Environment(\.dismiss) private var dismiss
    @State private var details: TurkeyHandoverDetails

    init(store: KiraKanitStore, report: InspectionReport) {
        self.store = store
        self.report = report
        _details = State(initialValue: report.turkeyDetails)
    }

    var body: some View {
        let isLocked = report.status == .locked
        NavigationStack {
            Form {
                if isLocked {
                    Section { Text(L.lockedNotice(report.version + 1)).listRowBackground(KK.surface) }
                }
                Group {
                    if report.kind == .moveOut { handover }
                    HandoverFields(details: $details, showsRefundNote: true)
                }
                .disabled(isLocked)
            }
            .maketForm()
            .navigationTitle(L.detailsTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(isLocked ? L.actionClose : L.actionCancel) { dismiss() }
                }
                if !isLocked {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(L.actionSave) {
                            store.updateTurkeyDetails(reportId: report.id, details: details)
                            dismiss()
                        }
                    }
                }
            }
        }
    }

    private var handover: some View {
        MaketSection(title: L.handoverTitle, footer: L.handoverFooter) {
            TextField(L.fieldReturnedAt, text: $details.handover.keysReturnedAt)
            TextField(L.fieldReceivedBy, text: $details.handover.receivedBy)
            TextField(L.fieldStatement, text: $details.handover.tbk335Statement, axis: .vertical).lineLimit(3...8)
            if details.handover.tbk335Statement.isEmpty {
                Button(L.actionUseSample) { details.handover.tbk335Statement = MoveOutHandover.sampleStatement }
            }
        }
    }
}

extension MoveOutHandover {
    /// Printed in the Turkish PDF, so it stays Turkish in every interface language.
    static let sampleStatement = "Taşınmaz bu tarih itibarıyla tahliye edilip anahtarlar teslim alınmıştır; TBK md. 335 uyarınca bildirilen eksikler hasar listesiyle sınırlıdır."
}
