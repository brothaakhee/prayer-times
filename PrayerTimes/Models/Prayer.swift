import Foundation

struct Prayer: Identifiable, Hashable {
    var id: String { name }   // stable — name never changes
    let name: String
    let time: Date
    var isCurrent: Bool = false

    var formattedTime: String {
        let fmt = DateFormatter()
        fmt.timeStyle = .short
        return fmt.string(from: time)
    }
}

struct DailyPrayers {
    let fajr: Prayer
    let sunrise: Prayer
    let dhuhr: Prayer
    let asr: Prayer
    let hanafiAsr: Prayer      // always calculated; shown separately when enabled
    let maghrib: Prayer
    let isha: Prayer

    /// All prayers including sunrise (for display and Live Activity — excludes hanafiAsr)
    var all: [Prayer] { [fajr, sunrise, dhuhr, asr, maghrib, isha] }

    /// Only the 5 obligatory prayers (for current prayer logic)
    var obligatory: [Prayer] { [fajr, dhuhr, asr, maghrib, isha] }

    /// Returns prayers with isCurrent set for whichever prayer window is active
    func withCurrentMarked(at date: Date = Date()) -> DailyPrayers {
        // Use obligatory prayers to determine current prayer window
        let times = obligatory.map { $0.time }
        var currentIndex = 0
        for (i, t) in times.enumerated() {
            if date >= t { currentIndex = i }
        }
        let currentPrayerName = obligatory[currentIndex].name

        var updated = all
        for i in 0..<updated.count {
            updated[i].isCurrent = (updated[i].name == currentPrayerName)
        }
        return DailyPrayers(
            fajr:     updated[0],
            sunrise:  updated[1],
            dhuhr:    updated[2],
            asr:      updated[3],
            hanafiAsr: hanafiAsr,   // pass through unchanged
            maghrib:  updated[4],
            isha:     updated[5]
        )
    }

    /// Effective prayer sequence for countdown/current logic.
    /// When showHanafiAsr is true, Hanafi Asr is inserted between Asr and Maghrib.
    func effectiveSequence(showHanafiAsr: Bool) -> [Prayer] {
        showHanafiAsr
            ? [fajr, dhuhr, asr, hanafiAsr, maghrib, isha]
            : [fajr, dhuhr, asr, maghrib, isha]
    }

    /// The next prayer after the given date.
    /// Pass showHanafiAsr: true to treat Hanafi Asr as a real transition point.
    func nextPrayer(after date: Date = Date(), showHanafiAsr: Bool = false) -> Prayer? {
        effectiveSequence(showHanafiAsr: showHanafiAsr).first { $0.time > date }
    }

    /// The currently active prayer.
    func currentPrayer(at date: Date = Date(), showHanafiAsr: Bool = false) -> Prayer {
        var current = fajr
        for p in effectiveSequence(showHanafiAsr: showHanafiAsr) where date >= p.time {
            current = p
        }
        return current
    }
}
