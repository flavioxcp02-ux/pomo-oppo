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
/// A setting with `<` `>` buttons and a pixel bar you can click or drag. Values snap to `step`.
struct PixelStepper: View {
    let label: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    let step: Int
    let format: (Int) -> String
    @Environment(\.theme) private var theme
    @State private var dragging = false

    init(_ label: String, value: Binding<Int>, range: ClosedRange<Int>, step: Int = 1, format: @escaping (Int) -> String) {
        self.label = label
        _value = value
        self.range = range
        self.step = step
        self.format = format
    }

    private func set(_ v: Int) {
        let snapped = range.lowerBound + Int((Double(v - range.lowerBound) / Double(step)).rounded()) * step
        let clamped = min(range.upperBound, max(range.lowerBound, snapped))
        if clamped != value { value = clamped }
    }

    private var fraction: Double {
        Double(value - range.lowerBound) / Double(max(range.upperBound - range.lowerBound, 1))
    }

    var body: some View {
        VStack(spacing: 5) {
            HStack(spacing: 0) {
                PixelText(label, scale: 1.5)
                Spacer(minLength: 4)
                Button { set(value - step) } label: { PixelText("<", scale: 1.5) }
                    .buttonStyle(PixelLinkStyle(dimmed: true))
                    .accessibilityLabel("Decrease \(label)")
                PixelText(format(value), scale: 1.5).frame(width: 62)
                Button { set(value + step) } label: { PixelText(">", scale: 1.5) }
                    .buttonStyle(PixelLinkStyle(dimmed: true))
                    .accessibilityLabel("Increase \(label)")
            }
            GeometryReader { geo in
                let knob: CGFloat = 6
                let x = ((geo.size.width - knob) * fraction / 2).rounded(.down) * 2
                ZStack(alignment: .leading) {
                    Rectangle().fill(theme.color(.mid)).frame(height: 2)
                    Rectangle().fill(theme.color(.ink)).frame(width: x + knob / 2, height: 2)
                    Rectangle().fill(theme.color(.ink))
                        .frame(width: knob, height: dragging ? 10 : 8)
                        .offset(x: x)
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { g in
                        dragging = true
                        let f = min(1, max(0, (g.location.x - knob / 2) / max(geo.size.width - knob, 1)))
                        set(range.lowerBound + Int((Double(range.upperBound - range.lowerBound) * f).rounded()))
                    }
                    .onEnded { _ in
                        dragging = false
                        Chiptune.shared.play(.click)
                    })
            }
            .frame(height: 12)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(format(value))
        .accessibilityAdjustableAction { dir in
            switch dir {
            case .increment: set(value + step)
            case .decrement: set(value - step)
            @unknown default: break
            }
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
