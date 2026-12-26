import SwiftUI
import UIKit

/// Paleta elegante escura com destaque verde esmeralda e adaptação completa ao modo claro/escuro.
public enum AppTheme {
    private static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        })
    }

    public static let background = adaptive(
        light: UIColor(red: 0.955, green: 0.968, blue: 0.960, alpha: 1.0),
        dark: UIColor(red: 0.043, green: 0.067, blue: 0.063, alpha: 1.0)
    )

    public static let surface = adaptive(
        light: UIColor(red: 1.00, green: 1.00, blue: 1.00, alpha: 1.0),
        dark: UIColor(red: 0.082, green: 0.118, blue: 0.110, alpha: 1.0)
    )

    public static let surfaceElevated = adaptive(
        light: UIColor(red: 0.92, green: 0.945, blue: 0.933, alpha: 1.0),
        dark: UIColor(red: 0.118, green: 0.165, blue: 0.153, alpha: 1.0)
    )

    public static let border = adaptive(
        light: UIColor(red: 0.84, green: 0.88, blue: 0.86, alpha: 1.0),
        dark: UIColor(red: 0.17, green: 0.24, blue: 0.22, alpha: 1.0)
    )

    public static let primaryText = adaptive(
        light: UIColor(red: 0.06, green: 0.10, blue: 0.09, alpha: 1.0),
        dark: UIColor(red: 0.94, green: 0.97, blue: 0.96, alpha: 1.0)
    )

    public static let secondaryText = adaptive(
        light: UIColor(red: 0.34, green: 0.42, blue: 0.39, alpha: 1.0),
        dark: UIColor(red: 0.62, green: 0.72, blue: 0.69, alpha: 1.0)
    )

    public static let accent = adaptive(
        light: UIColor(red: 0.06, green: 0.52, blue: 0.32, alpha: 1.0),
        dark: UIColor(red: 0.15, green: 0.79, blue: 0.49, alpha: 1.0)
    )

    public static let accentSoft = adaptive(
        light: UIColor(red: 0.06, green: 0.52, blue: 0.32, alpha: 0.12),
        dark: UIColor(red: 0.15, green: 0.79, blue: 0.49, alpha: 0.16)
    )

    public static let warning = adaptive(
        light: UIColor(red: 0.80, green: 0.47, blue: 0.04, alpha: 1.0),
        dark: UIColor(red: 0.98, green: 0.72, blue: 0.22, alpha: 1.0)
    )

    public static let danger = adaptive(
        light: UIColor(red: 0.82, green: 0.22, blue: 0.24, alpha: 1.0),
        dark: UIColor(red: 0.97, green: 0.42, blue: 0.42, alpha: 1.0)
    )

    public static func masteryColor(_ level: MasteryLevel) -> Color {
        switch level {
        case .nova: return secondaryText
        case .travando: return danger
        case .saindo: return warning
        case .automatica: return accent
        }
    }

    public static let cornerRadius: CGFloat = 20
}

public struct SurfaceCardModifier: ViewModifier {
    public var padding: CGFloat = 18

    public func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadius, style: .continuous)
                    .fill(AppTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadius, style: .continuous)
                    .strokeBorder(AppTheme.border, lineWidth: 1)
            )
    }
}

public extension View {
    func surfaceCard(padding: CGFloat = 18) -> some View {
        modifier(SurfaceCardModifier(padding: padding))
    }
}
