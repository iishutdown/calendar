import Foundation
import Testing
@testable import TimetableCore

let feed = #"""
BEGIN:VCALENDAR
VERSION:2.0
X-WR-TIMEZONE:Europe/Paris
BEGIN:VEVENT
DTSTART:20270108T144000
DTEND:20270108T175000
UID:142325235
LOCATION:PA_Salle_A3_INFO\n
SUMMARY:MR_FOF_S1_IFEA_PA_2627 (CM) MR_FOF_S1_EDT_PA_2627\n
DESCRIPTION:
 - TYPE_ACTIVITE : CM\n
 - MODULES : Introduction to finite element method\n
 - GROUPES : Formation Programme national de Master, parcours" Factory of the future" S1\n
 - INTERVENANTS : Yasothan Yannick\n
 - DESCRIPTION : FEM\n
END:VEVENT
BEGIN:VEVENT
DTSTART:20270106T140000
DTEND:20270106T160000
UID:2
LOCATION:PA_SALLE_ACCENS\n
SUMMARY:MR_FOF_S1_SMCH_PA_2627 (TEST) MR_FOF_S1_EDT_PA_2627\n
DESCRIPTION:
 - TYPE_ACTIVITE : TEST\n
 - MODULES : Solid Mechanics\n
 - INTERVENANTS : MARQUEZ COSTA Juan-Pablo\n
 - DESCRIPTION : EXAM : Mechanics\n
END:VEVENT
BEGIN:VEVENT
DTSTART:20270105T080000
DTEND:20270105T093000
UID:3
LOCATION:\n
SUMMARY:FITE_S7_LV2_PA_2627 (ED_TD) FITE_S7_LV2_E_G5_PA_2627\n
DESCRIPTION:
 - TYPE_ACTIVITE : ED_TD\n
 - MODULES : Langue vivante 2 S7 \n
 - INTERVENANTS : BUSSO Hugo\n
 - DESCRIPTION : \n
END:VEVENT
END:VCALENDAR
"""#

func paris(_ s: String) -> Date { FeedParser.date(s)! }

func session(_ id: String, _ start: String, _ end: String, key: String = "X", kind: Session.Kind = .lecture) -> Session {
    Session(id: id, start: paris(start), end: paris(end), courseKey: key, courseName: key, kind: kind,
            room: "Salle A1", teachers: [], note: "")
}

@Suite struct ParserTests {
    @Test func readsLISEEvents() throws {
        let s = try FeedParser.parse(feed)
        #expect(s.map(\.id) == ["3", "2", "142325235"])

        #expect(s[2].courseKey == "IFEA")
        #expect(s[2].courseName == "Introduction to finite element method")
        #expect(s[2].room == "Salle A3 INFO")
        #expect(s[2].shortRoom == "A3 INFO")
        #expect(s[2].teachers == ["Yasothan Yannick"])
        #expect(s[2].kind == .lecture)
        #expect(s[2].timeRange == "14:40–17:50")
        #expect(s[2].note == "FEM")

        #expect(s[1].isExam)
        #expect(s[1].note == "Mechanics")
        #expect(s[1].room == "Salle ACCENS")
        #expect(s[1].teachers == ["Juan-Pablo Marquez Costa"])

        #expect(s[0].courseName == "Spanish")
        #expect(s[0].kind == .tutorial)
        #expect(s[0].note.isEmpty)
        #expect(s[0].roomOrPlaceholder == "Room not set")
    }

    @Test func windowsLineEndings() throws {
        #expect(try FeedParser.parse(feed.replacingOccurrences(of: "\n", with: "\r\n")).count == 3)
    }

    @Test func rejectsErrorPages() {
        #expect(throws: (any Error).self) { try FeedParser.parse("<html>Not found</html>") }
    }

    @Test func parisTimeInWinterAndSummer() {
        #expect(paris("20270105T080000") == paris("20270105T070000Z"))
        #expect(paris("20270705T080000") == paris("20270705T060000Z"))
        #expect(FeedParser.date("nonsense") == nil)
    }
}

@Suite struct TimeTests {
    let now = paris("20261223T171800")

    @Test func weeksStartOnMonday() {
        #expect(ParisTime.monday(of: now) == paris("20261221"))
        #expect(ParisTime.monday(of: paris("20261227T230000")) == paris("20261221"))
        #expect(ParisTime.monday(of: paris("20261221T000000")) == paris("20261221"))
    }

    @Test func countdowns() {
        #expect(ParisTime.countdown(to: paris("20270105T080000"), now: now) == "in 13 days")
        #expect(ParisTime.countdown(to: paris("20261224T000500"), now: now) == "tomorrow")
        #expect(ParisTime.countdown(to: paris("20261223T192800"), now: now) == "in 2 h 10 min")
        #expect(ParisTime.countdown(to: now.addingTimeInterval(30), now: now) == "in 1 min")
        #expect(ParisTime.countdown(to: now, now: now) == "now")
    }

    @Test func labels() {
        #expect(ParisTime.relativeDay(now, now: now) == "Today")
        #expect(ParisTime.relativeDay(paris("20270105"), now: now) == "Tue 5 Jan")
        #expect(ParisTime.month(now) == "December 2026")
        #expect(ParisTime.day(fromKey: ParisTime.dayKey(now)) == paris("20261223"))
    }
}

@Suite struct TimetableTests {
    @Test func hiddenCoursesStayListedButNotShown() {
        let t = Timetable(all: [session("1", "20270105T080000", "20270105T090000", key: "CAD1"),
                                session("2", "20270105T100000", "20270105T110000", key: "NUMS")],
                          hiddenCourses: ["CAD1"])
        #expect(t.sessions.map(\.id) == ["2"])
        #expect(t.courses.map(\.id) == ["CAD1", "NUMS"])
    }

    @Test func focusMovesFromCurrentToNext() {
        let t = Timetable(all: [session("1", "20270105T080000", "20270105T093000"),
                                session("2", "20270106T100000", "20270106T110000")])
        #expect(t.focus(at: paris("20270105T080000"))?.id == "1")
        #expect(t.focus(at: paris("20270105T093000"))?.id == "2")
        #expect(t.focusDay(at: paris("20270105T093000")) == paris("20270106"))
        #expect(t.focus(at: paris("20270107")) == nil)
    }

    @Test func overlapsShareWidthOnlyWhereTheyOverlap() {
        let placed = Timetable.place([
            session("a", "20270105T080000", "20270105T100000"), session("b", "20270105T090000", "20270105T110000"),
            session("c", "20270105T100000", "20270105T120000"), session("d", "20270105T140000", "20270105T150000"),
        ])
        #expect(placed.map(\.lane) == [0, 1, 0, 0])
        #expect(placed.map(\.laneCount) == [2, 2, 2, 1])
    }

    @Test func weekendsShowOnlyWhenUsed() {
        let monday = paris("20270104")
        #expect(Timetable(all: []).weekDays(from: monday).count == 5)
        #expect(Timetable(all: [session("s", "20270109T080000", "20270109T090000")]).weekDays(from: monday).count == 6)
    }

    @Test func hoursStretch() {
        let t = Timetable(all: [])
        #expect(t.hourRange(for: []) == 8...18)
        #expect(t.hourRange(for: [session("s", "20270109T073000", "20270109T191500")]) == 7...20)
    }

    @Test func searchIgnoresAccentsAndOrder() throws {
        let t = Timetable(all: try FeedParser.parse(feed))
        #expect(t.search("marquez MECH").map(\.id) == ["2"])
        #expect(t.search("  ").isEmpty)
        #expect(t.search("zebra").isEmpty)
    }

    @Test func widgetChangesAtBoundaries() {
        let t = Timetable(all: [session("1", "20270105T080000", "20270105T093000")])
        #expect(t.changeDates(from: paris("20270104T220000"), hours: 24) == [
            paris("20270104T220000"), paris("20270105T000000"), paris("20270105T070000"),
            paris("20270105T080000"), paris("20270105T093000"),
        ])
    }

    @Test func sampleFillsEveryWidget() {
        let now = paris("20270106T120000")
        let t = SampleData.timetable(now: now)
        #expect(t.next(after: now) != nil)
        #expect(!t.upcomingExams(at: now).isEmpty)
    }
}

@Suite struct StoreTests {
    @Test func keepsFinishedClassesAndDropsCancelledOnes() {
        let old = Snapshot(sessions: [session("past", "20270104T080000", "20270104T090000"),
                                      session("cancelled", "20270108T080000", "20270108T090000")])
        let merged = old.merging([session("new", "20270107T080000", "20270107T090000")], at: paris("20270105T120000"))
        #expect(merged.sessions.map(\.id) == ["past", "new"])
    }

    @Test func roundTrip() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = TimetableStore(folder: folder)
        #expect(store.loadSnapshot() == Snapshot())
        #expect(store.loadHiddenCourses() == Course.hiddenByDefault)

        let snapshot = Snapshot(sessions: try FeedParser.parse(feed), fetchedAt: paris("20270101"))
        try store.save(snapshot)
        try store.save(hiddenCourses: [])
        #expect(store.loadSnapshot() == snapshot)
        #expect(store.loadHiddenCourses().isEmpty)
    }

    @Test func appGroupNames() {
        #expect(AppGroup.derived(fromBundleID: "XTL-AB12.com.iishutdown.timetable") == "group.XTL-AB12.com.iishutdown.timetable")
        #expect(AppGroup.derived(fromBundleID: "XTL-AB12.com.iishutdown.timetable.TimetableWidget")
            == "group.XTL-AB12.com.iishutdown.timetable")
        let profile = Data([0x30, 0xff]) + Data("""
            <?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>Entitlements</key><dict>\
            <key>com.apple.security.application-groups</key><array><string>group.XTL-1.com.iishutdown.timetable</string></array>\
            </dict></dict></plist>
            """.utf8) + Data([0x00, 0x01])
        #expect(AppGroup.groups(inProfile: profile) == ["group.XTL-1.com.iishutdown.timetable"])
    }

    @Test func links() {
        for link in [DeepLink.today, .exams, .day(paris("20270105")), .session("142325235")] {
            #expect(DeepLink(link.url) == link)
        }
        #expect(DeepLink(URL(string: "https://example.com/today")!) == nil)
    }
}
