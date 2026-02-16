import ActivityKit
import Foundation

@MainActor
final class LiveActivityManager: ObservableObject {
    @Published var isLiveActivityRunning = false

    private var currentActivity: Activity<PrayerTimesAttributes>?

    // MARK: - Start

    func startActivity(prayers: DailyPrayers) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            print("Live Activities not enabled on this device/iOS version.")
            return
        }

        let state = makeContentState(from: prayers)
        let attrs  = PrayerTimesAttributes(startDate: Date())
        let content = ActivityContent(state: state, staleDate: nil)

        do {
            let activity = try Activity<PrayerTimesAttributes>.request(
                attributes: attrs,
                content: content,
                pushType: nil
            )
            currentActivity = activity
            isLiveActivityRunning = true
            scheduleUpdates(prayers: prayers)
        } catch {
            print("Failed to start Live Activity: \(error)")
        }
    }

    // MARK: - Update

    func updateActivity(prayers: DailyPrayers) {
        guard let activity = currentActivity else { return }
        let state = makeContentState(from: prayers)
        let content = ActivityContent(state: state, staleDate: nil)
        Task {
            await activity.update(content)
        }
    }

    // MARK: - Stop

    func stopActivity() {
        guard let activity = currentActivity else { return }
        Task {
            await activity.end(nil, dismissalPolicy: .immediate)
            await MainActor.run {
                self.currentActivity = nil
                self.isLiveActivityRunning = false
            }
        }
    }

    // MARK: - Recover existing activities

    func resumeExistingActivities(prayers: DailyPrayers) {
        let existing = Activity<PrayerTimesAttributes>.activities
        if let first = existing.first {
            currentActivity = first
            isLiveActivityRunning = true
            updateActivity(prayers: prayers)
        }
    }

    // MARK: - Scheduled updates

    private func scheduleUpdates(prayers: DailyPrayers) {
        // Update once a minute — in production you'd use background refresh
        Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] timer in
            Task { @MainActor in
                guard let self, self.isLiveActivityRunning else {
                    timer.invalidate()
                    return
                }
                self.updateActivity(prayers: prayers)
            }
        }

        // Re-calculate fresh prayers at each prayer transition
        for prayer in prayers.all {
            let fireDate = prayer.time.addingTimeInterval(30) // 30s after prayer starts
            let delay = fireDate.timeIntervalSinceNow
            guard delay > 0 else { continue }
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.updateActivity(prayers: prayers)
            }
        }
    }

    // MARK: - Helpers

    private func makeContentState(from prayers: DailyPrayers) -> PrayerTimesAttributes.ContentState {
        // Mirror the @AppStorage default of true — if key was never written, treat as enabled
        let showHanafiAsr = (UserDefaults.standard.object(forKey: "showHanafiAsr") as? Bool) ?? true
        let now = Date()
        let current = prayers.currentPrayer(at: now, showHanafiAsr: showHanafiAsr)
        let next = prayers.nextPrayer(after: now, showHanafiAsr: showHanafiAsr) ?? prayers.isha

        let entries = prayers.all.map { p in
            PrayerEntry(name: p.name, time: p.time, isCurrent: p.name == current.name)
        }

        return PrayerTimesAttributes.ContentState(
            currentPrayerName: current.name,
            nextPrayerName: next.name,
            nextPrayerTime: next.time,
            allPrayers: entries
        )
    }
}
