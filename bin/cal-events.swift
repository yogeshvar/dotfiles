import CoreGraphics
import EventKit
import Foundation

struct CLIError: Error {
    let message: String
}

final class AccessBox: @unchecked Sendable {
    var granted = false
}

func emitJSON(_ object: Any) {
    guard JSONSerialization.isValidJSONObject(object),
          let data = try? JSONSerialization.data(withJSONObject: object),
          let text = String(data: data, encoding: .utf8) else {
        print("{\"error\":\"json failed\"}")
        return
    }
    print(text)
}

func emitError(_ message: String) -> Never {
    emitJSON(["error": message])
    exit(0)
}

func makeISOFormatter() -> ISO8601DateFormatter {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withColonSeparatorInTimeZone]
    formatter.timeZone = TimeZone.current
    return formatter
}

func colorByte(_ value: CGFloat) -> Int {
    Int((min(1, max(0, value)) * 255).rounded())
}

func hexColor(_ color: CGColor?) -> String {
    guard let color else { return "#000000" }
    let rgb: CGColor
    if let space = CGColorSpace(name: CGColorSpace.sRGB),
       let converted = color.converted(to: space, intent: .defaultIntent, options: nil) {
        rgb = converted
    } else if let model = color.colorSpace?.model, model == .rgb || model == .monochrome {
        rgb = color
    } else {
        return "#000000"
    }
    guard let components = rgb.components, let first = components.first else {
        return "#000000"
    }
    let red: CGFloat
    let green: CGFloat
    let blue: CGFloat
    if components.count >= 3 {
        red = components[0]
        green = components[1]
        blue = components[2]
    } else {
        red = first
        green = first
        blue = first
    }
    return String(format: "#%02x%02x%02x", colorByte(red), colorByte(green), colorByte(blue))
}

func jsonString(_ value: String?) -> Any {
    if let value, !value.isEmpty {
        return value
    }
    return NSNull()
}

func isMeetingHost(_ host: String) -> Bool {
    let normalized = host.lowercased()
    for domain in ["meet.google.com", "zoom.us", "teams.microsoft.com"] {
        if normalized == domain || normalized.hasSuffix("." + domain) {
            return true
        }
    }
    return false
}

func firstMeetingLink(in text: String?) -> String? {
    guard let text, !text.isEmpty else { return nil }
    guard let regex = try? NSRegularExpression(pattern: #"https://[^\s<>"']+"#) else {
        return nil
    }
    let range = NSRange(text.startIndex..., in: text)
    for match in regex.matches(in: text, range: range) {
        guard let matchRange = Range(match.range, in: text) else { continue }
        var link = String(text[matchRange])
        let trim: Set<Character> = ["<", ">", "\"", "'", ".", ",", ";", ")", "]"]
        while let last = link.last, trim.contains(last) {
            link.removeLast()
        }
        guard let url = URL(string: link), let host = url.host, isMeetingHost(host) else {
            continue
        }
        return link
    }
    return nil
}

func eventURL(_ event: EKEvent) -> Any {
    if let absolute = event.url?.absoluteString, !absolute.isEmpty {
        return absolute
    }
    if let link = firstMeetingLink(in: event.location) ?? firstMeetingLink(in: event.notes) {
        return link
    }
    return NSNull()
}

func eventTitle(_ event: EKEvent) -> String {
    if let title = event.title, !title.isEmpty {
        return title
    }
    return "(no title)"
}

struct Options {
    var hours = 36
    var calendars: [String] = []
    var fake = false
}

func parseArgs() throws -> Options {
    var options = Options()
    let args = CommandLine.arguments
    var index = 1
    while index < args.count {
        let arg = args[index]
        switch arg {
        case "--fake":
            options.fake = true
        case "--hours":
            index += 1
            guard index < args.count, let hours = Int(args[index]), hours >= 0 else {
                throw CLIError(message: "invalid --hours")
            }
            options.hours = hours
        case "--calendar":
            index += 1
            guard index < args.count, !args[index].hasPrefix("-") else {
                throw CLIError(message: "missing --calendar name")
            }
            options.calendars.append(args[index])
        default:
            throw CLIError(message: "unknown argument: \(arg)")
        }
        index += 1
    }
    return options
}

func emitFake(now: Date, iso: ISO8601DateFormatter) {
    let calendar = Calendar.current
    let dayStart = calendar.startOfDay(for: now)
    let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart.addingTimeInterval(86400)
    let soon = now.addingTimeInterval(30 * 60)
    let soonEnd = now.addingTimeInterval(90 * 60)
    let later = now.addingTimeInterval(3 * 3600)
    let laterEnd = now.addingTimeInterval(4 * 3600)
    let events: [[String: Any]] = [
        [
            "title": "Sample all-day",
            "start": iso.string(from: dayStart),
            "end": iso.string(from: dayEnd),
            "allDay": true,
            "calendar": "Personal",
            "color": "#34a853",
            "location": NSNull(),
            "url": NSNull(),
        ],
        [
            "title": "Sample meeting",
            "start": iso.string(from: soon),
            "end": iso.string(from: soonEnd),
            "allDay": false,
            "calendar": "Work",
            "color": "#4285f4",
            "location": "Video call",
            "url": "https://meet.google.com/abc-defg-hij",
        ],
        [
            "title": "(no title)",
            "start": iso.string(from: later),
            "end": iso.string(from: laterEnd),
            "allDay": false,
            "calendar": "Work",
            "color": "#4285f4",
            "location": "Desk",
            "url": "https://zoom.us/j/123456789",
        ],
    ]
    emitJSON(["now": iso.string(from: now), "events": events])
}

func waitForAccess(_ store: EKEventStore) -> Bool {
    let box = AccessBox()
    let semaphore = DispatchSemaphore(value: 0)
    // Completion may arrive on the main queue. Slice the wait and pump the run
    // loop so a 10s DispatchSemaphore timeout cannot deadlock the process.
    if #available(macOS 14, *) {
        store.requestFullAccessToEvents { granted, _ in
            box.granted = granted
            semaphore.signal()
        }
    } else {
        store.requestAccess(to: .event) { granted, _ in
            box.granted = granted
            semaphore.signal()
        }
    }
    let deadline = Date().addingTimeInterval(10)
    while true {
        if semaphore.wait(timeout: .now() + .milliseconds(100)) == .success {
            return box.granted
        }
        if Date() >= deadline {
            return false
        }
        RunLoop.current.run(mode: .default, before: Date(timeIntervalSinceNow: 0.05))
    }
}

func selectedCalendars(_ store: EKEventStore, names: [String]) -> [EKCalendar] {
    let eventCalendars = store.calendars(for: .event)
    if names.isEmpty {
        return eventCalendars
    }
    let wanted = Set(names)
    return eventCalendars.filter { wanted.contains($0.title) }
}

func eventObject(_ event: EKEvent, iso: ISO8601DateFormatter) -> [String: Any] {
    let calendar = event.calendar
    return [
        "title": eventTitle(event),
        "start": iso.string(from: event.startDate),
        "end": iso.string(from: event.endDate),
        "allDay": event.isAllDay,
        "calendar": calendar?.title ?? "",
        "color": hexColor(calendar?.cgColor),
        "location": jsonString(event.location),
        "url": eventURL(event),
    ]
}

func emitEvents(options: Options, now: Date, iso: ISO8601DateFormatter) {
    let store = EKEventStore()
    guard waitForAccess(store) else {
        emitJSON(["error": "no-access"])
        exit(0)
    }
    let start = Calendar.current.startOfDay(for: now)
    let end = now.addingTimeInterval(TimeInterval(options.hours) * 3600)
    let calendars = selectedCalendars(store, names: options.calendars)
    // EventKit treats an empty list as "every calendar", so stop here instead.
    if calendars.isEmpty && !options.calendars.isEmpty {
        emitError("calendar not found: " + options.calendars.joined(separator: ", "))
    }
    let predicate = store.predicateForEvents(withStart: start, end: end, calendars: calendars)
    let events = store.events(matching: predicate)
        .filter { $0.endDate > now }
        .sorted { $0.startDate < $1.startDate }
        .map { eventObject($0, iso: iso) }
    emitJSON(["now": iso.string(from: now), "events": events])
}

func run() throws {
    let options = try parseArgs()
    let now = Date()
    let iso = makeISOFormatter()
    if options.fake {
        emitFake(now: now, iso: iso)
        return
    }
    emitEvents(options: options, now: now, iso: iso)
}

do {
    try run()
} catch let error as CLIError {
    emitError(error.message)
} catch {
    emitError(error.localizedDescription)
}
