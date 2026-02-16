import ActivityKit
import WidgetKit
import SwiftUI

struct PrayerTimesWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrayerTimesAttributes.self) { context in
            // Lock Screen / Notification Banner
            LockScreenLiveActivityView(state: context.state)
                .activityBackgroundTint(Color.black.opacity(0.8))
                .activitySystemActionForegroundColor(.orange)

        } dynamicIsland: { context in
            DynamicIsland {
                // ── Expanded (long-press) ─────────────────────────────────
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Label("Now", systemImage: "clock.fill")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(context.state.currentPrayerName)
                            .font(.headline)
                            .foregroundStyle(.white)
                    }
                    .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(context.state.nextPrayerName)
                            .font(.headline)
                            .foregroundStyle(.orange)
                        Text(context.state.nextPrayerTime, style: .timer)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    .padding(.trailing, 4)
                }

                DynamicIslandExpandedRegion(.center) {
                    Image(systemName: "moon.stars.fill")
                        .foregroundStyle(.orange)
                        .font(.title3)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 0) {
                        ForEach(context.state.allPrayers, id: \.name) { entry in
                            PrayerPillView(entry: entry)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.bottom, 6)
                }

            } compactLeading: {
                // ── Compact (both sides of pill) ─────────────────────────
                Image(systemName: "moon.stars.fill")
                    .foregroundStyle(.orange)
                    .font(.caption)

            } compactTrailing: {
                Text(context.state.nextPrayerTime, style: .timer)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(.orange)
                    .frame(maxWidth: 56)
                    .minimumScaleFactor(0.6)

            } minimal: {
                // ── Minimal (tiny dot when multiple activities) ───────────
                Image(systemName: "moon.stars.fill")
                    .foregroundStyle(.orange)
                    .font(.caption2)
            }
            .keylineTint(.orange)
        }
    }
}

// MARK: - Lock Screen Banner View

struct LockScreenLiveActivityView: View {
    let state: PrayerTimesAttributes.ContentState

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Label("Prayer Times", systemImage: "moon.stars.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(.orange)
                Spacer()
                Text(state.nextPrayerTime, style: .timer)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            HStack(spacing: 0) {
                ForEach(state.allPrayers, id: \.name) { entry in
                    PrayerPillView(entry: entry)
                }
            }
        }
        .padding(12)
    }
}

// MARK: - Reusable Prayer Pill

struct PrayerPillView: View {
    let entry: PrayerEntry

    var body: some View {
        VStack(spacing: 3) {
            Text(shortName)
                .font(.system(size: 9, weight: entry.isCurrent ? .bold : .regular))
                .foregroundStyle(entry.isCurrent ? .orange : .secondary)

            Text(entry.time, style: .time)
                .font(.system(size: 9, weight: .regular, design: .monospaced))
                .foregroundStyle(entry.isCurrent ? Color.white : Color.gray.opacity(0.45))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(entry.isCurrent ? Color.orange.opacity(0.2) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private var shortName: String {
        switch entry.name {
        case "Fajr":    return "FAJ"
        case "Sunrise": return "SUN"
        case "Dhuhr":   return "DHU"
        case "Asr":     return "ASR"
        case "Maghrib": return "MAG"
        case "Isha":    return "ISH"
        default:        return String(entry.name.prefix(3)).uppercased()
        }
    }
}
