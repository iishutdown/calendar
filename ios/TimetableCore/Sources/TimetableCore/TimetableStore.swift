import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// What is saved on the phone.
public struct Snapshot: Codable, Equatable, Sendable {
    public var sessions: [Session]
    public var fetchedAt: Date?

    public init(sessions: [Session] = [], fetchedAt: Date? = nil) {
        self.sessions = sessions
        self.fetchedAt = fetchedAt
    }

    /// The feed drops classes once they are over, so finished ones are kept from the last copy.
    public func merging(_ fresh: [Session], at now: Date) -> Snapshot {
        let freshIDs = Set(fresh.map(\.id))
        let past = sessions.filter { $0.end <= now && !freshIDs.contains($0.id) }
        return Snapshot(sessions: (past + fresh).sorted { ($0.start, $0.id) < ($1.start, $1.id) }, fetchedAt: now)
    }
}

/// Saves the timetable and course choices where both the app and its widgets can read them.
public struct TimetableStore: Sendable {
    public static let feedURLs = [
        URL(string: "https://iishutdown.github.io/calendar/feed.ics")!,
        URL(string: "https://raw.githubusercontent.com/iishutdown/calendar/main/feed.ics")!,
    ]

    public let folder: URL
    /// False when the app and widgets can't share a folder. Each then keeps its own copy.
    public let isShared: Bool

    public init(folder: URL, isShared: Bool = false) {
        self.folder = folder
        self.isShared = isShared
    }

    public static let shared: TimetableStore = {
        let files = FileManager.default
        #if canImport(Darwin)
        for group in AppGroup.candidates() {
            if let url = files.containerURL(forSecurityApplicationGroupIdentifier: group) {
                return TimetableStore(folder: url, isShared: true)
            }
        }
        #endif
        let support = files.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return TimetableStore(folder: support)
    }()

    private var snapshotURL: URL { folder.appendingPathComponent("timetable.json") }
    private var hiddenURL: URL { folder.appendingPathComponent("hidden-courses.json") }

    public func loadSnapshot() -> Snapshot { read(Snapshot.self, from: snapshotURL) ?? Snapshot() }
    public func save(_ snapshot: Snapshot) throws { try write(snapshot, to: snapshotURL) }

    public func loadHiddenCourses() -> Set<String> {
        read(Set<String>.self, from: hiddenURL) ?? Course.hiddenByDefault
    }
    public func save(hiddenCourses: Set<String>) throws { try write(hiddenCourses, to: hiddenURL) }

    public func loadTimetable() -> Timetable {
        Timetable(all: loadSnapshot().sessions, hiddenCourses: loadHiddenCourses())
    }

    private func read<T: Decodable>(_ type: T.Type, from url: URL) -> T? {
        (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(type, from: $0) }
    }

    private func write(_ value: some Encodable, to url: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try JSONEncoder().encode(value).write(to: url, options: .atomic)
    }

    // MARK: Updating

    public enum UpdateError: Error { case badResponse, empty }

    /// Downloads the feed and saves it. Throws, and keeps the saved copy, if anything is wrong with it.
    @discardableResult
    public func update(now: Date = .now) async throws -> Snapshot {
        var failure: Error = UpdateError.badResponse
        for url in Self.feedURLs {
            do {
                let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
                let (data, response) = try await URLSession.shared.data(for: request)
                guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw UpdateError.badResponse }
                let fresh = try FeedParser.parse(String(decoding: data, as: UTF8.self))
                guard !fresh.isEmpty else { throw UpdateError.empty }
                let snapshot = loadSnapshot().merging(fresh, at: now)
                try save(snapshot)
                return snapshot
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                failure = error
            }
        }
        throw failure
    }

    /// Updates only when the saved copy is older than two hours. The feed itself changes every three.
    public func updateIfStale(now: Date = .now) async {
        if let fetched = loadSnapshot().fetchedAt, now.timeIntervalSince(fetched) < 2 * 3600 { return }
        _ = try? await update(now: now)
    }
}

/// xtool renames the App Group when it signs with a personal Apple ID,
/// so the real name is looked up when the app runs.
enum AppGroup {
    static let base = "com.iishutdown.timetable"
    static let widgetSuffix = ".TimetableWidget"

    static func candidates(bundle: Bundle = .main) -> [String] {
        var names: [String] = []
        if let url = bundle.url(forResource: "embedded", withExtension: "mobileprovision"),
            let data = try? Data(contentsOf: url) {
            names += groups(inProfile: data)
        }
        if let id = bundle.bundleIdentifier { names.append(derived(fromBundleID: id)) }
        names.append("group.\(base)")
        return names
    }

    /// The profile is a signed file with a property list inside it.
    static func groups(inProfile data: Data) -> [String] {
        guard let start = data.range(of: Data("<?xml".utf8)),
            let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex),
            let plist = try? PropertyListSerialization.propertyList(
                from: data.subdata(in: start.lowerBound..<end.upperBound), format: nil) as? [String: Any],
            let entitlements = plist["Entitlements"] as? [String: Any]
        else { return [] }
        return (entitlements["com.apple.security.application-groups"] as? [String] ?? [])
            .filter { $0.hasSuffix(base) }
    }

    static func derived(fromBundleID id: String) -> String {
        "group." + (id.hasSuffix(widgetSuffix) ? String(id.dropLast(widgetSuffix.count)) : id)
    }
}
