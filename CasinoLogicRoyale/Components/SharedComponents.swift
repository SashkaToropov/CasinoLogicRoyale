import SwiftUI

// MARK: - Background
// Dark casino base with the decorative top banner image fading into the background.
struct ScreenBackground: View {
    /// Scattered glowing decorations (shown on Splash & Main Lobby, per Figma).
    var showScatter: Bool = false

    // Scatter positions (center x/y, size) for a 393-wide reference layout.
    private let scatter: [(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat)] = [
        (34, 560, 157, 137),
        (350, 530, 191, 199),
        (43, 130, 144, 150),
        (374, 227, 144, 150),
        (278, 764, 144, 150),
    ]

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                Theme.bg

                if showScatter {
                    ForEach(Array(scatter.enumerated()), id: \.offset) { _, s in
                        Image("bg_star")
                            .resizable()
                            .scaledToFit()
                            .frame(width: s.w, height: s.h)
                            .blur(radius: 5.4)
                            .opacity(0.5)
                            .position(x: s.x, y: s.y)
                    }
                }

                Image("bg_top_banner")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: 220)
                    .clipped()
                    .overlay(
                        LinearGradient(
                            colors: [Theme.bg.opacity(0), Theme.bg],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
                    .offset(y: -60)

                // Neon ambient glow fallback / accent
                RadialGradient(
                    colors: [Theme.blue.opacity(0.18), .clear],
                    center: .top, startRadius: 0, endRadius: 320
                )
                .frame(height: 320)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Circular icon button (back / close)
struct CircleIconButton: View {
    let systemName: String
    var size: CGFloat = 44
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(Theme.textBright)
                .frame(width: size, height: size)
                .background(Circle().fill(Theme.chip.opacity(0.6)))
                .overlay(Circle().stroke(Theme.strokeLight, lineWidth: 1))
        }
    }
}

// MARK: - Mode screen header (back button + trailing chips)
struct ModeHeader<Trailing: View>: View {
    var onBack: () -> Void
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            CircleIconButton(systemName: "chevron.left", action: onBack)
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
    }
}

extension ModeHeader where Trailing == EmptyView {
    init(onBack: @escaping () -> Void) {
        self.init(onBack: onBack, trailing: { EmptyView() })
    }
}

// MARK: - Stat chip (pill)
struct StatChip: View {
    var systemIcon: String? = nil
    var iconColor: Color = Theme.blueLight
    let text: String
    var textColor: Color = Theme.textBright
    var mono: Bool = false

    var body: some View {
        HStack(spacing: 6) {
            if let icon = systemIcon {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(iconColor)
            }
            Text(text)
                .font(mono ? .clrMono(15, .semibold) : .clr(15, .bold))
                .foregroundColor(textColor)
                .fixedSize(horizontal: true, vertical: true)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 24).fill(Theme.chip))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.strokeLight, lineWidth: 1))
    }
}

// MARK: - Difficulty / category badge
struct DifficultyBadge: View {
    let text: String
    var color: Color = Theme.goldBright

    var body: some View {
        Text(text.uppercased())
            .font(.clr(10, .black))
            .tracking(1)
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(color.opacity(0.3), lineWidth: 1))
    }
}

// MARK: - Card container
struct CardContainer<Content: View>: View {
    var padding: CGFloat = 20
    var cornerRadius: CGFloat = 16
    var fill: Color = Theme.card
    var stroke: Color = Theme.stroke
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(RoundedRectangle(cornerRadius: cornerRadius).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius).stroke(stroke, lineWidth: 1))
    }
}

// MARK: - Primary (filled) button
struct PrimaryButton: View {
    let title: String
    var systemIcon: String? = nil
    var enabled: Bool = true
    var fill: Color = Theme.blueBright
    var action: () -> Void

    var body: some View {
        Button(action: { if enabled { action() } }) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.clr(16, .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                if let icon = systemIcon {
                    Image(systemName: icon).font(.system(size: 14, weight: .semibold))
                }
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 12).fill(fill))
            .opacity(enabled ? 1 : 0.5)
        }
        .disabled(!enabled)
    }
}

// MARK: - Secondary (outline) button
struct OutlineButton: View {
    let title: String
    var systemIcon: String? = nil
    var enabled: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: { if enabled { action() } }) {
            HStack(spacing: 6) {
                if let icon = systemIcon {
                    Image(systemName: icon).font(.system(size: 14, weight: .semibold))
                }
                Text(title)
                    .font(.clr(16, .medium))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundColor(Theme.textSoft)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.strokeLight, lineWidth: 1.25))
            .opacity(enabled ? 1 : 0.5)
        }
        .disabled(!enabled)
    }
}

// MARK: - Section label (uppercase, spaced)
struct SectionLabel: View {
    let text: String
    var color: Color = Theme.textDim
    var body: some View {
        Text(text.uppercased())
            .font(.clr(12, .black))
            .tracking(1)
            .foregroundColor(color)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Keyboard dismissal helper
extension View {
    func keyboardDismissible() -> some View {
        self
            .contentShape(Rectangle())
            .simultaneousGesture(
                TapGesture().onEnded {
                    UIApplication.shared.sendAction(
                        #selector(UIResponder.resignFirstResponder),
                        to: nil, from: nil, for: nil
                    )
                }
            )
    }
}
