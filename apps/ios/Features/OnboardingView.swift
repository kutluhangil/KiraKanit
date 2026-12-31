import SwiftUI

struct OnboardingView: View {
    let store: KiraKanitStore
    let flow: RoomFlow

    @State private var turn = HomeModelView.defaultTurn
    private let rooms = InspectionReport.sampleRooms()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.md) {
                Text(L.appName).font(KiraFont.headline).foregroundStyle(KK.onBgMuted)
                Text(L.onboardingHeadline)
                    .font(KiraFont.text(34, .heavy, relativeTo: .largeTitle))
                    .tracking(-1)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                HomeModelView(rooms: rooms, turn: $turn).frame(height: 264)
                Text(L.onboardingBody).font(KiraFont.body)
                Text(L.legalBoundary).font(KiraFont.caption).foregroundStyle(KK.onBgMuted)
            }
            .padding(KiraKanitTokens.Spacing.xl)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                Button(L.onboardingStart) { flow.sheet = .newReport }.buttonStyle(.maket())
                Button(L.onboardingDemo) { store.loadDemoReport() }.buttonStyle(.maket(.quiet))
            }
            .padding(KiraKanitTokens.Spacing.lg)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .background(KK.bg)
        }
        .maketScreen()
    }
}
