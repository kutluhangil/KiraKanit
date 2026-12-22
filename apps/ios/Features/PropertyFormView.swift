import KiraKanitCore
import SwiftUI

public struct PropertyFormView: View {
    @Bindable var store: KiraKanitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var propertyLabel = ""
    @State private var addressText = ""
    @State private var city = "İstanbul"
    @State private var floorUnit = ""
    @State private var keyCount = 2
    @State private var tenantName = ""
    @State private var tenantContact = ""
    @State private var landlordName = ""
    @State private var landlordContact = ""
    @State private var agentName = ""
    @State private var fixtureInput = ""
    @State private var fixtures: [String] = ["Kombi", "Ankastre set", "Perdeler"]

    public init(store: KiraKanitStore) {
        self.store = store
    }

    private var canSave: Bool {
        !propertyLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section("Mülk Bilgileri") {
                    TextField("Mülk adı (ör. Kadıköy daire)", text: $propertyLabel)
                    TextField("İl (ör. İstanbul)", text: $city)
                    TextField("Açık adres", text: $addressText, axis: .vertical)
                        .lineLimit(2...4)
                    TextField("Kat / Daire (ör. Kat 3 · Daire 6)", text: $floorUnit)
                    Stepper("Anahtar adedi: \(keyCount)", value: $keyCount, in: 0...20)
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
                            if !trimmed.isEmpty {
                                fixtures.append(trimmed)
                                fixtureInput = ""
                            }
                        }
                        .disabled(fixtureInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    ForEach(fixtures, id: \.self) { item in
                        Text(item)
                    }
                    .onDelete { offsets in
                        fixtures.remove(atOffsets: offsets)
                    }
                }
            }
            .navigationTitle("Yeni Giriş Tutanağı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Oluştur") {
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
                        store.createPropertyReport(
                            label: propertyLabel,
                            addressText: addressText,
                            city: city,
                            floorUnit: floorUnit,
                            keyCount: keyCount,
                            parties: parties,
                            fixtures: fixtures
                        )
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}
