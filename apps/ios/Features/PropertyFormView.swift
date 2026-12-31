import KiraKanitCore
import SwiftUI

struct PropertyFormView: View {
    let store: KiraKanitStore

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var address = ""
    @State private var city = "İstanbul"
    @State private var unit = ""
    @State private var details = TurkeyHandoverDetails()
    @State private var parties = [
        PartyMember(name: "", role: .tenant),
        PartyMember(name: "", role: .landlord),
        PartyMember(name: "", role: .agent)
    ]
    @State private var newFixture = ""
    @State private var fixtures = InspectionReport.defaultFixtures(furnished: false)
    @State private var location = LocationDistrictProvider()

    private var trimmedFixture: String { newFixture.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                home
                people
                HandoverFields(details: $details)
                fixtureList
            }
            .maketForm()
            .navigationTitle(L.newReportTitle)
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: location.cityDistrictSummary) { _, summary in
                if let summary, !summary.isEmpty { city = summary }
            }
            .onChange(of: details.furnished) { _, furnished in
                let old = InspectionReport.defaultFixtures(furnished: !furnished)
                let own = fixtures.filter { !old.contains($0) }
                let defaults = InspectionReport.defaultFixtures(furnished: furnished)
                fixtures = defaults + own.filter { !defaults.contains($0) }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.actionCancel) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L.actionCreate, action: create)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private var home: some View {
        MaketSection(title: L.sectionHome) {
            TextField(L.fieldHomeName, text: $name)
            Picker(L.fieldHomeType, selection: $details.apartmentType) {
                ForEach(ApartmentType.allCases, id: \.self) { Text(ChoiceLabel.text($0.rawValue)).tag($0) }
            }
            Toggle(L.fieldFurnished, isOn: $details.furnished)
            HStack {
                TextField(L.fieldCity, text: $city)
                Button { location.requestDistrictExplicitly() } label: {
                    if location.isLocating {
                        ProgressView()
                    } else {
                        Label(L.actionUseLocation, systemImage: "location.fill").labelStyle(.iconOnly)
                    }
                }
                .buttonStyle(.borderless)
                .frame(minWidth: 44, minHeight: 44)
                .disabled(location.isLocating)
            }
            if let message = location.statusMessage {
                Text(message).font(KiraFont.caption).foregroundStyle(KK.muted)
            }
            TextField(L.fieldAddress, text: $address, axis: .vertical).lineLimit(2...4)
            TextField(L.fieldUnit, text: $unit)
        }
    }

    private var people: some View {
        MaketSection(title: L.sectionParties, footer: L.sectionPartiesFooter) {
            ForEach($parties) { $party in
                TextField(L.fieldRoleName(party.role.label), text: $party.name).textContentType(.name)
                if party.role != .agent {
                    TextField(L.fieldRoleEmail(party.role.label), text: $party.contactHint)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
        }
    }

    private var fixtureList: some View {
        MaketSection(title: L.fixturesTitle) {
            HStack {
                TextField(L.fieldFixture, text: $newFixture).onSubmit(addFixture)
                Button(L.actionAdd, action: addFixture)
                    .buttonStyle(.borderless)
                    .disabled(trimmedFixture.isEmpty)
            }
            ForEach(fixtures, id: \.self) { Text($0) }
                .onDelete { fixtures.remove(atOffsets: $0) }
        }
    }

    private func addFixture() {
        guard !trimmedFixture.isEmpty else { return }
        if !fixtures.contains(trimmedFixture) { fixtures.append(trimmedFixture) }
        newFixture = ""
    }

    private func create() {
        store.createPropertyReport(
            label: name,
            addressText: address,
            city: city,
            floorUnit: unit,
            keyCount: details.keys.totalCount,
            parties: parties.compactMap { party in
                var named = party
                named.name = party.name.trimmingCharacters(in: .whitespacesAndNewlines)
                named.contactHint = party.contactHint.trimmingCharacters(in: .whitespacesAndNewlines)
                return named.name.isEmpty ? nil : named
            },
            fixtures: fixtures,
            turkeyDetails: details
        )
        dismiss()
    }
}
