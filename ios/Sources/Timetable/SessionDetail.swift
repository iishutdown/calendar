import SwiftUI
import TimetableCore
import TimetableUI

struct SessionDetail: View {
    let session: Session
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let now = Date.now
        let others = model.timetable.sessions
            .filter { $0.courseKey == session.courseKey && $0.start > max(now, session.start) }
            .prefix(4)

        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(session.kind.label, systemImage: session.isExam ? "graduationcap.fill" : "book.fill")
                            .font(.subheadline.weight(.semibold))
                        Text(session.courseName).font(.title2.bold())
                    }
                    .foregroundStyle(session.palette.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
                    .listRowBackground(headerBackground)
                }

                Section {
                    fact("When", systemImage: "clock",
                         "\(ParisTime.longDate(session.start))\n\(session.timeRange) (\(ParisTime.duration(minutes: session.minutes)))")
                    fact("Room", systemImage: "mappin.and.ellipse", session.roomOrPlaceholder)
                    if !session.teachers.isEmpty {
                        fact(session.teachers.count == 1 ? "Teacher" : "Teachers", systemImage: "person",
                             session.teachers.joined(separator: "\n"))
                    }
                    if !session.note.isEmpty { fact("Note", systemImage: "text.alignleft", session.note) }
                }

                if !others.isEmpty {
                    Section("Later in This Course") {
                        ForEach(others) { other in
                            LabeledContent {
                                Text(other.timeRange).monospacedDigit()
                            } label: {
                                Text(ParisTime.shortDate(other.start))
                                if other.isExam { Text("Exam") }
                            }
                        }
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark", role: .close) { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) { ShareLink(item: shareText) }
            }
        }
        .tint(.bordeaux)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var headerBackground: some View {
        session.palette.fill.overlay {
            if session.isExam {
                Hatch(spacing: 14).stroke(session.palette.accent.opacity(0.14), lineWidth: 5)
            }
        }
    }

    private func fact(_ title: String, systemImage: String, _ value: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline).foregroundStyle(.secondary)
                Text(value).textSelection(.enabled)
            }
        } icon: {
            Image(systemName: systemImage).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var shareText: String {
        "\(session.isExam ? "Exam: " : "")\(session.courseName)\n"
            + "\(ParisTime.longDate(session.start)), \(session.timeRange)\n\(session.roomOrPlaceholder)"
    }
}
