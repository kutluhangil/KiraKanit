import KiraKanitCore
import SwiftUI

public struct PropertyFormView: View {
    @Bindable var store: KiraKanitStore
    @Environment(\.dismiss) private var dismiss

    @State private var propertyLabel = ""
    @State private var addressText = ""
    @State private var city = "İstanbul"
    @State private var floorUnit = ""
    @State private var locationProvider = LocationDistrictProvider()

    // Turkey specifics
    @State private var apartmentType: ApartmentType = .twoPlusOne
    @State private var furnished = false
    @State private var paintCondition: PaintCondition = .cleanMinorWear
    @State private var paintNote = ""

    // Key & access inventory
    @State private var doorKeys = 2
    @State private var lockChanged = false
    @State private var buildingTags = 2
    @State private var garageRemotes = 0
    @State private var mailboxKeys = 1
    @State private var siteCards = 0

    // Deposit & dues
    @State private var depositAmount = ""
    @State private var depositCurrency = "TL"
    @State private var depositMethod = "IBAN / Havale"
    @State private var duesCleared = true
    @State private var duesNote = ""

    // System quick checks
    @State private var combiStatus = "Çalışıyor"
    @State private var dampnessStatus = "Rutubet / küf yok"
    @State private var windowsStatus = "Pimapen ve kilitler sağlam"
    @State private var plumbingStatus = "Musluk / sifon kaçağı yok"

    // Parties & fixtures
    @State private var tenantName = ""
    @State private var tenantContact = ""
    @State private var landlordName = ""
    @State private var landlordContact = ""
    @State private var agentName = ""
    @State private var fixtureInput = ""
    @State private var fixtures: [String] = InspectionReport.defaultFixtures(furnished: false)
    @State private var didCreate = false

    private let currencies = ["TL", "USD", "EUR", "Gram Altın"]
    private let paymentMethods = ["IBAN / Havale", "Vadeli Hesap (TBK 342)", "Elden"]
    private let quickStatuses = ["Çalışıyor", "Sorunlu / Bakım Gerekli", "Yok"]

    public init(store: KiraKanitStore) {
        self.store = store
    }

    private var canSave: Bool {
        !didCreate && !propertyLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section("Mülk ve Daire Tipi") {
                    TextField("Mülk adı (ör. Kadıköy daire)", text: $propertyLabel)
                    Picker("Daire tipi", selection: $apartmentType) {
                        ForEach(ApartmentType.allCases, id: \.self) { type in
                            Text(type.labelTR).tag(type)
                        }
                    }
                    Toggle("Eşyalı daire", isOn: $furnished)
                        .onChange(of: furnished) { _, isFurnished in
                            let oldDefaults = Set(InspectionReport.defaultFixtures(furnished: !isFurnished))
                            let customItems = fixtures.filter { !oldDefaults.contains($0) }
                            var merged = InspectionReport.defaultFixtures(furnished: isFurnished)
                            for custom in customItems where !merged.contains(custom) {
                                merged.append(custom)
                            }
                            fixtures = merged
                        }
                    HStack {
                        TextField("İl (ör. İstanbul)", text: $city)
                        Button {
                            locationProvider.requestDistrictExplicitly()
                        } label: {
                            if locationProvider.isLocating {
                                ProgressView()
                            } else {
                                Label("Konumdan doldur", systemImage: "location")
                                    .font(.caption.weight(.semibold))
                            }
                        }
                        .buttonStyle(.bordered)
                        .disabled(locationProvider.isLocating)
                    }
                    if let locMsg = locationProvider.statusMessage {
                        Text(locMsg)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    TextField("Açık adres", text: $addressText, axis: .vertical)
                        .lineLimit(2...4)
                    TextField("Kat / Daire (ör. Kat 3 · Daire 6)", text: $floorUnit)
                }

                Section("Boya ve Badana Durumu (TBK md. 334)") {
                    Picker("Boya durumu", selection: $paintCondition) {
                        ForEach(PaintCondition.allCases, id: \.self) { cond in
                            Text(cond.labelTR).tag(cond)
                        }
                    }
                    TextField("Boya rengi / not (isteğe bağlı)", text: $paintNote)
                }

                Section("Anahtar, Kart ve Kumanda Envanteri") {
                    Stepper("Çelik kapı anahtarı: \(doorKeys)", value: $doorKeys, in: 0...15)
                    Toggle("Girişte kilit/göbek değiştirildi", isOn: $lockChanged)
                    Stepper("Bina giriş tag / kart: \(buildingTags)", value: $buildingTags, in: 0...10)
                    Stepper("Otopark / garaj kumandası: \(garageRemotes)", value: $garageRemotes, in: 0...10)
                    Stepper("Posta kutusu / depo anahtarı: \(mailboxKeys)", value: $mailboxKeys, in: 0...10)
                    Stepper("Site giriş kartı: \(siteCards)", value: $siteCards, in: 0...10)
                }

                Section("Depozito (Güvence Bedeli) ve Aidat") {
                    HStack {
                        TextField("Tutar (ör. 40.000)", text: $depositAmount)
                            .keyboardType(.decimalPad)
                        Picker("", selection: $depositCurrency) {
                            ForEach(currencies, id: \.self) { cur in
                                Text(cur).tag(cur)
                            }
                        }
                        .labelsHidden()
                    }
                    Picker("Ödeme yöntemi", selection: $depositMethod) {
                        ForEach(paymentMethods, id: \.self) { m in
                            Text(m).tag(m)
                        }
                    }
                    Text("Not: TBK md. 342 uyarınca konut kiralarında güvence bedeli en fazla 3 aylık kira tutarı olabilir.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Toggle("Geçmiş dönem aidat/fatura borcu yok", isOn: $duesCleared)
                    if !duesCleared {
                        TextField("Devredilen borç / açıklama", text: $duesNote)
                    }
                }

                Section("Kombi, Rutubet ve Tesisat Hızlı Kontrol") {
                    Picker("Kombi & petekler", selection: $combiStatus) {
                        ForEach(quickStatuses, id: \.self) { s in Text(s).tag(s) }
                    }
                    TextField("Nem / rutubet / küf", text: $dampnessStatus)
                    TextField("Pimapen kol / fitil", text: $windowsStatus)
                    TextField("Duşakabin / tesisat", text: $plumbingStatus)
                }

                Section("Taraflar") {
                    TextField("Kiracı adı soyadı", text: $tenantName)
                    TextField("Kiracı e-posta (isteğe bağlı, davet için)", text: $tenantContact)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                    TextField("Ev sahibi adı soyadı", text: $landlordName)
                    TextField("Ev sahibi e-posta (isteğe bağlı, davet için)", text: $landlordContact)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                    TextField("Emlakçı adı (isteğe bağlı)", text: $agentName)
                }

                Section("Demirbaşlar") {
                    HStack {
                        TextField("Demirbaş ekle (ör. Klima)", text: $fixtureInput)
                        Button("Ekle") {
                            let trimmed = fixtureInput.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !trimmed.isEmpty && !fixtures.contains(trimmed) {
                                fixtures.append(trimmed)
                                fixtureInput = ""
                            }
                        }
                        .disabled(fixtureInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    ForEach(Array(fixtures.enumerated()), id: \.offset) { _, item in
                        Text(item)
                    }
                    .onDelete { offsets in
                        fixtures.remove(atOffsets: offsets)
                    }
                }
            }
            .navigationTitle("Yeni Giriş Tutanağı")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: locationProvider.cityDistrictSummary) { _, summary in
                if let summary, !summary.isEmpty {
                    city = summary
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Oluştur") {
                        guard !didCreate else { return }
                        didCreate = true
                        var parties: [PartyMember] = []
                        if !tenantName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            parties.append(PartyMember(name: tenantName, role: .tenant, contactHint: tenantContact))
                        }
                        if !landlordName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            parties.append(PartyMember(name: landlordName, role: .landlord, contactHint: landlordContact))
                        }
                        if !agentName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            parties.append(PartyMember(name: agentName, role: .agent))
                        }
                        let keys = KeyInventory(
                            doorKeys: doorKeys,
                            lockChanged: lockChanged,
                            buildingTags: buildingTags,
                            garageRemotes: garageRemotes,
                            mailboxKeys: mailboxKeys,
                            siteCards: siteCards
                        )
                        let trDetails = TurkeyHandoverDetails(
                            apartmentType: apartmentType,
                            furnished: furnished,
                            paintCondition: paintCondition,
                            paintNote: paintNote,
                            keys: keys,
                            deposit: DepositInfo(
                                amount: depositAmount,
                                currency: depositCurrency,
                                paymentMethod: depositMethod
                            ),
                            duesCleared: duesCleared,
                            duesNote: duesNote,
                            systems: SystemChecklist(
                                combiStatus: combiStatus,
                                dampnessStatus: dampnessStatus,
                                windowsStatus: windowsStatus,
                                plumbingStatus: plumbingStatus
                            )
                        )
                        store.createPropertyReport(
                            label: propertyLabel,
                            addressText: addressText,
                            city: city,
                            floorUnit: floorUnit,
                            keyCount: keys.totalCount,
                            parties: parties,
                            fixtures: fixtures,
                            turkeyDetails: trDetails
                        )
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}
