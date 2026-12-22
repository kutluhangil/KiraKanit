import SwiftUI

public struct OnboardingView: View {
    @Bindable var store: KiraKanitStore
    @Environment(\.colorScheme) private var scheme

    public init(store: KiraKanitStore) {
        self.store = store
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.xl) {
            Spacer()
            Text("KiraKanıt")
                .font(KiraKanitFont.serif(40, bold: true, relativeTo: .largeTitle))
                .foregroundStyle(KiraKanitTokens.Colors.primary(for: scheme))

            Text("Eve girerken evin halini kaydet, çıkarken kanıtın hazır olsun.")
                .font(KiraKanitFont.serif(26, bold: false, relativeTo: .title2))
                .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))

            Text("KiraKanıt bir hukuki belge üretmez; tarihli ve değiştirilemez kayıt tutar.")
                .font(KiraKanitFont.body(14, weight: .regular, relativeTo: .body))
                .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))

            Spacer()

            Button {
                store.hasCompletedOnboarding = true
                store.save()
            } label: {
                Text("Giriş tutanağı başlat")
                    .font(KiraKanitFont.body(16, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(KiraKanitTokens.Colors.primary(for: scheme), in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
        .padding(KiraKanitTokens.Spacing.xl)
        .background(KiraKanitTokens.Colors.bg(for: scheme).ignoresSafeArea())
    }
}

public struct RoomsDirectoryView: View {
    @Bindable var store: KiraKanitStore
    @Environment(\.colorScheme) private var scheme

    public init(store: KiraKanitStore) {
        self.store = store
    }

    public var body: some View {
        List {
            if let report = store.activeReport {
                ForEach(report.rooms) { room in
                    Button {
                        store.selectedRoomId = room.id
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(room.name)
                                    .font(KiraKanitFont.body(15, weight: .semibold))
                                    .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))
                                Text(room.isCompleted ? "\(room.photoCount) fotoğraf · \(room.noteCount) not" : "Henüz çekilmedi")
                                    .font(KiraKanitFont.body(12.5))
                                    .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                            }
                            Spacer()
                            Text(room.isCompleted ? (room.noteCount > 0 ? "\(room.noteCount) not" : "Tamam") : "Eksik")
                                .font(KiraKanitFont.body(14, weight: .semibold))
                                .foregroundStyle(
                                    room.isCompleted && room.noteCount == 0
                                        ? KiraKanitTokens.Colors.ink(for: scheme)
                                        : KiraKanitTokens.Colors.pendingText(for: scheme)
                                )
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .navigationTitle("Odalar")
    }
}

public struct ComparisonPaneView: View {
    @Bindable var store: KiraKanitStore
    @Environment(\.colorScheme) private var scheme

    public init(store: KiraKanitStore) {
        self.store = store
    }

    private var selectedRoom: RoomRecord? {
        guard let report = store.activeReport else { return nil }
        if let id = store.selectedRoomId, let found = report.rooms.first(where: { $0.id == id }) {
            return found
        }
        return report.rooms.first(where: { $0.name == "Mutfak" }) ?? report.rooms.first
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.md) {
                let roomName = selectedRoom?.name ?? "Mutfak"
                Text("KARŞILAŞTIR · \(roomName.uppercased(with: Locale(identifier: "tr_TR")))")
                    .font(KiraKanitFont.body(13, weight: .semibold, relativeTo: .caption))
                    .tracking(0.4)
                    .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))

                Text(selectedRoom?.damages.first?.note ?? "Tezgâh, sol köşe")
                    .font(KiraKanitFont.serif(28, bold: false, relativeTo: .title2))
                    .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))

                HStack(spacing: KiraKanitTokens.Spacing.sm) {
                    photoSlot(title: "Giriş fotoğrafı", caption: "Giriş · 3 Mar 2026 10:42")
                    photoSlot(title: "Çıkış fotoğrafı", caption: "Çıkış · Henüz çekilmedi")
                }

                Text("Her fotoğrafın parmak izi (SHA-256) ve sunucu saati tutanağa yazılır. İki tarafın onayı PDF'in son sayfasında.")
                    .font(KiraKanitFont.body(13, relativeTo: .footnote))
                    .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                    .padding(KiraKanitTokens.Spacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(KiraKanitTokens.Colors.bg(for: scheme), in: RoundedRectangle(cornerRadius: 16))
            }
            .padding(KiraKanitTokens.Spacing.xl)
            .background(KiraKanitTokens.Colors.surface(for: scheme), in: RoundedRectangle(cornerRadius: KiraKanitTokens.Radius.heroAndroid))
            .padding(KiraKanitTokens.Spacing.md)
        }
        .background(KiraKanitTokens.Colors.bg(for: scheme).ignoresSafeArea())
        .navigationTitle("Karşılaştır")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func photoSlot(title: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            RoundedRectangle(cornerRadius: 18)
                .fill(KiraKanitTokens.Colors.surfaceSubtle(for: scheme))
                .aspectRatio(3.0 / 4.0, contentMode: .fit)
                .overlay(
                    Text(title)
                        .font(KiraKanitFont.body(13, weight: .medium))
                        .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                )
            Text(caption)
                .font(KiraKanitFont.body(12))
                .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
        }
        .frame(maxWidth: .infinity)
    }
}

public struct SettingsView: View {
    @Bindable var store: KiraKanitStore

    public init(store: KiraKanitStore) {
        self.store = store
    }

    public var body: some View {
        Form {
            Section("Hesap ve Yedekleme") {
                LabeledContent("Depolama", value: "Önce cihaz (Yerel)")
                LabeledContent("Bulut bölgesi", value: "AB (Frankfurt)")
                LabeledContent("Veri saklama", value: "Çıkıştan 3 yıl sonra sor")
            }
            Section("Gizlilik ve Hukuki Sınır") {
                Text("KiraKanıt bir hukuki belge veya e-imza üretmez; delil olarak sunulabilecek tarihli ve SHA-256 parmak izli kayıt tutar.")
                    .font(KiraKanitFont.body(13))
            }
        }
        .navigationTitle("Ayarlar")
    }
}

public struct PrivacyLegalSummaryPane: View {
    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("KVKK ve Bütünlük")
                .font(KiraKanitFont.serif(24, bold: true))
            Text("Verileriniz siz paylaşmadıkça yalnızca cihazınızda saklanır. Web onay görünümü yalnız davet ettiğiniz karşı taraf için imzalı geçici bağlantıyla açılır.")
                .font(KiraKanitFont.body(14))
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
