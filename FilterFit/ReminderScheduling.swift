import Foundation

/// Reminder choices saved in UserDefaults. Settings writes them with @AppStorage, and
/// the scheduler reads them here, so both see the same values.
enum ReminderSettings {
    static let checkInDaysKey = "reminders.checkInDays"
    static let leadDaysKey = "reminders.leadDays"
    static let minuteOfDayKey = "reminders.minuteOfDay"
    static let vehicleGroupKey = "reminders.vehicleGroup"

    /// Days between mileage check-ins. Zero turns check-ins off.
    static let defaultCheckInDays = 0
    /// Days before a service is due that its reminder fires. Zero means on the due day.
    static let defaultLeadDays = 3
    /// Time of day in minutes after midnight: 9:00.
    static let defaultMinuteOfDay = 9 * 60

    static var checkInDays: Int {
        UserDefaults.standard.object(forKey: checkInDaysKey) as? Int ?? defaultCheckInDays
    }

    static var leadDays: Int {
        UserDefaults.standard.object(forKey: leadDaysKey) as? Int ?? defaultLeadDays
    }

    static var minuteOfDay: Int {
        UserDefaults.standard.object(forKey: minuteOfDayKey) as? Int ?? defaultMinuteOfDay
    }

    /// The group that gets reminders, or nil for every vehicle.
    static var vehicleGroup: VehicleGroup? {
        UserDefaults.standard.string(forKey: vehicleGroupKey).flatMap(VehicleGroup.init(storageValue:))
    }
}

/// One notification the app plans to show, before it is handed to iOS.
struct ScheduledReminder: Equatable, Sendable {
    let identifier: String
    let title: String
    let body: String
    let date: Date
}

/// Works out when reminders fire. These are pure functions, so the rules can be
/// tested with a fixed calendar.
enum ReminderPlanner {
    /// Whether a vehicle in `group` gets reminders when Settings has chosen `selected`.
    /// A nil `selected` means every vehicle.
    static func includes(_ group: VehicleGroup?, selected: VehicleGroup?) -> Bool {
        guard let selected else { return true }
        guard let group else { return false }
        return group.matches(selected)
    }

    /// Check-in moments: `count` times, one every `intervalDays` from `now`, each at
    /// `minuteOfDay`. Moments that are not in the future are skipped.
    static func checkInMoments(
        now: Date,
        intervalDays: Int,
        minuteOfDay: Int,
        count: Int,
        calendar: Calendar
    ) -> [Date] {
        guard intervalDays > 0, count > 0 else { return [] }
        return (1...count).compactMap { (step: Int) -> Date? in
            guard let day = calendar.date(byAdding: .day, value: step * intervalDays, to: now),
                  let when = ReminderPlanner.moment(on: day, minuteOfDay: minuteOfDay, calendar: calendar),
                  when > now else { return nil }
            return when
        }
    }

    /// When to remind about a service due on `dueDate`: `leadDays` before it, at
    /// `minuteOfDay`. If that moment has passed, the next `minuteOfDay` after `now`.
    static func serviceMoment(
        dueDate: Date,
        leadDays: Int,
        minuteOfDay: Int,
        now: Date,
        calendar: Calendar
    ) -> Date? {
        guard let leadDay = calendar.date(byAdding: .day, value: -leadDays, to: dueDate),
              let candidate = moment(on: leadDay, minuteOfDay: minuteOfDay, calendar: calendar) else {
            return nil
        }
        if candidate > now { return candidate }
        return nextMoment(after: now, minuteOfDay: minuteOfDay, calendar: calendar)
    }

    /// The first `minuteOfDay` strictly after `date`.
    static func nextMoment(after date: Date, minuteOfDay: Int, calendar: Calendar) -> Date? {
        guard let today = moment(on: date, minuteOfDay: minuteOfDay, calendar: calendar) else {
            return nil
        }
        if today > date { return today }
        return calendar.date(byAdding: .day, value: 1, to: today)
    }

    /// `minuteOfDay` on the calendar day that contains `day`.
    static func moment(on day: Date, minuteOfDay: Int, calendar: Calendar) -> Date? {
        calendar.date(
            bySettingHour: minuteOfDay / 60,
            minute: minuteOfDay % 60,
            second: 0,
            of: day
        )
    }
}

extension AppModel {
    /// True when at least one vehicle has service reminders turned on.
    var hasServiceReminders: Bool {
        garage.vehicles.contains { serviceProfile(for: $0).remindersEnabled }
    }

    /// Rebuilds every reminder from the saved settings, the garage and each vehicle's
    /// service plan, and replaces what is pending. Call it after anything that moves a
    /// reminder: a setting, a reading, a logged service, or a change to the garage.
    func refreshReminders(now: Date = Date()) {
        let calendar = Calendar.current
        let minuteOfDay = ReminderSettings.minuteOfDay
        let unit = distanceUnit
        var reminders: [ScheduledReminder] = []

        // Only vehicles in the group chosen in Settings get reminders. With no group
        // chosen, every vehicle does.
        let selectedGroup = ReminderSettings.vehicleGroup
        let vehicles = garage.vehicles.filter { vehicle in
            ReminderPlanner.includes(serviceProfile(for: vehicle).reminderGroup, selected: selectedGroup)
        }

        let checkInDays = ReminderSettings.checkInDays
        if checkInDays > 0, !vehicles.isEmpty {
            let title = String.localized("reminder.checkin_title", defaultValue: "Update your mileage")
            let body = String.localized(
                "reminder.checkin_body",
                defaultValue: "Log the current odometer reading for your vehicles."
            )
            let moments = ReminderPlanner.checkInMoments(
                now: now,
                intervalDays: checkInDays,
                minuteOfDay: minuteOfDay,
                count: 6,
                calendar: calendar
            )
            for (index, moment) in moments.enumerated() {
                reminders.append(ScheduledReminder(
                    identifier: "reminder.checkin.\(index)",
                    title: title,
                    body: body,
                    date: moment
                ))
            }
        }

        let leadDays = ReminderSettings.leadDays
        for vehicle in vehicles {
            guard serviceProfile(for: vehicle).remindersEnabled else { continue }
            let plan = servicePlan(for: vehicle)
            guard let moment = ReminderPlanner.serviceMoment(
                dueDate: plan.nextDueDate,
                leadDays: leadDays,
                minuteOfDay: minuteOfDay,
                now: now,
                calendar: calendar
            ) else { continue }

            let body = String(
                format: String.localized(
                    "reminder.service_body",
                    defaultValue: "%1$@: oil change due around %2$@."
                ),
                vehicle.displayName,
                unit.label(miles: plan.nextDueMileage)
            )
            reminders.append(ScheduledReminder(
                identifier: "reminder.service.\(vehicle.id)",
                title: String.localized("reminder.service_title", defaultValue: "Service due soon"),
                body: body,
                date: moment
            ))
        }

        let scheduled = reminders
        Task { await NotificationManager.replaceReminders(scheduled) }
    }

    /// Call after the person turns a reminder on or changes its time. iOS asks for
    /// permission only once, so this asks while the answer is still open, then
    /// rebuilds the schedule.
    func reminderSettingChanged() async {
        if ReminderSettings.checkInDays > 0 || hasServiceReminders {
            _ = await NotificationManager.requestAuthorization()
        }
        refreshReminders()
    }
}
