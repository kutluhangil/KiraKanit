import KiraKanitCore
import SwiftUI

public struct TurkeyDetailsEditorSheet: View {
    @Bindable var store: KiraKanitStore
    let report: InspectionReport
    @Environment(\.dismiss) private var dismiss

    @State private var details: TurkeyHandoverDetails
    @State private var didSave = false

    private let currencies = ["TL", "USD", "EUR", "Gram Altın"]
    private let paymentMethods = ["IBAN / Havale", "Vadeli Hesap (TBK 342)", "Elden"]
    private let quickStatuses = ["Çalışıyor", "Sorunlu / Bakım Gerekli", "Yok"]

    public init(store: KiraKanitStore, report: InspectionReport) {
        self.store = store
        self.report = report
        _details = State(initialValue: report.turkeyDetails)
    }

    private var isLocked: Bool {
        report.status == .locked
    }

    public var body: some View {
        NavigationStack {
            Form {
                if isLocked {
                    Section {
                        Text("Kilitli tutanakta teslim/depozito bilgileri değiştirilemez; yeni sürüm (v\(report.version + 1)) açın.")
                            .font(KiraKanitFont.body(13))
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Boya ve Daire Durumu (TBK md. 334)") {
                    Picker("Daire tipi", selection: $details.apartmentType) {
                        ForEach(ApartmentType.allCases, id: \.self) { t in Text(t.labelTR).tag(t) }
                    }
                    Toggle("Eşyalı daire", isOn: $details.furnished)
                    Picker("Boya durumu", selection: $details.paintCondition) {
                        ForEach(PaintCondition.allCases, id: \.self) { c in Text(c.labelTR).tag(c) }
                    }
                    TextField("Boya rengi / not", text: $details.paintNote)
                }
                .disabled(isLocked)

                Section("Anahtar, Kart ve Kumanda Envanteri") {
                    Stepper("Çelik kapı anahtarı: \(details.keys.doorKeys)", value: $details.keys.doorKeys, in: 0...15)
                    Toggle("Kilit/göbek değiştirildi", isOn: $details.keys.lockChanged)
                    Stepper("Bina giriş tag / kart: \(details.keys.buildingTags)", value: $details.keys.buildingTags, in: 0...10)
                    Stepper("Otopark / garaj kumandası: \(details.keys.garageRemotes)", value: $details.keys.garageRemotes, in: 0...10)
                    Stepper("Posta kutusu / depo anahtarı: \(details.keys.mailboxKeys)", value: $details.keys.mailboxKeys, in: 0...10)
                    Stepper("Site giriş kartı: \(details.keys.siteCards)", value: $details.keys.siteCards, in: 0...10)
                }
                .disabled(isLocked)

                Section("Depozito (Güvence Bedeli) ve Aidat") {
                    HStack {
                        TextField("Tutar (ör. 40.000)", text: $details.deposit.amount)
                            .keyboardType(.decimalPad)
                        Picker("", selection: $details.deposit.currency) {
                            ForEach(currencies, id: \.self) { cur in Text(cur).tag(cur) }
                        }
                        .labelsHidden()
                    }
                    Picker("Ödeme yöntemi", selection: $details.deposit.paymentMethod) {
                        ForEach(paymentMethods, id: \.self) { m in Text(m).tag(m) }
                    }
                    TextField("İade / kesinti mutabakat notu", text: $details.deposit.refundNote, axis: .vertical)
                        .lineLimit(2...4)
                    Toggle("Geçmiş dönem aidat/fatura borcu yok", isOn: $details.duesCleared)
                    if !details.duesCleared {
                        TextField("Devredilen borç açıklaması", text: $details.duesNote)
                    }
                }
                .disabled(isLocked)

                Section("Kombi, Rutubet ve Tesisat Kontrolleri") {
                    Picker("Kombi & petekler", selection: $details.systems.combiStatus) {
                        ForEach(quickStatuses, id: \.self) { s in Text(s).tag(s) }
                    }
                    TextField("Nem / rutubet / küf", text: $details.systems.dampnessStatus)
                    TextField("Pimapen kol / fitil", text: $details.systems.windowsStatus)
                    TextField("Duşakabin / tesisat", text: $details.systems.plumbingStatus)
                }
                .disabled(isLocked)

                Section("Anahtar Teslim & TBK md. 335 Şerhi") {
                    TextField("Anahtar teslim tarih / saati", text: $details.handover.keysReturnedAt)
                    TextField("Teslim alan (Ev sahibi / yetkili)", text: $details.handover.receivedBy)
                    TextField("TBK md. 335 yazılı bildirim şerhi", text: $details.handover.tbk335Statement, axis: .vertical)
                        .lineLimit(2...4)
                }
                .disabled(isLocked)
            }
            .navigationTitle("Teslim & Depozito")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
                if !isLocked {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Kaydet") {
                            guard !didSave else { return }
                            didSave = true
                            store.updateTurkeyDetails(reportId: report.id, details: details)
                            dismiss()
                        }
                        .disabled(didSave)
                    }
                }
            }
        }
    }
}
