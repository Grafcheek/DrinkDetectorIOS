import SwiftUI

struct EventLogView: View {
    @EnvironmentObject private var model: DrinkDetectorModel

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                AppHeaderView()

                Text("Журнал событий")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundColor(.appText)
                    .padding(.top, 12)

                VStack(spacing: 16) {
                    ForEach(model.events.prefix(5)) { event in
                        EventRow(event: event)
                    }
                }

                Text("Сводка эксперимента")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundColor(.appText)
                    .padding(.top, 20)

                SummaryCard()
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 32)
        }
        .background(Color.appBackground.ignoresSafeArea())
    }
}

struct EventRow: View {
    let event: DrinkEvent

    var body: some View {
        RoundedCard {
            HStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(Color.appGreenLight)
                        .frame(width: 62, height: 62)
                    Image(systemName: "takeoutbag.and.cup.and.straw")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundColor(.appGreen)
                }

                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 20) {
                        Text(event.time)
                            .font(.system(size: 25, weight: .bold, design: .rounded))
                        Text(event.objectLabel)
                            .font(.system(size: 25, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(.appText)

                    Text("confidence \(event.confidence, specifier: "%.2f"), duration \(event.duration, specifier: "%.1f") c")
                        .font(.callout)
                        .foregroundColor(.appSecondary)
                }
                Spacer(minLength: 0)
            }
        }
    }
}

struct SummaryCard: View {
    var body: some View {
        RoundedCard {
            VStack(spacing: 16) {
                HStack {
                    MetricColumn(title: "TP", value: "44")
                    Divider().frame(height: 42)
                    MetricColumn(title: "FP", value: "3")
                    Divider().frame(height: 42)
                    MetricColumn(title: "FN", value: "3")
                }

                Divider()

                Text("Precision = 93.6%, Recall = 93.6%")
                    .font(.headline)
                    .foregroundColor(.appSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
    }
}

struct MetricColumn: View {
    let title: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            Text("\(title):")
                .font(.title3.weight(.semibold))
            Text(value)
                .font(.system(size: 44, weight: .bold, design: .rounded))
        }
        .foregroundColor(.appGreen)
        .frame(maxWidth: .infinity)
    }
}
