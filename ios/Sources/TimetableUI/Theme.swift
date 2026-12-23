import SwiftUI
import TimetableCore
import UIKit

public extension Color {
    /// ENSAM bordeaux. Lighter in dark mode so it stays readable as text.
    static let bordeaux = Color(light: UIColor(hue: 342, saturation: 0.73, lightness: 0.31),
                                dark: UIColor(hue: 344, saturation: 0.85, lightness: 0.70))
    /// The "now" line and running classes.
    static let nowLine = Color(light: UIColor(hue: 349, saturation: 0.90, lightness: 0.48),
                               dark: UIColor(hue: 349, saturation: 1.0, lightness: 0.64))

    /// The deep gradient behind the next class, the same in light and dark.
    static let bandTop = Color(uiColor: UIColor(hue: 342, saturation: 0.73, lightness: 0.31))
    static let bandBottom = Color(uiColor: UIColor(hue: 342, saturation: 0.76, lightness: 0.18))

    init(light: UIColor, dark: UIColor) {
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

public extension LinearGradient {
    static let band = LinearGradient(colors: [.bandTop, .bandBottom], startPoint: .topLeading, endPoint: .bottomTrailing)
}

extension UIColor {
    /// Hue in degrees, like the website's colours.
    convenience init(hue: Double, saturation: Double, lightness: Double) {
        let brightness = lightness + saturation * min(lightness, 1 - lightness)
        self.init(
            hue: hue / 360,
            saturation: brightness == 0 ? 0 : 2 * (1 - lightness / brightness),
            brightness: brightness, alpha: 1)
    }
}

/// The three colours that identify a course.
public struct CoursePalette {
    public let fill: Color
    public let text: Color
    public let accent: Color

    public init(_ courseKey: String) {
        let hue = Course.hue(for: courseKey)
        fill = Color(light: UIColor(hue: hue, saturation: 0.85, lightness: 0.93),
                     dark: UIColor(hue: hue, saturation: 0.35, lightness: 0.20))
        text = Color(light: UIColor(hue: hue, saturation: 0.70, lightness: 0.22),
                     dark: UIColor(hue: hue, saturation: 0.80, lightness: 0.86))
        accent = Color(light: UIColor(hue: hue, saturation: 0.60, lightness: 0.45),
                       dark: UIColor(hue: hue, saturation: 0.60, lightness: 0.60))
    }
}

public extension Session {
    var palette: CoursePalette { CoursePalette(courseKey) }

    func accessibilityText(now: Date) -> String {
        var parts = [isExam ? "Exam: \(courseName)" : courseName]
        parts.append("\(ParisTime.relativeDay(start, now: now)), \(ParisTime.time(start)) to \(ParisTime.time(end))")
        parts.append(roomOrPlaceholder)
        if isRunning(at: now) { parts.append("happening now") }
        return parts.joined(separator: ", ")
    }
}

/// Diagonal lines, as on an engineering drawing. Marks exams without relying on colour.
public struct Hatch: Shape {
    var spacing: CGFloat

    public init(spacing: CGFloat = 8) { self.spacing = spacing }

    public func path(in rect: CGRect) -> Path {
        var path = Path()
        var x = rect.minX - rect.height
        while x < rect.maxX {
            path.move(to: CGPoint(x: x, y: rect.maxY))
            path.addLine(to: CGPoint(x: x + rect.height, y: rect.minY))
            x += spacing
        }
        return path
    }
}

public struct ExamBadge: View {
    let color: Color
    public init(color: Color) { self.color = color }

    public var body: some View {
        Text("Exam")
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 6)
            .padding(.vertical, 1)
            .overlay(Capsule().strokeBorder(color, lineWidth: 1))
            .foregroundStyle(color)
    }
}
