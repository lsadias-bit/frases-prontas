# Frases Prontas — Teclado Tradutor iOS (PT-BR → en-US) feito no Windows, sem Mac

Aplicativo pessoal iOS em **Swift + SwiftUI** com **Extensão de Teclado do Sistema** (`UIInputViewController`) para destravar o inglês no dia a dia.
Conforme você digita em português em qualquer app (WhatsApp, Instagram, Notas, etc.), uma barra acima das teclas mostra a frase em inglês americano. Com um toque você **substitui o texto**, **ouve a pronúncia (`en-US`)** ou **salva a frase para revisar**.

> **100% pessoal, sem conta, sem login, sem anúncios, sem servidor próprio e sem nenhuma dependência externa.**

---

## 1. Estrutura do projeto

```text
FrasesProntas/
├── .github/workflows/ios.yml        # Compila o .ipa sem assinatura no macos-latest
├── project.yml                      # Especificação XcodeGen (fonte de verdade)
├── FrasesProntas.xcodeproj/         # Projeto Xcode pronto + scheme compartilhado
├── Config/
│   ├── App-Info.plist               # Config do app principal (pt-BR)
│   ├── App.entitlements             # App Group do app
│   ├── Keyboard-Info.plist          # Config do teclado (NSExtension, RequestsOpenAccess=true)
│   └── Keyboard.entitlements        # App Group do teclado
├── App/                             # App principal em SwiftUI (iOS 17+)
│   ├── FrasesProntasApp.swift
│   ├── Assets.xcassets/             # Ícone 1024x1024 RGB + AccentColor esmeralda
│   ├── Theme/AppTheme.swift         # Paleta escura/clara adaptativa com destaque verde
│   └── Views/
│       ├── MainTabView.swift        # 5 abas: Início, Frases, Treino, Progresso, Ajustes
│       ├── HomeView.swift           # Passo a passo, campo de teste, Modo trava, aviso 7 dias
│       ├── PhrasesView.swift        # Salvas + Coleção (150 frases em 10 situações)
│       ├── AddPhraseSheet.swift     # Adicionar frase própria
│       ├── TrainingView.swift       # Treino diário de 10 frases (revisão espaçada)
│       ├── RescueModeView.swift     # Modo trava (frases de resgate grandes e áudio)
│       ├── ProgressDashboardView.swift # Swift Charts: donut, barras, streak, meta 31/12/2027
│       ├── SettingsView.swift       # Velocidade da voz, lembrete 20h, fallback opcional, reset
│       └── TranslationDownloadView.swift # Download do pacote offline da Apple (iOS 18+)
├── KeyboardExtension/               # Extensão de teclado (UIKit)
│   ├── KeyboardViewController.swift # QWERTY PT-BR, ç dedicado, acentos, 123/#+=, globo, debounce
│   ├── TranslationBarView.swift     # Barra fixa: Usar inglês, Ouvir, Salvar, Limpar
│   ├── KeyButton.swift              # Tecla tátil adaptativa claro/escuro
│   ├── AccentPopupView.swift        # Popup de acentos no toque longo
│   └── KeyboardTheme.swift          # Tema claro/escuro combinando com o app
├── Shared/                          # Código compartilhado entre app e teclado
│   ├── AppConfig.swift              # Nome, Bundle IDs, App Group e meta 31/12/2027
│   ├── Models.swift                 # Modelos (PhraseItem, MasteryLevel, UserSettings, etc.)
│   ├── SharedStore.swift            # Persistência defensiva (App Group -> fallback local)
│   └── PhraseMatcher.swift          # Match offline instantâneo ignorando acentos/pontuação
├── Data/
│   └── PhraseSeed.swift             # 150 frases completas em 10 situações reais (IDs fixos)
├── Services/
│   ├── SpeechService.swift          # AVSpeechSynthesizer en-US (normal e devagar)
│   ├── TranslationService.swift     # Camadas gratuitas PT-BR -> en-US
│   └── NotificationService.swift    # Lembrete local diário (exclusivo do app)
└── scripts/
    ├── generate_icon.py             # Gera o ícone 1024x1024 RGB sem alfa
    ├── generate_xcodeproj.py        # Regera o .xcodeproj se você adicionar arquivos Swift
    └── validate_project.py          # Valida plists, seed, ícone, pbxproj e workflow
```

---

## 2. Decisões técnicas importantes (leia com honestidade)

### Como funciona a tradução gratuita no teclado (sem chave paga)
A tradução usa 3 camadas defensivas, sempre respeitando sua privacidade:

1. **Acervo local instantâneo (offline, iOS 17+):** `PhraseMatcher` compara a frase inteira digitada (ignorando acentos e maiúsculas) com suas frases salvas e com as 150 frases embutidas.
2. **Apple Translation Framework (offline e gratuito após download):**
   - No **app principal** (`Início > Tradução offline`), o app usa `LanguageAvailability` e `.translationTask` (iOS 18+) para pedir permissão e baixar o pacote `pt-BR → en-US` no iPhone. Em iOS 17.4–17.x, oferece a folha nativa `translationPresentation`.
   - Na **extensão de teclado**:
     - Em **iOS 26+** (compilado no runner `macos-latest` com Xcode 26+/Swift 6.2+), o teclado chama `TranslationSession(installedSource:target:)` diretamente, sem interface extra e 100% offline.
     - Em **iOS 18–25**, o teclado monta uma ponte SwiftUI silenciosa (`.translationTask`) somente se o pacote `pt-BR → en-US` já estiver instalado. *Observação:* extensões de teclado têm limite rígido de memória (~40–60 MB) e o iOS pode bloquear o XPC da tradução em alguns aparelhos/versões — por isso há timeout defensivo de 2,5 s para nunca travar o app onde você está digitando.
     - No **iOS 17**, a Apple ainda não oferecia API programática de tradução (`TranslationSession`).
3. **Fallback online gratuito (MyMemory API, sem chave — DESLIGADO por padrão):**
   - Para manter a promessa real de **"nada sai do seu iPhone por padrão"**, essa opção começa **desligada**.
   - Se no seu iPhone o framework Translation da Apple não funcionar dentro da extensão de teclado (ex: iOS 17 ou antes de baixar o pacote), você pode ativar manualmente em **Ajustes > Fallback online gratuito (MyMemory)**.

> **Importante:** o framework `Translation` da Apple **não funciona no simulador** do iOS, apenas em iPhone físico.

### Acentos do português no teclado
- **Tecla dedicada `ç`** na segunda fileira (`a s d f g h j k l ç`), exatamente como no teclado brasileiro familiar.
- **Toque longo** nas vogais `a, e, i, o, u` (e em `c`, `n`) abre a barra flutuante com todos os acentos (`á à â ã ä`, `é ê`, `í`, `ó ô õ`, `ú ü`, `ç`, `ñ`).
- Teclado completo com `123`, `#+=`, Shift (duplo toque = Caps Lock), Backspace com repetição ao segurar, duplo espaço para `. ` e botão Globo (`needsInputModeSwitchKey`).

### App Groups com Apple ID gratuito
Com conta gratuita e sideload (Sideloadly/AltStore), a entitlement `com.apple.security.application-groups` frequentemente é removida ou recebe prefixo de Team diferente durante a re-assinatura. Por isso o `SharedStore` funciona de forma **defensiva**:
- Tenta ler/gravar no container `group.com.lucas.frasesprontas` fazendo um teste real de escrita.
- Se não estiver disponível, cai automaticamente para armazenamento local (`Application Support/FrasesProntasData` + `UserDefaults.standard`).
- **Resultado:** o teclado continua traduzindo, falando e salvando seu histórico localmente sem nunca fechar/crashar. Na tela **Início** e em **Ajustes** o app avisa honestamente se o App Group está ativo ou em modo local.

---

## 3. Como compilar no GitHub Actions (sem Mac)

1. Crie uma conta gratuita no [GitHub](https://github.com) (se ainda não tiver).
2. Crie um **repositório novo** (pode ser **Privado** ou Público — em repositórios públicos o Actions é ilimitado; em privados há cota mensal gratuita de minutos macOS).
3. No Windows, envie toda a pasta `FrasesProntas` para a branch `main` (usando GitHub Desktop, `git push`, ou upload pelo site mantendo a pasta `.github/workflows/ios.yml`).
4. Abra a aba **Actions** no seu repositório.
   - O workflow **Build iOS Unsigned IPA** começa automaticamente a cada push na `main`.
   - Você também pode rodar manualmente clicando em **Build iOS Unsigned IPA > Run workflow**.
5. Aguarde ~3 a 6 minutos até aparecer o ícone verde.
6. Clique na execução concluída, role até **Artifacts** e baixe **`FrasesProntas-unsigned-ipa`**.
7. Extraia o `.zip` baixado no Windows: dentro dele está o arquivo **`FrasesProntas-unsigned.ipa`**.

### Como trocar o nome ou os Bundle IDs
Se quiser mudar `com.lucas.frasesprontas` ou o nome do app, edite os mesmos valores nestes arquivos:
1. `Shared/AppConfig.swift` (`appName`, `appBundleID`, `keyboardBundleID`, `appGroupID`)
2. `project.yml` (`PRODUCT_BUNDLE_IDENTIFIER` dos dois targets)
3. `Config/App-Info.plist` e `Config/Keyboard-Info.plist` (`CFBundleDisplayName`)
4. `Config/App.entitlements` e `Config/Keyboard.entitlements` (`com.apple.security.application-groups`)

Depois rode `python3 scripts/generate_xcodeproj.py` (opcional, pois o workflow também regenera via XcodeGen a partir de `project.yml`).

### Se o workflow falhar
O `.github/workflows/ios.yml` já trata automaticamente:
- Seleção da versão **estável** mais recente do Xcode instalada no runner `macos-latest`.
- Regeneração via `xcodegen generate` com fallback para o `FrasesProntas.xcodeproj` já incluso no repositório.
- Build sem assinatura (`CODE_SIGNING_ALLOWED=NO`, `CODE_SIGNING_REQUIRED=NO`, `CODE_SIGN_IDENTITY=""`, `ENABLE_DEBUG_DYLIB=NO`).
- Verificação obrigatória de que `Payload/FrasesProntas.app/PlugIns/FrasesProntasTeclado.appex` existe antes de gerar o `.ipa`.

Se mesmo assim aparecer erro, clique no passo vermelho na aba **Actions**, copie a mensagem exata do erro e cole de volta para corrigir sem remover funcionalidades.

---

## 4. Como instalar no iPhone a partir do Windows

> **Segurança:** sua senha do Apple ID **nunca** entra no código nem no GitHub. Você só digita sua senha no Sideloadly ou AltServer, diretamente no seu próprio PC Windows.

### Opção A — Sideloadly (mais rápido para começar)
1. No Windows, instale o **iTunes** (versão direta da Apple, não da Microsoft Store) **ou** o app **Apple Devices** para ter os drivers USB do iPhone.
2. Baixe e instale o [Sideloadly](https://sideloadly.io/) no Windows.
3. Conecte o iPhone ao PC pelo cabo USB e toque em **Confiar** no iPhone.
4. Abra o Sideloadly:
   - Confirme que seu iPhone aparece em **iDevice**.
   - Arraste o arquivo `FrasesProntas-unsigned.ipa` para o ícone de IPA.
   - Em **Apple ID**, digite seu Apple ID gratuito.
   - Clique em **Start** e digite sua senha (e código 2FA se solicitado).
5. No iPhone, vá em **Ajustes > Geral > VPN e Gerenciamento de Dispositivo**, toque no seu e-mail Apple ID e clique em **Confiar**.
6. Se o iOS pedir (iOS 16+), ative **Ajustes > Privacidade e Segurança > Modo Desenvolvedor** e reinicie o iPhone.

### Opção B — AltStore / AltServer (renovação automática pelo Wi-Fi)
1. Instale o **iTunes** e o **iCloud** (versões diretas do site da Apple, não Microsoft Store) no Windows.
2. Instale o [AltServer](https://altstore.io/) no Windows e mantenha-o aberto na bandeja do relógio.
3. Conecte o iPhone por cabo USB, clique no ícone do AltServer > **Install AltStore > seu iPhone** e entre com seu Apple ID gratuito.
4. No iPhone, confie no perfil em **Ajustes > Geral > VPN e Gerenciamento de Dispositivo**.
5. Envie o `FrasesProntas-unsigned.ipa` para o iPhone (ex: iCloud Drive/Google Drive/cabo), abra o app **AltStore**, vá em **My Apps > +** e escolha o `.ipa`.
6. Para renovar pelo Wi-Fi sem cabo: no iTunes/Apple Devices marque **"Mostrar este iPhone ao usar Wi-Fi"** (Sincronizar via Wi-Fi). Quando o PC estiver ligado na mesma rede Wi-Fi, o AltStore renova automaticamente antes de expirar!

---

## 5. Ativar o teclado e o Permitir Acesso Total no iPhone

1. Abra o app **Frases Prontas** pelo menos uma vez (e se estiver no iOS 18+, toque em **Tradução offline** na tela Início para baixar o pacote PT-BR → en-US pelo Wi-Fi).
2. No iPhone, vá em **Ajustes > Geral > Teclado > Teclados > Adicionar novo teclado...**
3. Escolha **Frases Prontas**.
4. Volte para a lista de teclados, toque em **Frases Prontas** e ligue **Permitir Acesso Total**.
5. Em qualquer app (ou no campo de teste da tela **Início**), segure o ícone de **Globo** no canto inferior esquerdo do teclado e selecione **Frases Prontas**.

### Por que o Permitir Acesso Total é necessário?
A Apple isola extensões de teclado por padrão. Sem esse acesso, o iOS bloqueia:
- Reprodução de áudio (`AVSpeechSynthesizer`)
- Comunicação com o container compartilhado (App Group)
- Qualquer acesso de rede (caso você opte por ligar o fallback online gratuito MyMemory)

O app é 100% seu, sem telemetria, sem anúncios, e **por padrão nenhum texto sai do seu iPhone**.

---

## 6. Renovar a cada 7 dias (sem perder os dados) e limite de apps

- Com **Apple ID gratuito**, cada app instalado via sideload expira em **7 dias**.
- **Como renovar sem perder dados:**
  - **Sideloadly:** conecte o iPhone e instale o **mesmo `.ipa`** por cima (usando o mesmo Apple ID). **Não apague o app antes** — assim todas as frases salvas, histórico, streak e revisões ficam preservados.
  - **AltStore:** abra o AltStore na mesma rede Wi-Fi do PC (com AltServer aberto) e toque em **Refresh All**.
- **Limite da conta gratuita:** até **3 apps sideloaded ativos** simultaneamente (o AltStore conta como 1 deles) e até **10 App IDs** gerados por período de 7 dias.
  - *Atenção:* como o **Frases Prontas** tem **2 targets** (app principal + extensão de teclado), ele consome **2 App IDs** no seu Apple ID gratuito.

---

## 7. Solução de problemas comuns

| Problema | O que fazer |
| --- | --- |
| **iPhone não aparece no Sideloadly** | Troque o cabo/porta USB, desbloqueie o iPhone, toque em "Confiar neste computador", reinstale o iTunes ou Apple Devices direto do site da Apple (não da Microsoft Store) e reinicie o PC. |
| **Erro de assinatura no Sideloadly** | Confira se você não atingiu o limite de 3 apps ativos ou 10 App IDs em 7 dias. Se o erro mencionar App Group/Extension, use a opção **Remove Extensions**? **NÃO marque isso!** Sem a extensão o teclado some. Tente desabilitar apenas plugins opcionais se aparecer, ou atualize o Sideloadly. Se o erro for `Login failed / Anisette`, atualize o Sideloadly e faça login no iTunes. |
| **Teclado não aparece em Ajustes > Teclados** | Abra o app principal uma vez, reinicie o iPhone e verifique novamente. Confirme que você NÃO removeu a extensão `.appex` no Sideloadly. |
| **Áudio ou compartilhamento não funciona no teclado** | Verifique se **Permitir Acesso Total** está ligado em Ajustes > Geral > Teclado > Teclados > Frases Prontas. |
| **Tradução mostra "Baixe o pacote PT-EN no app"** | Abra o app **Frases Prontas > Início > Tradução offline > Baixar / testar pacote PT-EN** conectado ao Wi-Fi (exige iOS 18+ e iPhone físico). Também é possível gerenciar em **Ajustes > Apps > Traduzir > Idiomas Baixados**. |
| **Tradução não funciona no teclado (iOS 17 ou restrição de extensão)** | No app, vá em **Ajustes** e ligue **Fallback online gratuito (MyMemory)** — lembre-se de manter **Permitir Acesso Total** ligado no teclado. |

---

## 8. Limitações do caminho gratuito sem Mac vs. Conta paga de desenvolvedor

| Aspecto | Apple ID gratuito (sem Mac) | Conta Apple Developer paga (US$ 99/ano) |
| --- | --- | --- |
| **Expiração** | Expira a cada 7 dias (precisa renovar) | Validade de 1 ano (TestFlight / instalação direta) |
| **Limite de apps** | Até 3 apps simultâneos / 10 App IDs por 7 dias | Sem esse limite prático |
| **App Groups (sync app ↔ teclado)** | Pode ser removido/alterado na re-assinatura (tratado defensivamente pelo `SharedStore`) | Funciona nativamente e com 100% de confiabilidade |
| **Notificações / build** | Apenas lembretes locais (`UserNotifications`) | Suporte completo a Push remoto e TestFlight |
| **Apple Translation na extensão** | Mesmo limite do iOS (Apple restringe memória/XPC de extensões e `TranslationSession` direto exige iOS 26+) | Mesmo limite do iOS — isso é da plataforma Apple, não da conta |
| **Custo** | **US$ 0** | US$ 99/ano |

O caminho gratuito já resolve perfeitamente o uso pessoal: basta renovar a cada 7 dias (1 clique no Sideloadly ou automático via Wi-Fi no AltStore).
