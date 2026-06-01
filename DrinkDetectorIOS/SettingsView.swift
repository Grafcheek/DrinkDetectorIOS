import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: DrinkDetectorModel

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                AppHeaderView()

                Text("Настройки распознавания")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundColor(.appText)
                    .padding(.top, 12)

                SettingsSlider(
                    icon: "scope",
                    title: "Порог события",
                    value: $model.startThreshold,
                    valueFormat: "%.2f"
                )

                SettingsSlider(
                    icon: "cube.fill",
                    title: "Порог объекта",
                    value: $model.objectThreshold,
                    valueFormat: "%.2f"
                )

                SettingsSlider(
                    icon: "clock",
                    title: "Длина окна",
                    value: $model.windowLength,
                    valueFormat: "%.1f"
                )

                SettingsSlider(
                    icon: "waveform.path.ecg",
                    title: "Гистерезис",
                    value: $model.hysteresis,
                    valueFormat: "%.2f"
                )

                ModelInfoCard()
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 32)
        }
        .background(Color.appBackground.ignoresSafeArea())
    }
}

struct SettingsSlider: View {
    let icon: String
    let title: String
    @Binding var value: Double
    let valueFormat: String

    var body: some View {
        RoundedCard {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(Color.appGreenLight)
                            .frame(width: 48, height: 48)
                        Image(systemName: icon)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundColor(.appGreen)
                    }
                    HStack(spacing: 0) {
                        Text(title + ": ")
                            .font(.headline)
                            .foregroundColor(.appText)
                        Text(String(format: valueFormat, value))
                            .font(.headline)
                            .foregroundColor(.appGreen)
                    }
                    Spacer()
                }

                Slider(value: $value, in: 0...1)
                    .tint(.appGreen)

                HStack {
                    Text("0.00")
                    Spacer()
                    Text("1.00")
                }
                .font(.caption)
                .foregroundColor(.appSecondary)
            }
        }
    }
}

struct ModelInfoCard: View {
    var body: some View {
        RoundedCard {
            VStack(spacing: 0) {
                InfoRow(icon: "memorychip.fill", title: "Модель:", value: "Vision + Heuristic")
                Divider().padding(.leading, 64)
                InfoRow(icon: "display", title: "Режим:", value: "CPU / Neural Engine")
            }
        }
    }
}

struct InfoRow: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.appGreenLight)
                    .frame(width: 48, height: 48)
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.appGreen)
            }
            Text(title)
                .font(.headline)
                .foregroundColor(.appText)
            Spacer()
            Text(value)
                .font(.headline)
                .foregroundColor(.appGreen)
            Image(systemName: "chevron.right")
                .font(.headline)
                .foregroundColor(.appSecondary.opacity(0.6))
        }
        .padding(.vertical, 12)
    }
}
