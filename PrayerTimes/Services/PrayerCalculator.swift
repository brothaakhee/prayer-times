import Foundation
import CoreLocation

/// Calculates Islamic prayer times using the standard astronomical algorithm.
/// Based on: http://praytimes.org/calculation
struct PrayerCalculator {

    // MARK: - Public API

    static func calculate(
        for date: Date,
        coordinate: CLLocationCoordinate2D,
        method: CalculationMethod,
        timeZone: TimeZone = .current
    ) -> DailyPrayers {
        let lat = coordinate.latitude
        let lng = coordinate.longitude
        // Use secondsFromGMT(for:) to correctly handle DST for the specific date
        let tzOffset = Double(timeZone.secondsFromGMT(for: date)) / 3600.0

        let cal = Calendar(identifier: .gregorian)
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        let Y = Double(comps.year!)
        let M = Double(comps.month!)
        let D = Double(comps.day!)

        // Calculate Julian Date at local noon for accurate sun position
        let jd = julianDate(year: Y, month: M, day: D + (12.0 - tzOffset) / 24.0)
        let (dec, eqt) = sunPosition(jd: jd)

        // Solar noon (Dhuhr)
        let dhuhrH = 12.0 + tzOffset - lng / 15.0 - eqt

        // Sun at -0.8333° = centre of sun on horizon (sunrise/sunset)
        let sunriseH  = dhuhrH - timeDiff(angle: -0.8333, lat: lat, dec: dec)
        let sunsetH   = dhuhrH + timeDiff(angle: -0.8333, lat: lat, dec: dec)

        // Fajr
        let fajrH = dhuhrH - timeDiff(angle: method.fajrAngle, lat: lat, dec: dec)

        // Isha
        let ishaH: Double
        if let angle = method.ishaAngle {
            ishaH = dhuhrH + timeDiff(angle: angle, lat: lat, dec: dec)
        } else if let mins = method.ishaMinutes {
            ishaH = sunsetH + mins / 60.0
        } else {
            ishaH = dhuhrH + timeDiff(angle: 17.0, lat: lat, dec: dec) // fallback
        }

        // Asr — always calculate both Shafi'i (shadow = 1) and Hanafi (shadow = 2)
        let asrH       = dhuhrH + asrTime(shadowFactor: 1.0, lat: lat, dec: dec)
        let hanafiAsrH = dhuhrH + asrTime(shadowFactor: 2.0, lat: lat, dec: dec)

        func toDate(_ hours: Double) -> Date {
            var c = cal.dateComponents([.year, .month, .day], from: date)
            let totalSec = Int((hours * 3600).rounded())
            c.hour    = (totalSec / 3600) % 24
            c.minute  = (totalSec % 3600) / 60
            c.second  = totalSec % 60
            c.timeZone = timeZone
            return cal.date(from: c) ?? date
        }

        return DailyPrayers(
            fajr:     Prayer(name: "Fajr",         time: toDate(fajrH)),
            sunrise:  Prayer(name: "Sunrise",       time: toDate(sunriseH)),
            dhuhr:    Prayer(name: "Dhuhr",         time: toDate(dhuhrH)),
            asr:      Prayer(name: "Asr",           time: toDate(asrH)),
            hanafiAsr: Prayer(name: "Asr (Hanafi)", time: toDate(hanafiAsrH)),
            maghrib:  Prayer(name: "Maghrib",       time: toDate(sunsetH)),
            isha:     Prayer(name: "Isha",          time: toDate(ishaH))
        )
    }

    // MARK: - Private Maths

    /// Julian Date from proleptic Gregorian calendar
    private static func julianDate(year: Double, month: Double, day: Double) -> Double {
        var y = year, m = month
        if m <= 2 { y -= 1; m += 12 }
        let A = floor(y / 100.0)
        let B = 2.0 - A + floor(A / 4.0)
        return floor(365.25 * (y + 4716)) + floor(30.6001 * (m + 1)) + day + B - 1524.5
    }

    /// Returns (declination °, equation of time hours) for the given Julian Date.
    private static func sunPosition(jd: Double) -> (dec: Double, eqt: Double) {
        let D = jd - 2451545.0
        let g = fixAngle(357.529 + 0.98560028 * D)  // mean anomaly, normalized to [0, 360)
        let q = fixAngle(280.459 + 0.98564736 * D)  // mean longitude, normalized to [0, 360)
        let L = fixAngle(q + 1.915 * sin(rad(g)) + 0.020 * sin(rad(2 * g))) // ecliptic longitude
        let e = 23.439 - 0.00000036 * D            // obliquity

        let RA = deg(atan2(cos(rad(e)) * sin(rad(L)), cos(rad(L)))) / 15.0
        let dec = deg(asin(sin(rad(e)) * sin(rad(L))))
        let eqt = q / 15.0 - fixHour(RA)
        return (dec, eqt)
    }

    /// Normalize angle to [0, 360) degrees
    private static func fixAngle(_ a: Double) -> Double {
        var r = a.truncatingRemainder(dividingBy: 360)
        if r < 0 { r += 360 }
        return r
    }

    /// Hours from solar noon to when the sun is at `angle` degrees below horizon.
    private static func timeDiff(angle: Double, lat: Double, dec: Double) -> Double {
        let numerator   = -sin(rad(angle)) - sin(rad(lat)) * sin(rad(dec))
        let denominator =  cos(rad(lat))  * cos(rad(dec))
        guard abs(denominator) > 1e-10 else { return 0 }
        let cosVal = min(1, max(-1, numerator / denominator)) // clamp for acos
        return deg(acos(cosVal)) / 15.0
    }

    /// Hours after solar noon for Asr given shadow factor (1=Shafi, 2=Hanafi).
    private static func asrTime(shadowFactor: Double, lat: Double, dec: Double) -> Double {
        let angle = -deg(atan(1.0 / (shadowFactor + tan(rad(abs(lat - dec))))))
        return timeDiff(angle: angle, lat: lat, dec: dec)
    }

    private static func fixHour(_ h: Double) -> Double {
        var r = h.truncatingRemainder(dividingBy: 24)
        if r < 0 { r += 24 }
        return r
    }

    private static func rad(_ d: Double) -> Double { d * .pi / 180 }
    private static func deg(_ r: Double) -> Double { r * 180 / .pi }
}
