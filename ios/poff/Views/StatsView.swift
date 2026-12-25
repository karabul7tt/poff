import SwiftUI
import Charts

struct StatsView: View {
    @EnvironmentObject private var store: PoffStore
    private var theme: PoffColorway { store.selectedColorway }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    summaryGrid
                    weeklyChartCard
                    recentSessionsCard
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .background(theme.canvasBackground.ignoresSafeArea())
            .navigationTitle("İstatistik")
        }
    }

    private var summaryGrid: some View {
        HStack(spacing: 12) {
            metricCard(title: "BUGÜN", value: formatDuration(store.todayFocusMinutes))
            metricCard(title: "7 GÜN", value: formatDuration(store.weeklyFocusMinutes))
            metricCard(title: "SERİ", value: "\(store.currentStreakDays) gün")
        }
    }

    private func metricCard(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption2.weight(.bold))
                .tracking(1.0)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.bold))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.cardBorder, lineWidth: 1))
    }

    private var weeklyChartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Son 7 Gün (Dakika)")
                .font(.subheadline.weight(.semibold))

            Chart(store.lastSevenDaysChart) { point in
                BarMark(
                    x: .value("Gün", point.dayLabel),
                    y: .value("Dakika", point.minutes)
                )
                .foregroundStyle(theme.accentColor.gradient)
                .cornerRadius(6)
            }
            .frame(height: 170)
            .chartYAxis {
                AxisMarks(position: .leading)
            }
        }
        .padding(18)
        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(theme.cardBorder, lineWidth: 1))
    }

    private var recentSessionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Son Oturumlar")
                .font(.subheadline.weight(.semibold))

            if store.sessions.isEmpty {
                Text("Henüz tamamlanmış odak oturumu yok.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 10)
            } else {
                ForEach(store.sessions.prefix(12)) { session in
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(session.modeName)
                                .font(.subheadline.weight(.medium))
                            Text("\(session.startedAt.formatted(date: .abbreviated, time: .shortened)) • \(session.unlockedVia.label)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(formatSessionDuration(session.durationSeconds))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                    }
                    .padding(.vertical, 4)
                    Divider()
                }
            }
        }
        .padding(18)
        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(theme.cardBorder, lineWidth: 1))
    }

    private func formatDuration(_ minutes: Int) -> String {
        let h = minutes / 60
        let m = minutes % 60
        return h > 0 ? "\(h)s \(m)dk" : "\(m) dk"
    }

    private func formatSessionDuration(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        if total < 60 { return "\(total) sn" }
        return formatDuration(total / 60)
    }
}
