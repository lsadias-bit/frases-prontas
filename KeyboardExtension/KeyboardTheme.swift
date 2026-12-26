import UIKit

/// Paleta adaptativa (claro/escuro) da extensão de teclado, combinando com o app principal.
enum KeyboardTheme {
    static func background(for trait: UITraitCollection) -> UIColor {
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.055, green: 0.078, blue: 0.073, alpha: 1.0)
            : UIColor(red: 0.84, green: 0.87, blue: 0.86, alpha: 1.0)
    }

    static func barBackground(for trait: UITraitCollection) -> UIColor {
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.085, green: 0.125, blue: 0.116, alpha: 1.0)
            : UIColor(red: 0.945, green: 0.962, blue: 0.953, alpha: 1.0)
    }

    static func keyBackground(for trait: UITraitCollection) -> UIColor {
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.18, green: 0.22, blue: 0.21, alpha: 1.0)
            : UIColor(red: 1.00, green: 1.00, blue: 1.00, alpha: 1.0)
    }

    static func specialKeyBackground(for trait: UITraitCollection) -> UIColor {
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.11, green: 0.15, blue: 0.14, alpha: 1.0)
            : UIColor(red: 0.72, green: 0.77, blue: 0.75, alpha: 1.0)
    }

    static func keyPressedBackground(for trait: UITraitCollection) -> UIColor {
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.28, green: 0.36, blue: 0.34, alpha: 1.0)
            : UIColor(red: 0.89, green: 0.93, blue: 0.91, alpha: 1.0)
    }

    static func keyText(for trait: UITraitCollection) -> UIColor {
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.95, green: 0.98, blue: 0.97, alpha: 1.0)
            : UIColor(red: 0.08, green: 0.11, blue: 0.10, alpha: 1.0)
    }

    static func secondaryText(for trait: UITraitCollection) -> UIColor {
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.62, green: 0.72, blue: 0.69, alpha: 1.0)
            : UIColor(red: 0.33, green: 0.41, blue: 0.38, alpha: 1.0)
    }

    static func accent(for trait: UITraitCollection) -> UIColor {
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.15, green: 0.79, blue: 0.49, alpha: 1.0)
            : UIColor(red: 0.06, green: 0.52, blue: 0.32, alpha: 1.0)
    }

    static func accentText(for trait: UITraitCollection) -> UIColor {
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.04, green: 0.11, blue: 0.08, alpha: 1.0)
            : UIColor.white
    }

    static func border(for trait: UITraitCollection) -> UIColor {
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.18, green: 0.25, blue: 0.23, alpha: 1.0)
            : UIColor(red: 0.76, green: 0.81, blue: 0.79, alpha: 1.0)
    }

    static func actionButtonBackground(for trait: UITraitCollection) -> UIColor {
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.14, green: 0.20, blue: 0.19, alpha: 1.0)
            : UIColor(red: 0.87, green: 0.91, blue: 0.89, alpha: 1.0)
    }
}
