//
//  CleaningHistory.swift
//  KeyFreeze
//
//  Tracks completed cleanings, weekly streaks, and reminder frequencies.
//

import Foundation

enum CleaningReminderFrequency: String, CaseIterable, Identifiable {
    case off
    case weekly
    case monthly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: return "Off"
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        }
    }
}

struct CleaningStats: Codable, Equatable {

    var totalCleanings: Int = 0
    var lastCleanedDate: Date?
    var currentStreak: Int = 0
    var lastStreakWeekKey: String?

    static let userDefaultsKey = "cleaningStats"

    mutating func recordCompletedCleaning(on date: Date = Date()) {
        totalCleanings += 1
        lastCleanedDate = date

        let calendar = Calendar(identifier: .iso8601)
        let currentKey = Self.weekKey(for: date, calendar: calendar)
        let previousDate = calendar.date(byAdding: .weekOfYear, value: -1, to: date) ?? date
        let previousKey = Self.weekKey(for: previousDate, calendar: calendar)

        if lastStreakWeekKey == currentKey {
            currentStreak = max(currentStreak, 1)
        } else if lastStreakWeekKey == previousKey {
            currentStreak += 1
        } else {
            currentStreak = 1
        }
        lastStreakWeekKey = currentKey
    }

    private static func weekKey(for date: Date, calendar: Calendar) -> String {
        let year = calendar.component(.yearForWeekOfYear, from: date)
        let week = calendar.component(.weekOfYear, from: date)
        return "\(year)-W\(week)"
    }

    static func load() -> CleaningStats {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey),
              let decoded = try? JSONDecoder().decode(CleaningStats.self, from: data) else {
            return CleaningStats()
        }
        return decoded
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.userDefaultsKey)
        }
    }
}
