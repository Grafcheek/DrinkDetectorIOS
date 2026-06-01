import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            DetectionView()
                .tabItem { Label("Детектор", systemImage: "viewfinder") }

            EventLogView()
                .tabItem { Label("Журнал", systemImage: "list.bullet.rectangle") }

            SettingsView()
                .tabItem { Label("Настройки", systemImage: "slider.horizontal.3") }
        }
        .tint(.appGreen)
    }
}

struct AppHeaderView: View {
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.appGreen)
                    .frame(width: 44, height: 44)
                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
            }

            Text("DrinkDetector")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundColor(.appText)

            Spacer()

            Image(systemName: "ellipsis")
                .font(.system(size: 26, weight: .semibold))
                .foregroundColor(.appSecondary)
                .rotationEffect(.degrees(90))
        }
        .padding(.top, 8)
    }
}

struct RoundedCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.08), radius: 14, x: 0, y: 6)
            )
    }
}
