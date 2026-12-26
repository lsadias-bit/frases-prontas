import UIKit

/// Botão tátil de tecla com aparência nativa, feedback de toque e suporte a toque longo (acentos).
final class KeyButton: UIButton {
    enum Style {
        case character
        case special
        case primary
    }

    let style: Style
    var keyValue: String?
    var normalBackgroundColor: UIColor = .white
    var pressedBackgroundColor: UIColor = .lightGray

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.06, delay: 0, options: [.allowUserInteraction, .beginFromCurrentState]) {
                self.backgroundColor = self.isHighlighted ? self.pressedBackgroundColor : self.normalBackgroundColor
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.96, y: 0.96) : .identity
            }
        }
    }

    init(style: Style = .character) {
        self.style = style
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        layer.cornerRadius = 6.5
        layer.cornerCurve = .continuous
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.22
        layer.shadowOffset = CGSize(width: 0, height: 1)
        layer.shadowRadius = 0.5
        titleLabel?.adjustsFontSizeToFitWidth = true
        titleLabel?.minimumScaleFactor = 0.72
        isExclusiveTouch = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) não suportado")
    }

    func applyTheme(_ trait: UITraitCollection, isActive: Bool = false) {
        switch style {
        case .character:
            normalBackgroundColor = KeyboardTheme.keyBackground(for: trait)
            pressedBackgroundColor = KeyboardTheme.keyPressedBackground(for: trait)
            setTitleColor(KeyboardTheme.keyText(for: trait), for: .normal)
            tintColor = KeyboardTheme.keyText(for: trait)
        case .special:
            if isActive {
                normalBackgroundColor = KeyboardTheme.accent(for: trait)
                pressedBackgroundColor = KeyboardTheme.accent(for: trait).withAlphaComponent(0.8)
                setTitleColor(KeyboardTheme.accentText(for: trait), for: .normal)
                tintColor = KeyboardTheme.accentText(for: trait)
            } else {
                normalBackgroundColor = KeyboardTheme.specialKeyBackground(for: trait)
                pressedBackgroundColor = KeyboardTheme.keyPressedBackground(for: trait)
                setTitleColor(KeyboardTheme.keyText(for: trait), for: .normal)
                tintColor = KeyboardTheme.keyText(for: trait)
            }
        case .primary:
            normalBackgroundColor = KeyboardTheme.accent(for: trait)
            pressedBackgroundColor = KeyboardTheme.accent(for: trait).withAlphaComponent(0.78)
            setTitleColor(KeyboardTheme.accentText(for: trait), for: .normal)
            tintColor = KeyboardTheme.accentText(for: trait)
        }
        backgroundColor = isHighlighted ? pressedBackgroundColor : normalBackgroundColor
        layer.shadowOpacity = trait.userInterfaceStyle == .dark ? 0.35 : 0.18
    }
}
