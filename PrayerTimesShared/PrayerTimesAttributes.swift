import ActivityKit
import Foundation

// Shared between app target and widget extension
public struct PrayerTimesAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var currentPrayerName: String
        public var nextPrayerName: String
        public var nextPrayerTime: Date
        public var allPrayers: [PrayerEntry]

        public init(
            currentPrayerName: String,
            nextPrayerName: String,
            nextPrayerTime: Date,
            allPrayers: [PrayerEntry]
        ) {
            self.currentPrayerName = currentPrayerName
            self.nextPrayerName = nextPrayerName
            self.nextPrayerTime = nextPrayerTime
            self.allPrayers = allPrayers
        }
    }

    public var startDate: Date

    public init(startDate: Date) {
        self.startDate = startDate
    }
}

public struct PrayerEntry: Codable, Hashable {
    public var name: String
    public var time: Date
    public var isCurrent: Bool

    public init(name: String, time: Date, isCurrent: Bool) {
        self.name = name
        self.time = time
        self.isCurrent = isCurrent
    }
}
