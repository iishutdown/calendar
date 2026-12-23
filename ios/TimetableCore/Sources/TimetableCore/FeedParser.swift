import Foundation

/// Reads the ICS file that the school's LISE timetable produces.
public enum FeedParser {
    public enum ParseError: Error { case notACalendar }

    public static func parse(_ text: String) throws -> [Session] {
        guard text.contains("BEGIN:VCALENDAR") else { throw ParseError.notACalendar }

        // Lines that start with a space or tab continue the line above.
        let unfolded = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .replacingOccurrences(of: "\n ", with: "")
            .replacingOccurrences(of: "\n\t", with: "")

        var sessions: [Session] = []
        var event: [String: String]?
        for line in unfolded.split(separator: "\n") {
            if line == "BEGIN:VEVENT" {
                event = [:]
            } else if line == "END:VEVENT" {
                if let event, let session = session(from: event) { sessions.append(session) }
                event = nil
            } else if event != nil, let colon = line.firstIndex(of: ":") {
                // Drop parameters: "DTSTART;TZID=Europe/Paris" is just "DTSTART".
                let name = line[..<colon].prefix { $0 != ";" }
                event?[String(name)] = String(line[line.index(after: colon)...])
            }
        }
        return sessions.sorted { ($0.start, $0.id) < ($1.start, $1.id) }
    }

    private static func session(from event: [String: String]) -> Session? {
        guard let start = event["DTSTART"].flatMap(date), let end = event["DTEND"].flatMap(date), end > start
        else { return nil }

        let details = details(event["DESCRIPTION"] ?? "")
        let summary = clean(event["SUMMARY"] ?? "")
        let code = String(summary.prefix { $0 != " " })
        let key = courseKey(code)
        let rawKind = details["TYPE_ACTIVITE"] ?? parenthesised(summary) ?? ""
        let rawNote = details["DESCRIPTION"] ?? ""
        let module = details["MODULES"] ?? ""

        return Session(
            id: event["UID"].map(clean) ?? "\(code)-\(event["DTSTART"]!)",
            start: start,
            end: end,
            courseKey: key,
            courseName: Course.renames[key] ?? (module.isEmpty ? code : module),
            kind: kind(rawKind, note: rawNote),
            room: room(event["LOCATION"] ?? ""),
            teachers: (details["INTERVENANTS"] ?? "")
                .split(whereSeparator: { ",;/".contains($0) })
                .map { person(String($0)) }
                .filter { !$0.isEmpty },
            note: note(rawNote)
        )
    }

    /// "- MODULES : Vibration Analysis\n- INTERVENANTS : DONG Hao\n" as a dictionary.
    private static func details(_ description: String) -> [String: String] {
        var result: [String: String] = [:]
        for part in description.components(separatedBy: "\\n") {
            guard let colon = part.firstIndex(of: ":") else { continue }
            let name = part[..<colon].trimmingCharacters(in: CharacterSet(charactersIn: " -"))
            result[name] = clean(String(part[part.index(after: colon)...]))
        }
        return result
    }

    static func clean(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\n", with: " ")
            .replacingOccurrences(of: "\\,", with: ",")
            .replacingOccurrences(of: "\\;", with: ";")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Times without a "Z" are Paris clock times.
    static func date(_ value: String) -> Date? {
        let digits = value.filter(\.isNumber)
        guard digits.count == 8 || digits.count >= 12 else { return nil }
        let numbers = digits.map { $0.wholeNumberValue! }
        func number(_ range: Range<Int>) -> Int { numbers[range].reduce(0) { $0 * 10 + $1 } }

        var parts = DateComponents()
        parts.year = number(0..<4)
        parts.month = number(4..<6)
        parts.day = number(6..<8)
        if digits.count >= 12 {
            parts.hour = number(8..<10)
            parts.minute = number(10..<12)
        }
        var calendar = ParisTime.calendar
        if value.hasSuffix("Z") { calendar.timeZone = TimeZone(identifier: "UTC")! }
        return calendar.date(from: parts)
    }

    /// The part before the campus: "MR_FOF_S1_IFEA_PA_2627" is "IFEA".
    static func courseKey(_ code: String) -> String {
        let parts = code.split(separator: "_").map(String.init)
        if let campus = parts.firstIndex(of: "PA"), campus > 0 { return parts[campus - 1] }
        return parts.count > 2 ? parts[2] : code
    }

    private static func parenthesised(_ text: String) -> String? {
        guard let open = text.firstIndex(of: "("), let close = text[open...].firstIndex(of: ")") else { return nil }
        return String(text[text.index(after: open)..<close])
    }

    static func kind(_ raw: String, note: String) -> Session.Kind {
        let raw = raw.uppercased()
        if raw.contains("TEST") || raw.contains("EXAM") || note.lowercased().hasPrefix("exam") { return .exam }
        switch raw {
        case "CM": return .lecture
        case "TD", "ED_TD": return .tutorial
        case "TP": return .lab
        default: return .other
        }
    }

    /// "PA_Salle_A3_INFO\n" is "Salle A3 INFO".
    static func room(_ raw: String) -> String {
        var text = clean(raw)
        if text.hasPrefix("PA_") { text.removeFirst(3) }
        if text.lowercased().hasPrefix("salle_") { text = "Salle " + text.dropFirst(6) }
        return text.replacingOccurrences(of: "_", with: " ").trimmingCharacters(in: .whitespaces)
    }

    /// "MARQUEZ COSTA Juan-Pablo" is "Juan-Pablo Marquez Costa".
    static func person(_ raw: String) -> String {
        let words = raw.split(separator: " ").map(String.init)
        let surnames = words.filter { $0.count > 1 && $0 == $0.uppercased() && $0 != $0.lowercased() }
        let given = words.filter { !surnames.contains($0) }
        guard !surnames.isEmpty, !given.isEmpty else { return words.joined(separator: " ") }
        return (given + surnames.map(\.capitalized)).joined(separator: " ")
    }

    /// Drops a leading "EXAM :", which the exam badge already says.
    static func note(_ raw: String) -> String {
        guard raw.lowercased().hasPrefix("exam") else { return raw }
        return String(raw.dropFirst(4).drop { " :".contains($0) })
    }
}
