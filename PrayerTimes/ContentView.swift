import SwiftUI
import CoreLocation

struct ContentView: View {
    @StateObject private var location = LocationService()
    @StateObject private var liveActivity = LiveActivityManager()

    @AppStorage("calculationMethod") private var storedMethod = CalculationMethod.ISNA.rawValue
    @AppStorage("useManualLocation") private var useManualLocation = false
    @AppStorage("manualLatitude")    private var manualLatitude    = 0.0
    @AppStorage("manualLongitude")   private var manualLongitude   = 0.0
    @AppStorage("showHanafiAsr")     private var showHanafiAsr     = true

    @State private var prayers: DailyPrayers?
    @State private var showSettings = false
    @State private var now = Date()

    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    private var method: CalculationMethod {
        CalculationMethod.allCases.first { $0.rawValue == storedMethod } ?? .ISNA
    }

    private var coordinate: CLLocationCoordinate2D? {
        if useManualLocation && (manualLatitude != 0 || manualLongitude != 0) {
            return CLLocationCoordinate2D(latitude: manualLatitude, longitude: manualLongitude)
        }
        return location.coordinate
    }

    var body: some View {
        NavigationStack {
            Group {
                if let prayers {
                    prayerList(prayers: prayers)
                } else {
                    loadingView
                }
            }
            .navigationTitle("Prayer Times")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItem(placement: .bottomBar) {
                    liveActivityButton
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .onDisappear { recalculate() }
            }
            .onReceive(timer) { date in
                now = date
                recalculate()
            }
            .onAppear {
                location.requestLocation()
                recalculate()
            }
            .onReceive(location.$coordinate) { _ in
                recalculate()
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Prayer List

    /// Builds the display list, inserting Hanafi Asr after Asr when enabled.
    private func displayPrayers(from prayers: DailyPrayers) -> [Prayer] {
        var list = prayers.all
        if showHanafiAsr, let asrIndex = list.firstIndex(where: { $0.name == "Asr" }) {
            list.insert(prayers.hanafiAsr, at: asrIndex + 1)
        }
        return list
    }

    @ViewBuilder
    private func prayerList(prayers: DailyPrayers) -> some View {
        let marked = prayers.withCurrentMarked(at: now)
        List {
            Section {
                islamicDateHeader
                currentPrayerStatus(prayers: marked)
            }
            .listRowBackground(Color.clear)

            Section("Today's Prayers") {
                ForEach(displayPrayers(from: marked)) { prayer in
                    PrayerRow(prayer: prayer)
                }
            }

            Section {
                locationInfoRow
                methodInfoRow
            }
        }
        .listStyle(.insetGrouped)
    }

    @ViewBuilder
    private var islamicDateHeader: some View {
        let islamicDate = formatIslamicDate(now)
        VStack(spacing: 4) {
            Text(islamicDate)
                .font(.headline)
                .foregroundStyle(.primary)
            Text(now, style: .date)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private func formatIslamicDate(_ date: Date) -> String {
        let islamic = Calendar(identifier: .islamicUmmAlQura)
        let formatter = DateFormatter()
        formatter.calendar = islamic
        formatter.dateFormat = "d MMMM yyyy"
        return formatter.string(from: date) + " AH"
    }

    @ViewBuilder
    private func currentPrayerStatus(prayers: DailyPrayers) -> some View {
        let current = prayers.currentPrayer(at: now, showHanafiAsr: showHanafiAsr)
        let next = prayers.nextPrayer(after: now, showHanafiAsr: showHanafiAsr)

        VStack(spacing: 8) {
            // Current prayer status
            HStack(spacing: 4) {
                Text("It is currently")
                    .foregroundStyle(.secondary)
                Text("\(current.name) time")
                    .fontWeight(.semibold)
                    .foregroundStyle(.orange)
            }
            .font(.subheadline)

            // When current prayer ends (next prayer begins)
            if let next = next {
                HStack(spacing: 4) {
                    Text(current.name)
                        .foregroundStyle(.secondary)
                    Text("ends in")
                        .foregroundStyle(.secondary)
                    Text(next.time, style: .timer)
                        .fontWeight(.medium)
                        .foregroundStyle(.primary)
                }
                .font(.caption)

                // Next prayer info
                VStack(spacing: 4) {
                    Text("Next Prayer")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    Text(next.name)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.orange)
                    Text("at \(next.formattedTime)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 8)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "moon.stars.fill")
                        .font(.title)
                        .foregroundStyle(.orange)
                    Text("All prayers complete for today")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private var locationInfoRow: some View {
        HStack {
            Image(systemName: "location.fill")
                .foregroundStyle(.secondary)
                .frame(width: 28)
            if useManualLocation {
                Text("Manual: \(manualLatitude, specifier: "%.4f"), \(manualLongitude, specifier: "%.4f")")
                    .foregroundStyle(.secondary)
            } else if let placeName = location.placeName {
                Text(placeName)
                    .foregroundStyle(.secondary)
            } else if let coord = location.coordinate {
                Text("\(coord.latitude, specifier: "%.4f"), \(coord.longitude, specifier: "%.4f")")
                    .foregroundStyle(.secondary)
            } else {
                Text("Locating...")
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var methodInfoRow: some View {
        HStack {
            Image(systemName: "function")
                .foregroundStyle(.secondary)
                .frame(width: 28)
            Text(method.rawValue)
                .foregroundStyle(.secondary)
        }
    }


    // MARK: - Loading

    @ViewBuilder
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text(coordinate == nil ? "Getting location…" : "Calculating prayer times…")
                .foregroundStyle(.secondary)
            if let err = location.error {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
    }

    // MARK: - Live Activity Button

    @ViewBuilder
    private var liveActivityButton: some View {
        if liveActivity.isLiveActivityRunning {
            Button(role: .destructive) {
                liveActivity.stopActivity()
            } label: {
                Label("Stop Live Activity", systemImage: "xmark.circle")
            }
        } else {
            Button {
                if let p = prayers {
                    liveActivity.startActivity(prayers: p)
                }
            } label: {
                Label("Show in Dynamic Island", systemImage: "moon.stars.fill")
            }
            .disabled(prayers == nil)
        }
    }

    // MARK: - Calculate

    private func recalculate() {
        guard let coord = coordinate else { return }
        let result = PrayerCalculator.calculate(
            for: Date(),
            coordinate: coord,
            method: method
        )
        prayers = result
        if liveActivity.isLiveActivityRunning {
            liveActivity.updateActivity(prayers: result)
        }
    }
}

// MARK: - Prayer Row

struct PrayerRow: View {
    let prayer: Prayer

    var body: some View {
        HStack {
            Image(systemName: iconName)
                .foregroundStyle(prayer.isCurrent ? .orange : .secondary)
                .frame(width: 28)

            Text(prayer.name)
                .fontWeight(prayer.isCurrent ? .semibold : .regular)
                .foregroundStyle(prayer.isCurrent ? .primary : .secondary)

            Spacer()

            Text(prayer.formattedTime)
                .foregroundStyle(prayer.isCurrent ? .orange : .secondary)
                .monospacedDigit()
        }
        .listRowBackground(prayer.isCurrent ? Color.orange.opacity(0.12) : Color.clear)
    }

    private var iconName: String {
        switch prayer.name {
        case "Fajr":         return "moon.haze.fill"
        case "Sunrise":      return "sunrise.fill"
        case "Dhuhr":        return "sun.max.fill"
        case "Asr":          return "sun.min.fill"
        case "Asr (Hanafi)": return "sun.min"
        case "Maghrib":      return "sunset.fill"
        case "Isha":         return "moon.stars.fill"
        default:             return "clock"
        }
    }
}

#Preview {
    ContentView()
}
