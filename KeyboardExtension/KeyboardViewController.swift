import UIKit
import SwiftUI
#if canImport(Translation)
import Translation
#endif

/// Extensão de teclado completa (QWERTY português + acentos + números/símbolos + barra de tradução).
///
/// Decisão de acentuação (documentada no README):
/// - Tecla dedicada `ç` na segunda fileira (`a s d f g h j k l ç`), igual ao teclado BR familiar.
/// - Toque longo em `a, e, i, o, u, c, n` abre um popup flutuante com todos os acentos do português.
///
/// Privacidade & estabilidade:
/// - Nunca bloqueia o app hospedeiro: debounce de 0,35s e cancelamento da tarefa anterior.
/// - Funciona com ou sem App Group (`SharedStore` faz fallback defensivo).
/// - Em `iOS 26+`, usa `TranslationSession(installedSource:target:)` direto e offline.
/// - Em `iOS 18–25`, monta uma ponte SwiftUI leve opcional somente se o pacote PT-EN já estiver instalado.
final class KeyboardViewController: UIInputViewController {
    private enum KeyboardMode {
        case letters
        case numbers
        case symbols
    }

    private enum ShiftState {
        case off
        case single
        case locked
    }

    private let translationBar = TranslationBarView()
    private let keysContainer = UIStackView()
    private var heightConstraint: NSLayoutConstraint?

    private var mode: KeyboardMode = .letters
    private var shiftState: ShiftState = .single
    private var allButtons: [KeyButton] = []
    private weak var shiftButton: KeyButton?
    private var accentPopup: AccentPopupView?

    private var debounceWorkItem: DispatchWorkItem?
    private var translationTask: Task<Void, Never>?
    private var backspaceTimer: Timer?
    private var lastSpaceTapDate: Date?
    private var lastShiftTapDate: Date?

    private var lastSourceSentence: String = ""
    private var lastTranslation: TranslationResult?

    /// Cache simples de digitação caso o app host trunque `documentContextBeforeInput`.
    private var fallbackTypedBuffer: String = ""

    // Ponte opcional SwiftUI para iOS 18–25 (somente quando o pacote já está instalado).
    private var bridgeHostController: UIHostingController<AnyView>?
    private var pendingBridgeContinuation: CheckedContinuation<String?, Never>?
    private var bridgeTrigger: ((String) -> Void)?

    private let letterRows: [[String]] = [
        ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
        ["a", "s", "d", "f", "g", "h", "j", "k", "l", "ç"],
        ["z", "x", "c", "v", "b", "n", "m"]
    ]

    private let numberRows: [[String]] = [
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
        ["-", "/", ":", ";", "(", ")", "R$", "&", "@", "\""],
        [".", ",", "?", "!", "'", "°"]
    ]

    private let symbolRows: [[String]] = [
        ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="],
        ["_", "\\", "|", "~", "<", ">", "€", "£", "$", "•"],
        [".", ",", "?", "!", "'", "..."]
    ]

    private let accentMap: [String: [String]] = [
        "a": ["á", "à", "â", "ã", "ä"],
        "e": ["é", "ê", "è", "ë"],
        "i": ["í", "î", "ì", "ï"],
        "o": ["ó", "ô", "õ", "ò", "ö"],
        "u": ["ú", "ü", "û", "ù"],
        "c": ["ç"],
        "n": ["ñ"]
    ]

    // MARK: - Ciclo de vida

    override func viewDidLoad() {
        super.viewDidLoad()
        SharedStore.shared.reloadAll()
        setupHierarchy()
        rebuildKeyboard()
        applyCurrentTheme()
        installIOS18TranslationBridgeIfNeeded()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        SharedStore.shared.reloadAll()
        applyCurrentTheme()
        scheduleTranslationRefresh(immediate: true)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        updateKeyboardHeight()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopBackspaceRepeat()
        dismissAccentPopup()
        translationTask?.cancel()
        debounceWorkItem?.cancel()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        if textDocumentProxy.documentContextBeforeInput?.isEmpty ?? true {
            fallbackTypedBuffer = ""
        }
        applyCurrentTheme()
        scheduleTranslationRefresh()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        applyCurrentTheme()
    }

    // MARK: - Layout

    private func setupHierarchy() {
        view.backgroundColor = KeyboardTheme.background(for: traitCollection)

        translationBar.onUseEnglish = { [weak self] in self?.replaceWithEnglish() }
        translationBar.onSpeak = { [weak self] in self?.speakCurrentEnglish() }
        translationBar.onSave = { [weak self] in self?.saveCurrentPair() }
        translationBar.onClear = { [weak self] in self?.clearCurrentSentence() }

        keysContainer.axis = .vertical
        keysContainer.spacing = 8
        keysContainer.distribution = .fillEqually
        keysContainer.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(translationBar)
        view.addSubview(keysContainer)

        let height = view.heightAnchor.constraint(equalToConstant: 294)
        height.priority = UILayoutPriority(999)
        heightConstraint = height

        NSLayoutConstraint.activate([
            height,
            translationBar.topAnchor.constraint(equalTo: view.topAnchor),
            translationBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            translationBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            keysContainer.topAnchor.constraint(equalTo: translationBar.bottomAnchor, constant: 8),
            keysContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4),
            keysContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4),
            keysContainer.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -6)
        ])

        let tapDismissPopup = UITapGestureRecognizer(target: self, action: #selector(handleBackgroundTap))
        tapDismissPopup.cancelsTouchesInView = false
        view.addGestureRecognizer(tapDismissPopup)
    }

    private func updateKeyboardHeight() {
        let isCompactLandscape = view.bounds.width > view.bounds.height && view.bounds.width > 500
        heightConstraint?.constant = isCompactLandscape ? 236 : 294
    }

    @objc private func handleBackgroundTap() {
        dismissAccentPopup()
    }

    private func rebuildKeyboard() {
        dismissAccentPopup()
        allButtons.removeAll()
        for arranged in keysContainer.arrangedSubviews {
            keysContainer.removeArrangedSubview(arranged)
            arranged.removeFromSuperview()
        }

        let rows: [[String]]
        switch mode {
        case .letters: rows = letterRows
        case .numbers: rows = numberRows
        case .symbols: rows = symbolRows
        }

        // Fileira 1
        keysContainer.addArrangedSubview(makeCharacterRow(rows[0]))
        // Fileira 2
        keysContainer.addArrangedSubview(makeCharacterRow(rows[1]))
        // Fileira 3 (Shift/símbolos + teclas + Backspace)
        keysContainer.addArrangedSubview(makeThirdRow(rows[2]))
        // Fileira 4 (123/ABC + Globo + Espaço + Return)
        keysContainer.addArrangedSubview(makeBottomRow())

        applyCurrentTheme()
    }

    private func makeCharacterRow(_ chars: [String]) -> UIStackView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 5
        row.distribution = .fillEqually

        for char in chars {
            let button = makeCharacterButton(char)
            row.addArrangedSubview(button)
        }
        return row
    }

    private func makeThirdRow(_ chars: [String]) -> UIStackView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 5
        row.alignment = .fill

        let leftKey = KeyButton(style: .special)
        switch mode {
        case .letters:
            let symbolName: String
            switch shiftState {
            case .off: symbolName = "shift"
            case .single: symbolName = "shift.fill"
            case .locked: symbolName = "capslock.fill"
            }
            leftKey.setImage(UIImage(systemName: symbolName), for: .normal)
            leftKey.addTarget(self, action: #selector(handleShiftTap), for: .touchUpInside)
            shiftButton = leftKey
        case .numbers:
            shiftButton = nil
            leftKey.setTitle("#+=", for: .normal)
            leftKey.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
            leftKey.addTarget(self, action: #selector(toggleSymbolsMode), for: .touchUpInside)
        case .symbols:
            shiftButton = nil
            leftKey.setTitle("123", for: .normal)
            leftKey.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
            leftKey.addTarget(self, action: #selector(toggleNumbersMode), for: .touchUpInside)
        }
        leftKey.widthAnchor.constraint(equalToConstant: 46).isActive = true
        allButtons.append(leftKey)
        row.addArrangedSubview(leftKey)

        let middleStack = UIStackView()
        middleStack.axis = .horizontal
        middleStack.spacing = 5
        middleStack.distribution = .fillEqually
        for char in chars {
            middleStack.addArrangedSubview(makeCharacterButton(char))
        }
        row.addArrangedSubview(middleStack)

        let backspace = KeyButton(style: .special)
        backspace.setImage(UIImage(systemName: "delete.left"), for: .normal)
        backspace.widthAnchor.constraint(equalToConstant: 46).isActive = true
        backspace.addTarget(self, action: #selector(handleBackspaceDown), for: .touchDown)
        backspace.addTarget(self, action: #selector(handleBackspaceUp), for: [.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit])
        allButtons.append(backspace)
        row.addArrangedSubview(backspace)

        return row
    }

    private func makeBottomRow() -> UIStackView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 5
        row.alignment = .fill

        let modeButton = KeyButton(style: .special)
        modeButton.setTitle(mode == .letters ? "123" : "ABC", for: .normal)
        modeButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        modeButton.widthAnchor.constraint(equalToConstant: 48).isActive = true
        modeButton.addTarget(self, action: #selector(handleModeToggle), for: .touchUpInside)
        allButtons.append(modeButton)
        row.addArrangedSubview(modeButton)

        // Botão globo para trocar de teclado (obrigatório em teclados iOS).
        let globeButton = KeyButton(style: .special)
        globeButton.setImage(UIImage(systemName: "globe"), for: .normal)
        globeButton.widthAnchor.constraint(equalToConstant: 44).isActive = true
        if needsInputModeSwitchKey {
            globeButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        } else {
            globeButton.addTarget(self, action: #selector(handleNextKeyboardFallback), for: .touchUpInside)
        }
        allButtons.append(globeButton)
        row.addArrangedSubview(globeButton)

        let spaceButton = KeyButton(style: .character)
        spaceButton.setTitle("espaço", for: .normal)
        spaceButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        spaceButton.addTarget(self, action: #selector(handleSpaceTap), for: .touchUpInside)
        allButtons.append(spaceButton)
        row.addArrangedSubview(spaceButton)

        let returnButton = KeyButton(style: .primary)
        returnButton.setTitle(returnButtonTitle(), for: .normal)
        returnButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .bold)
        returnButton.widthAnchor.constraint(equalToConstant: 82).isActive = true
        returnButton.addTarget(self, action: #selector(handleReturnTap), for: .touchUpInside)
        allButtons.append(returnButton)
        row.addArrangedSubview(returnButton)

        return row
    }

    private func makeCharacterButton(_ raw: String) -> KeyButton {
        let display = (mode == .letters && shiftState != .off && raw.count == 1) ? raw.uppercased() : raw
        let button = KeyButton(style: .character)
        button.keyValue = raw
        button.setTitle(display, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: display.count > 1 ? 15 : 21, weight: .regular)
        button.addAction(UIAction { [weak self] _ in
            self?.insertCharacter(display)
        }, for: .touchUpInside)

        if mode == .letters, accentMap[raw.lowercased()] != nil {
            let longPress = UILongPressGestureRecognizer(target: self, action: #selector(handleKeyLongPress(_:)))
            longPress.minimumPressDuration = 0.28
            button.addGestureRecognizer(longPress)
        }

        allButtons.append(button)
        return button
    }

    private func returnButtonTitle() -> String {
        switch textDocumentProxy.returnKeyType {
        case .search: return "Buscar"
        case .send: return "Enviar"
        case .go: return "Ir"
        case .done: return "OK"
        case .next: return "Próx."
        default: return "Retorno"
        }
    }

    private func applyCurrentTheme() {
        let trait = traitCollection
        view.backgroundColor = KeyboardTheme.background(for: trait)
        translationBar.applyTheme(trait)
        for button in allButtons {
            let isShiftActive = (button === shiftButton && shiftState != .off)
            button.applyTheme(trait, isActive: isShiftActive)
        }
    }

    // MARK: - Ações das teclas

    private func insertCharacter(_ text: String) {
        dismissAccentPopup()
        textDocumentProxy.insertText(text)
        fallbackTypedBuffer.append(text)
        if hasFullAccess {
            UIDevice.current.playInputClick()
        }

        if mode == .letters && shiftState == .single {
            shiftState = .off
            rebuildKeyboard()
        }
        scheduleTranslationRefresh()
    }

    @objc private func handleKeyLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began,
              let button = gesture.view as? KeyButton,
              let base = button.keyValue?.lowercased(),
              let rawOptions = accentMap[base] else { return }

        dismissAccentPopup()
        let options = (shiftState != .off) ? rawOptions.map { $0.uppercased() } : rawOptions
        let popup = AccentPopupView(options: options, trait: traitCollection)
        popup.onSelect = { [weak self] selected in
            self?.insertCharacter(selected)
        }
        view.addSubview(popup)

        let buttonFrame = button.convert(button.bounds, to: view)
        let centerX = popup.centerXAnchor.constraint(equalTo: view.leadingAnchor, constant: buttonFrame.midX)
        centerX.priority = UILayoutPriority(750)
        NSLayoutConstraint.activate([
            centerX,
            popup.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 6),
            popup.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -6),
            popup.bottomAnchor.constraint(equalTo: view.topAnchor, constant: max(48, buttonFrame.minY - 6))
        ])
        accentPopup = popup
    }

    private func dismissAccentPopup() {
        accentPopup?.removeFromSuperview()
        accentPopup = nil
    }

    @objc private func handleShiftTap() {
        let now = Date()
        if let last = lastShiftTapDate, now.timeIntervalSince(last) < 0.32, shiftState == .single {
            shiftState = .locked
        } else {
            shiftState = (shiftState == .off) ? .single : .off
        }
        lastShiftTapDate = now
        rebuildKeyboard()
    }

    @objc private func handleModeToggle() {
        mode = (mode == .letters) ? .numbers : .letters
        rebuildKeyboard()
    }

    @objc private func toggleSymbolsMode() {
        mode = .symbols
        rebuildKeyboard()
    }

    @objc private func toggleNumbersMode() {
        mode = .numbers
        rebuildKeyboard()
    }

    @objc private func handleNextKeyboardFallback() {
        advanceToNextInputMode()
    }

    @objc private func handleSpaceTap() {
        dismissAccentPopup()
        let now = Date()
        if let last = lastSpaceTapDate,
           now.timeIntervalSince(last) < 0.32,
           let before = textDocumentProxy.documentContextBeforeInput,
           before.hasSuffix(" "),
           !before.hasSuffix("  "),
           !before.hasSuffix(". ") {
            textDocumentProxy.deleteBackward()
            textDocumentProxy.insertText(". ")
            if !fallbackTypedBuffer.isEmpty { fallbackTypedBuffer.removeLast() }
            fallbackTypedBuffer.append(". ")
            shiftState = .single
            rebuildKeyboard()
        } else {
            textDocumentProxy.insertText(" ")
            fallbackTypedBuffer.append(" ")
        }
        lastSpaceTapDate = now
        scheduleTranslationRefresh()
    }

    @objc private func handleReturnTap() {
        dismissAccentPopup()
        textDocumentProxy.insertText("\n")
        fallbackTypedBuffer = ""
        lastSourceSentence = ""
        lastTranslation = nil
        translationBar.setEmptyState()
    }

    @objc private func handleBackspaceDown() {
        deleteOneBackward()
        backspaceTimer?.invalidate()
        backspaceTimer = Timer.scheduledTimer(withTimeInterval: 0.42, repeats: false) { [weak self] _ in
            self?.backspaceTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
                self?.deleteOneBackward()
            }
        }
    }

    @objc private func handleBackspaceUp() {
        stopBackspaceRepeat()
    }

    private func stopBackspaceRepeat() {
        backspaceTimer?.invalidate()
        backspaceTimer = nil
    }

    private func deleteOneBackward() {
        dismissAccentPopup()
        textDocumentProxy.deleteBackward()
        if !fallbackTypedBuffer.isEmpty {
            fallbackTypedBuffer.removeLast()
        }
        scheduleTranslationRefresh()
    }

    // MARK: - Leitura da frase atual & Tradução com debounce

    private func currentSentence() -> String {
        let context = textDocumentProxy.documentContextBeforeInput ?? fallbackTypedBuffer
        guard !context.isEmpty else { return "" }

        // Considera apenas a frase atual após a última quebra de linha.
        let segment = context.split(separator: "\n", omittingEmptySubsequences: false).last.map(String.init) ?? context
        return segment.trimmingCharacters(in: .whitespaces)
    }

    private func scheduleTranslationRefresh(immediate: Bool = false) {
        debounceWorkItem?.cancel()
        translationTask?.cancel()

        let sentence = currentSentence()
        if sentence.count < 2 {
            lastSourceSentence = ""
            lastTranslation = nil
            translationBar.setEmptyState(
                hint: hasFullAccess
                    ? "Digite em português para ver a frase em inglês"
                    : "Digite em PT · ative Acesso Total p/ áudio e extra"
            )
            return
        }

        let work = DispatchWorkItem { [weak self] in
            self?.performTranslation(for: sentence)
        }
        debounceWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + (immediate ? 0.05 : 0.35), execute: work)
    }

    private func performTranslation(for sentence: String) {
        translationBar.setLoading()
        lastSourceSentence = sentence

        translationTask?.cancel()
        translationTask = Task { [weak self] in
            guard let self else { return }
            var result = await TranslationService.shared.translate(
                sentence,
                allowNetwork: self.hasFullAccess,
                store: SharedStore.shared
            )

            // Se iOS 18–25 e o pacote estiver instalado, tenta ponte SwiftUI silenciosa antes de desistir.
            if result.translatedText.isEmpty,
               let bridged = await self.translateViaIOS18BridgeIfReady(sentence) {
                result = TranslationResult(
                    sourceText: sentence,
                    translatedText: bridged,
                    engine: .appleTranslation
                )
            }

            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard self.currentSentence() == sentence else { return }
                self.lastTranslation = result
                self.translationBar.setResult(result)
                if !result.translatedText.isEmpty {
                    SharedStore.shared.recordKeyboardTranslation(
                        portuguese: sentence,
                        english: result.translatedText,
                        engineLabel: result.engine.badgeText
                    )
                }
            }
        }
    }

    // MARK: - Ações da barra de tradução

    private func replaceWithEnglish() {
        guard let result = lastTranslation, !result.translatedText.isEmpty else { return }
        let sentenceToReplace = currentSentence()
        let count = sentenceToReplace.isEmpty ? lastSourceSentence.count : sentenceToReplace.count
        for _ in 0..<count {
            textDocumentProxy.deleteBackward()
        }
        textDocumentProxy.insertText(result.translatedText)
        fallbackTypedBuffer = ""
        translationBar.showTemporaryFeedback("Substituído ✓")
    }

    private func speakCurrentEnglish() {
        guard let text = lastTranslation?.translatedText, !text.isEmpty else { return }
        if !hasFullAccess {
            translationBar.showTemporaryFeedback("Ative Acesso Total")
            return
        }
        SpeechService.shared.speak(text)
        translationBar.showTemporaryFeedback("Falando...")
    }

    private func saveCurrentPair() {
        guard let result = lastTranslation,
              !result.translatedText.isEmpty,
              !result.sourceText.isEmpty else { return }

        SharedStore.shared.savePhrase(
            english: result.translatedText,
            portuguese: result.sourceText,
            situation: .conversa,
            source: .keyboard
        )

        if SharedStore.shared.isAppGroupAvailable {
            translationBar.showTemporaryFeedback("Salva no app ✓")
        } else {
            translationBar.showTemporaryFeedback("Salva local ✓")
        }
    }

    private func clearCurrentSentence() {
        let count = currentSentence().count
        for _ in 0..<count {
            textDocumentProxy.deleteBackward()
        }
        fallbackTypedBuffer = ""
        lastSourceSentence = ""
        lastTranslation = nil
        translationBar.setEmptyState()
    }

    // MARK: - Ponte defensiva Apple Translation para iOS 18–25

    private func installIOS18TranslationBridgeIfNeeded() {
        #if canImport(Translation)
        if #available(iOS 26.0, *) {
            // No iOS 26+ usamos `TranslationSession(installedSource:target:)` diretamente sem SwiftUI.
            return
        }
        if #available(iOS 18.0, *) {
            let bridgeView = KeyboardTranslationBridgeView { [weak self] trigger in
                self?.bridgeTrigger = trigger
            } onResult: { [weak self] translated in
                guard let continuation = self?.pendingBridgeContinuation else { return }
                self?.pendingBridgeContinuation = nil
                continuation.resume(returning: translated)
            }
            let host = UIHostingController(rootView: AnyView(bridgeView))
            host.view.frame = CGRect(x: 0, y: 0, width: 1, height: 1)
            host.view.alpha = 0.01
            host.view.isUserInteractionEnabled = false
            addChild(host)
            view.addSubview(host.view)
            host.didMove(toParent: self)
            bridgeHostController = host
        }
        #endif
    }

    private func translateViaIOS18BridgeIfReady(_ text: String) async -> String? {
        #if canImport(Translation)
        if #available(iOS 26.0, *) {
            return nil
        }
        if #available(iOS 18.0, *) {
            let status = await TranslationService.shared.checkApplePackStatus()
            guard status == .installed, let trigger = bridgeTrigger else { return nil }
            return await withCheckedContinuation { continuation in
                pendingBridgeContinuation = continuation
                DispatchQueue.main.async {
                    trigger(text)
                }
                // Timeout defensivo caso o sistema restrinja o XPC da extensão.
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
                    guard let pending = self?.pendingBridgeContinuation else { return }
                    self?.pendingBridgeContinuation = nil
                    pending.resume(returning: nil)
                }
            }
        }
        #endif
        return nil
    }
}

#if canImport(Translation)
@available(iOS 18.0, *)
private struct KeyboardTranslationBridgeView: View {
    let onRegister: (@escaping (String) -> Void) -> Void
    let onResult: (String?) -> Void

    @State private var pendingText: String = ""
    @State private var config: TranslationSession.Configuration?

    var body: some View {
        Color.clear
            .frame(width: 1, height: 1)
            .onAppear {
                onRegister { text in
                    pendingText = text
                    if config == nil {
                        config = TranslationSession.Configuration(
                            source: TranslationService.sourceLanguage,
                            target: TranslationService.targetLanguage
                        )
                    } else {
                        config?.invalidate()
                    }
                }
            }
            .translationTask(config) { session in
                let text = pendingText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else {
                    onResult(nil)
                    return
                }
                do {
                    let response = try await session.translate(text)
                    let out = response.targetText.trimmingCharacters(in: .whitespacesAndNewlines)
                    onResult(out.isEmpty ? nil : out)
                } catch {
                    onResult(nil)
                }
            }
    }
}
#endif
