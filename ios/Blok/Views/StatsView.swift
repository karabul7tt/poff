import SwiftUI
import Charts

struct StatsView: View {
    @EnvironmentObject private var store: BlokStore

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.05, green: 0.055, blue: 0.065)
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        summaryGrid
                        weeklyChartCard
                        recentSessionsCard
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
            }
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
                .font(.caption2.weight(.semibold))
                .tracking(1.1)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var weeklyChartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Son 7 Gün (Dakika)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)

            Chart(store.lastSevenDaysChart) { point in
                BarMark(
                    x: .value("Gün", point.dayLabel),
                    y: .value("Dakika", point.minutes)
                )
                .foregroundStyle(Color.white.gradient)
                .cornerRadius(6)
            }
            .frame(height: 170)
            .chartYAxis {
                AxisMarks(position: .leading) {
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(Color.white.opacity(0.1))
                    AxisValueLabel()
                        .foregroundStyle(.secondary)
                }
            }
            .chartXAxis {
                AxisMarks {
                    AxisValueLabel()
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(18)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var recentSessionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Son Oturumlar")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)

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
                                .foregroundStyle(.white)
                            Text("\(session.startedAt.formatted(date: .abbreviated, time: .shortened)) • \(session.unlockedVia.label)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(formatDuration(session.durationMinutes))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                    .padding(.vertical, 6)
                    Divider().overlay(Color.white.opacity(0.08))
                }
            }
        }
        .padding(18)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func formatDuration(_ minutes: Int) -> String {
        let h = minutes / 60
        let m = minutes % 60
        if h > 0 { return "\(h)s \(m)dk" }
        return "\(m) dk"
    }
}
