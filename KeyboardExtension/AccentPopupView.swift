import UIKit

/// Barra flutuante de seleção de acentos do português exibida no toque longo das vogais/c/n.
final class AccentPopupView: UIView {
    private let stackView = UIStackView()
    var onSelect: ((String) -> Void)?

    init(options: [String], trait: UITraitCollection) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = KeyboardTheme.barBackground(for: trait)
        layer.cornerRadius = 10
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        layer.borderColor = KeyboardTheme.accent(for: trait).cgColor
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.28
        layer.shadowOffset = CGSize(width: 0, height: 3)
        layer.shadowRadius = 6

        stackView.axis = .horizontal
        stackView.spacing = 4
        stackView.distribution = .fillEqually
        stackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stackView)

        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4),
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 5),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -5)
        ])

        for char in options {
            let button = UIButton(type: .system)
            button.setTitle(char, for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 21, weight: .medium)
            button.setTitleColor(KeyboardTheme.keyText(for: trait), for: .normal)
            button.backgroundColor = KeyboardTheme.keyBackground(for: trait)
            button.layer.cornerRadius = 6
            button.widthAnchor.constraint(greaterThanOrEqualToConstant: 36).isActive = true
            button.heightAnchor.constraint(equalToConstant: 38).isActive = true
            button.addAction(UIAction { [weak self] _ in
                self?.onSelect?(char)
            }, for: .touchUpInside)
            stackView.addArrangedSubview(button)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) não suportado")
    }
}
