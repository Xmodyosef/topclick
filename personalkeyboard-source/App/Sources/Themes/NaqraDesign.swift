import SwiftUI
import Translation
import UIKit
import AudioToolbox

// MARK: - Visual system: Obsidian glass (matches keyboard theme «زجاج ليلي»)

enum NaqraColors {
    static let accent = Color(red: 0.839, green: 0.698, blue: 0.369)          // #D6B25E gold
    static let accentLight = Color(red: 0.918, green: 0.851, blue: 0.659)     // #EAD9A8
    static let background = Color(red: 0.039, green: 0.051, blue: 0.075)      // #0A0D13
    static let backgroundEnd = Color(red: 0.082, green: 0.106, blue: 0.157)   // #151B28
    static let surface = Color(red: 0.090, green: 0.114, blue: 0.165)         // #171D2A
    static let surfaceRaised = Color(red: 0.145, green: 0.175, blue: 0.255)
    static let keyTop = Color(red: 0.169, green: 0.200, blue: 0.278)
    static let keyBottom = Color(red: 0.114, green: 0.141, blue: 0.204)
    static let textPrimary = Color(red: 0.957, green: 0.945, blue: 0.918)
    static let textSecondary = Color(red: 0.655, green: 0.678, blue: 0.729)
    static let border = Color.white.opacity(0.14)
    static var goldGradient: LinearGradient {
        LinearGradient(colors: [accentLight, accent], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var glassBorder: LinearGradient {
        LinearGradient(colors: [Color.white.opacity(0.28), Color.white.opacity(0.05)],
                       startPoint: .top, endPoint: .bottom)
    }
    static var keyGradient: LinearGradient {
        LinearGradient(colors: [keyTop, keyBottom], startPoint: .top, endPoint: .bottom)
    }
}

enum NaqraSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 14
    static let lg: CGFloat = 20
    static let xl: CGFloat = 28
}

enum NaqraRadius {
    static let key: CGFloat = 10
    static let card: CGFloat = 22
    static let button: CGFloat = 14
}

struct NaqraBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [NaqraColors.background, NaqraColors.backgroundEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            // Soft gold glow crowning the screen — the obsidian signature.
            RadialGradient(
                colors: [NaqraColors.accent.opacity(0.16), .clear],
                center: UnitPoint(x: 0.5, y: -0.05),
                startRadius: 0,
                endRadius: 420
            )
            RadialGradient(
                colors: [NaqraColors.surfaceRaised.opacity(0.35), .clear],
                center: UnitPoint(x: 0.9, y: 1.05),
                startRadius: 0,
                endRadius: 380
            )
        }
        .ignoresSafeArea()
    }
}

/// Screen title in gold gradient with a fine rule beneath.
struct NaqraScreenHeader: View {
    let title: String
    let subtitle: String
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize: CGFloat = 27
    @ScaledMetric(relativeTo: .subheadline) private var subtitleSize: CGFloat = 13
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: titleSize, weight: .bold, design: .rounded))
                .tracking(-0.5) // large display text: negative tracking (§15)
                .foregroundStyle(NaqraColors.goldGradient)
            Text(subtitle)
                .font(.system(size: subtitleSize))
                .tracking(0.2) // small text: slight positive tracking (§15)
                .foregroundStyle(NaqraColors.textSecondary)
            LinearGradient(colors: [NaqraColors.accent.opacity(0.7), .clear],
                           startPoint: .leading, endPoint: .trailing)
                .frame(height: 1)
                .padding(.top, 2)
        }
    }
}

struct SettingsCard<Content: View>: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @ScaledMetric(relativeTo: .headline) private var titleSize: CGFloat = 16
    let title: String
    var subtitle: String? = nil
    @ViewBuilder let content: Content

    init(title: String, subtitle: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NaqraSpacing.md) {
            HStack(alignment: .top, spacing: 8) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(NaqraColors.goldGradient)
                    .frame(width: 3, height: 30)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: titleSize, weight: .semibold, design: .rounded))
                        .tracking(-0.2)
                        .foregroundStyle(NaqraColors.textPrimary)
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundStyle(NaqraColors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            content
        }
        .padding(NaqraSpacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: NaqraRadius.card, style: .continuous)
                .fill(reduceTransparency ? AnyShapeStyle(NaqraColors.surface) : AnyShapeStyle(.ultraThinMaterial))
                .overlay {
                    RoundedRectangle(cornerRadius: NaqraRadius.card, style: .continuous)
                        .fill(LinearGradient(
                            colors: [Color.white.opacity(0.07), Color.white.opacity(0.01)],
                            startPoint: .top, endPoint: .bottom))
                }
        }
        .overlay {
            RoundedRectangle(cornerRadius: NaqraRadius.card, style: .continuous)
                .stroke(NaqraColors.glassBorder, lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.45), radius: 18, x: 0, y: 10)
    }
}

/// Press feedback on touch-down with an interruptible spring
/// (Apple fluid-interface principles; respects Reduce Motion).
struct NaqraPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 1), // tap: critically damped, no bounce
                       value: configuration.isPressed)
    }
}

/// Gold pill badge («جديد» and friends).
struct NaqraBadge: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .foregroundStyle(NaqraColors.background)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(NaqraColors.goldGradient, in: Capsule())
    }
}
