import SwiftUI

/// A rectangle with its four corner pixels knocked out.
struct NotchedRect: Shape {
    var notch: CGFloat = 2

    func path(in r: CGRect) -> Path {
        let n = notch
        var p = Path()
        p.addLines([
            CGPoint(x: r.minX + n, y: r.minY), CGPoint(x: r.maxX - n, y: r.minY),
            CGPoint(x: r.maxX - n, y: r.minY + n), CGPoint(x: r.maxX, y: r.minY + n),
            CGPoint(x: r.maxX, y: r.maxY - n), CGPoint(x: r.maxX - n, y: r.maxY - n),
            CGPoint(x: r.maxX - n, y: r.maxY), CGPoint(x: r.minX + n, y: r.maxY),
            CGPoint(x: r.minX + n, y: r.maxY - n), CGPoint(x: r.minX, y: r.maxY - n),
            CGPoint(x: r.minX, y: r.minY + n), CGPoint(x: r.minX + n, y: r.minY + n),
        ])
        p.closeSubpath()
        return p
    }
}

/// The one filled button (START / PAUSE and drama dismissals).
struct PixelPrimaryStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { StyledBody(configuration: configuration) }

    private struct StyledBody: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.theme) private var theme

        var body: some View {
            configuration.label
                .environment(\.pixelTextColor, theme.onMid)
                .padding(.horizontal, 18)
                .padding(.vertical, 8)
                .background(NotchedRect().fill(theme.primaryFill))
                .offset(y: configuration.isPressed ? 1 : 0)
                .contentShape(Rectangle())
        }
    }
}

/// Plain pixel text that dims while pressed, with a tiny click.
struct PixelLinkStyle: ButtonStyle {
    var dimmed = false

    func makeBody(configuration: Configuration) -> some View { StyledBody(configuration: configuration, dimmed: dimmed) }

    private struct StyledBody: View {
        let configuration: ButtonStyleConfiguration
        let dimmed: Bool
        @Environment(\.theme) private var theme
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .environment(\.pixelTextColor, configuration.isPressed || dimmed || !isEnabled ? theme.textColor(.mid) : nil)
                .padding(4)
                .contentShape(Rectangle())
                .onChange(of: configuration.isPressed) { down in
                    if down { Chiptune.shared.play(.click) }
                }
        }
    }
}

struct PixelCheckbox: View {
    let label: String
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack(spacing: 8) {
                PixelView(buffer: isOn ? Sprites.checkOn : Sprites.checkOff, scale: 2)
                PixelText(label, scale: 1.5)
                Spacer(minLength: 0)
            }
        }
        .buttonStyle(PixelLinkStyle())
        .accessibilityValue(isOn ? "on" : "off")
    }
}

/// "LABEL      < VALUE >"
struct PixelStepper: View {
    let label: String
    let value: String
    let decrement: () -> Void
    let increment: () -> Void

    init(_ label: String, value: Binding<Int>, range: ClosedRange<Int>, step: Int = 1, format: @escaping (Int) -> String) {
        self.label = label
        self.value = format(value.wrappedValue)
        decrement = { value.wrappedValue = max(range.lowerBound, value.wrappedValue - step) }
        increment = { value.wrappedValue = min(range.upperBound, value.wrappedValue + step) }
    }

    var body: some View {
        HStack(spacing: 0) {
            PixelText(label, scale: 1.5)
            Spacer(minLength: 4)
            Button(action: decrement) { PixelText("<", scale: 1.5) }
                .buttonStyle(PixelLinkStyle(dimmed: true))
                .accessibilityLabel(tr("set.decrease", ["label": label]))
            PixelText(value, scale: 1.5).frame(width: 86)  // as wide as LANGUAGE and PALETTE, so the arrows line up
            Button(action: increment) { PixelText(">", scale: 1.5) }
                .buttonStyle(PixelLinkStyle(dimmed: true))
                .accessibilityLabel(tr("set.increase", ["label": label]))
        }
    }
}

/// A thin line that fills up.
struct PixelProgress: View {
    let value: Double
    @Environment(\.theme) private var theme

    var body: some View {
        GeometryReader { geo in
            let w = (geo.size.width * min(max(value, 0), 1) / 2).rounded(.down) * 2
            ZStack(alignment: .leading) {
                Rectangle().fill(theme.color(.mid)).frame(height: 2)
                Rectangle().fill(theme.color(.ink)).frame(width: w, height: 4)
            }
            .frame(height: 4)
        }
        .frame(height: 4)
        .accessibilityElement()
        .accessibilityValue("\(Int(value * 100)) percent")
    }
}

/// Resolves the palette from the user's setting and the system appearance.
struct ThemedRoot<Content: View>: View {
    @ObservedObject var engine: TimerEngine
    @ViewBuilder var content: Content
    @Environment(\.colorScheme) private var scheme

    var theme: Theme {
        Theme.all.first { $0.id == engine.paletteID } ?? (scheme == .dark ? .dark : .light)
    }

    var body: some View {
        content
            .environment(\.theme, theme)
            .background(theme.color(.paper))
    }
}
