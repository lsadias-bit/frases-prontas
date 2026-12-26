import UIKit

/// Barra fixa acima das teclas que exibe a frase em inglês em tempo real e os 4 botões principais:
/// "Usar inglês", "Ouvir", "Salvar" e "Limpar".
final class TranslationBarView: UIView {
    var onUseEnglish: (() -> Void)?
    var onSpeak: (() -> Void)?
    var onSave: (() -> Void)?
    var onClear: (() -> Void)?

    private let englishLabel = UILabel()
    private let badgeLabel = UILabel()
    private let activityIndicator = UIActivityIndicatorView(style: .medium)
    private let feedbackLabel = UILabel()

    private let useButton = UIButton(type: .system)
    private let speakButton = UIButton(type: .system)
    private let saveButton = UIButton(type: .system)
    private let clearButton = UIButton(type: .system)
    private let divider = UIView()

    private var currentEnglish: String = ""
    private var feedbackWorkItem: DispatchWorkItem?

    override init(frame: CGRect) {
        super.init(frame: frame)
        translatesAutoresizingMaskIntoConstraints = false
        setupViews()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) não suportado")
    }

    private func setupViews() {
        englishLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        englishLabel.numberOfLines = 1
        englishLabel.lineBreakMode = .byTruncatingHead
        englishLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        badgeLabel.font = .systemFont(ofSize: 10, weight: .bold)
        badgeLabel.textAlignment = .center
        badgeLabel.layer.cornerRadius = 6
        badgeLabel.layer.masksToBounds = true
        badgeLabel.setContentHuggingPriority(.required, for: .horizontal)
        badgeLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        activityIndicator.hidesWhenStopped = true
        activityIndicator.transform = CGAffineTransform(scaleX: 0.72, y: 0.72)

        feedbackLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        feedbackLabel.isHidden = true
        feedbackLabel.setContentHuggingPriority(.required, for: .horizontal)

        let topRow = UIStackView(arrangedSubviews: [englishLabel, activityIndicator, feedbackLabel, badgeLabel])
        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.spacing = 6
        topRow.translatesAutoresizingMaskIntoConstraints = false

        configureActionButton(useButton, title: "Usar inglês", systemImage: "arrow.left.arrow.right", isPrimary: true)
        configureActionButton(speakButton, title: "Ouvir", systemImage: "speaker.wave.2.fill", isPrimary: false)
        configureActionButton(saveButton, title: "Salvar", systemImage: "bookmark.fill", isPrimary: false)
        configureActionButton(clearButton, title: "Limpar", systemImage: "xmark", isPrimary: false)

        useButton.addAction(UIAction { [weak self] _ in self?.onUseEnglish?() }, for: .touchUpInside)
        speakButton.addAction(UIAction { [weak self] _ in self?.onSpeak?() }, for: .touchUpInside)
        saveButton.addAction(UIAction { [weak self] _ in self?.onSave?() }, for: .touchUpInside)
        clearButton.addAction(UIAction { [weak self] _ in self?.onClear?() }, for: .touchUpInside)

        let actionRow = UIStackView(arrangedSubviews: [useButton, speakButton, saveButton, clearButton])
        actionRow.axis = .horizontal
        actionRow.distribution = .fillProportionally
        actionRow.spacing = 6
        actionRow.translatesAutoresizingMaskIntoConstraints = false

        divider.translatesAutoresizingMaskIntoConstraints = false

        addSubview(topRow)
        addSubview(actionRow)
        addSubview(divider)

        NSLayoutConstraint.activate([
            topRow.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            topRow.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            topRow.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            topRow.heightAnchor.constraint(equalToConstant: 24),

            actionRow.topAnchor.constraint(equalTo: topRow.bottomAnchor, constant: 5),
            actionRow.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            actionRow.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            actionRow.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -6),
            actionRow.heightAnchor.constraint(equalToConstant: 30),

            useButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 104),
            badgeLabel.heightAnchor.constraint(equalToConstant: 18),

            divider.leadingAnchor.constraint(equalTo: leadingAnchor),
            divider.trailingAnchor.constraint(equalTo: trailingAnchor),
            divider.bottomAnchor.constraint(equalTo: bottomAnchor),
            divider.heightAnchor.constraint(equalToConstant: 0.5)
        ])

        setEmptyState()
        updateButtonsEnabled(false)
    }

    private func configureActionButton(_ button: UIButton, title: String, systemImage: String, isPrimary: Bool) {
        var config = UIButton.Configuration.plain()
        config.title = title
        config.image = UIImage(systemName: systemImage, withConfiguration: UIImage.SymbolConfiguration(pointSize: 10.5, weight: .bold))
        config.imagePadding = 4
        config.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 6, bottom: 4, trailing: 6)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 11.5, weight: isPrimary ? .bold : .semibold)
            return outgoing
        }
        button.configuration = config
        button.layer.cornerRadius = 8
        button.layer.cornerCurve = .continuous
        button.clipsToBounds = true
    }

    func applyTheme(_ trait: UITraitCollection) {
        backgroundColor = KeyboardTheme.barBackground(for: trait)
        divider.backgroundColor = KeyboardTheme.border(for: trait)
        activityIndicator.color = KeyboardTheme.accent(for: trait)
        feedbackLabel.textColor = KeyboardTheme.accent(for: trait)

        if currentEnglish.isEmpty {
            englishLabel.textColor = KeyboardTheme.secondaryText(for: trait)
        } else {
            englishLabel.textColor = KeyboardTheme.accent(for: trait)
        }

        badgeLabel.backgroundColor = KeyboardTheme.accent(for: trait).withAlphaComponent(0.16)
        badgeLabel.textColor = KeyboardTheme.accent(for: trait)

        useButton.backgroundColor = currentEnglish.isEmpty
            ? KeyboardTheme.accent(for: trait).withAlphaComponent(0.35)
            : KeyboardTheme.accent(for: trait)
        useButton.tintColor = KeyboardTheme.accentText(for: trait)

        for btn in [speakButton, saveButton, clearButton] {
            btn.backgroundColor = KeyboardTheme.actionButtonBackground(for: trait)
            btn.tintColor = KeyboardTheme.keyText(for: trait)
        }
    }

    func setEmptyState(hint: String = "Digite em português para ver a frase em inglês") {
        currentEnglish = ""
        activityIndicator.stopAnimating()
        englishLabel.text = hint
        badgeLabel.text = "  PT → EN  "
        updateButtonsEnabled(false)
        applyTheme(traitCollection)
    }

    func setLoading() {
        activityIndicator.startAnimating()
        badgeLabel.text = "  ...  "
    }

    func setResult(_ result: TranslationResult) {
        activityIndicator.stopAnimating()
        if !result.translatedText.isEmpty {
            currentEnglish = result.translatedText
            englishLabel.text = result.translatedText
            badgeLabel.text = "  \(result.engine.badgeText)  "
            updateButtonsEnabled(true)
        } else {
            currentEnglish = ""
            englishLabel.text = result.statusMessage ?? "Sem tradução offline para esta frase"
            badgeLabel.text = "  \(result.engine.badgeText)  "
            updateButtonsEnabled(false)
        }
        applyTheme(traitCollection)
    }

    func showTemporaryFeedback(_ text: String) {
        feedbackWorkItem?.cancel()
        feedbackLabel.text = text
        feedbackLabel.isHidden = false
        badgeLabel.isHidden = true

        let item = DispatchWorkItem { [weak self] in
            self?.feedbackLabel.isHidden = true
            self?.badgeLabel.isHidden = false
        }
        feedbackWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6, execute: item)
    }

    private func updateButtonsEnabled(_ hasTranslation: Bool) {
        useButton.isEnabled = hasTranslation
        speakButton.isEnabled = hasTranslation
        saveButton.isEnabled = hasTranslation
        useButton.alpha = hasTranslation ? 1.0 : 0.65
        speakButton.alpha = hasTranslation ? 1.0 : 0.55
        saveButton.alpha = hasTranslation ? 1.0 : 0.55
    }
}
