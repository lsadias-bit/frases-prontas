#!/usr/bin/env python3
"""Validação estática completa do projeto iOS sem precisar de Mac/Xcode."""
import plistlib
import re
import sys
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
errors: list[str] = []


def check(cond: bool, msg: str) -> None:
    if not cond:
        errors.append(msg)


# 1. Validar Info.plist e Entitlements
for rel in [
    "Config/App-Info.plist",
    "Config/App.entitlements",
    "Config/Keyboard-Info.plist",
    "Config/Keyboard.entitlements",
]:
    path = ROOT / rel
    check(path.exists(), f"Arquivo ausente: {rel}")
    if path.exists():
        try:
            with path.open("rb") as f:
                data = plistlib.load(f)
            if rel == "Config/Keyboard-Info.plist":
                ext = data.get("NSExtension", {})
                attrs = ext.get("NSExtensionAttributes", {})
                check(ext.get("NSExtensionPointIdentifier") == "com.apple.keyboard-service", "NSExtensionPointIdentifier inválido")
                check(attrs.get("RequestsOpenAccess") is True, "RequestsOpenAccess deve ser true")
                check(attrs.get("PrimaryLanguage") == "pt-BR", "PrimaryLanguage deve ser pt-BR")
                check(data.get("CFBundlePackageType") == "XPC!", "Keyboard CFBundlePackageType deve ser XPC!")
            elif rel == "Config/App-Info.plist":
                check(data.get("CFBundlePackageType") == "APPL", "App CFBundlePackageType deve ser APPL")
            else:
                check("com.apple.security.application-groups" in data, f"App Group ausente em {rel}")
        except Exception as e:
            errors.append(f"Erro ao parsear {rel}: {e}")

# 2. Validar Assets e ícone 1024x1024 RGB sem alfa
icon_path = ROOT / "App/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
check(icon_path.exists(), "Ícone 1024x1024 ausente")
if icon_path.exists():
    with Image.open(icon_path) as im:
        check(im.size == (1024, 1024), f"Tamanho do ícone inválido: {im.size}")
        check(im.mode == "RGB", f"Ícone deve ser RGB (sem canal alfa), atual: {im.mode}")

# 3. Validar Seed das frases (>= 140 + obrigatórias + 10 situações)
seed_text = (ROOT / "Data/PhraseSeed.swift").read_text(encoding="utf-8")
make_calls = re.findall(r"make\(\s*(\d+),\s*\.([a-zA-Z]+),\s*\"([^\"]+)\",\s*\"([^\"]+)\"", seed_text)
check(len(make_calls) >= 140, f"Seed tem apenas {len(make_calls)} frases (mínimo 140)")
indices = [int(x[0]) for x in make_calls]
check(len(indices) == len(set(indices)), "IDs duplicados em PhraseSeed.swift!")
situations = set(x[1] for x in make_calls)
check(len(situations) == 10, f"Esperadas 10 situações, encontradas: {sorted(situations)}")

required_phrases = [
    "I'm almost home",
    "I need a shower and some water",
    "I missed the train",
    "I can't wait",
    "How's the weather today?",
    "I'm hungry, so I'm going to have breakfast",
]
english_set = {x[2] for x in make_calls}
for req in required_phrases:
    check(req in english_set, f"Frase obrigatória ausente: {req}")

def strip_swift_code(text: str, keep_strings: bool = False) -> str:
    pattern = re.compile(
        r'//[^\n]*|/\*[\s\S]*?\*/|"(?:\\.|[^"\\])*"',
        re.MULTILINE,
    )
    def repl(m: re.Match) -> str:
        tok = m.group(0)
        if tok.startswith('"'):
            return tok if keep_strings else '""'
        return ""
    return pattern.sub(repl, text)


# 4. Validar que arquivos compartilhados com o teclado não usam APIs proibidas
forbidden_in_extension = ["UIApplication.shared", "UNUserNotificationCenter", "openSettingsURLString"]
for folder in ["KeyboardExtension", "Shared", "Data"]:
    for swift_file in (ROOT / folder).rglob("*.swift"):
        txt = strip_swift_code(swift_file.read_text(encoding="utf-8"), keep_strings=False)
        for token in forbidden_in_extension:
            check(token not in txt, f"API proibida em extensão ({token}) encontrada em {swift_file.relative_to(ROOT)}")

for name in ["SpeechService.swift", "TranslationService.swift"]:
    txt = strip_swift_code((ROOT / "Services" / name).read_text(encoding="utf-8"), keep_strings=False)
    for token in forbidden_in_extension:
        check(token not in txt, f"API proibida em extensão ({token}) encontrada em Services/{name}")

# 5. Validar project.pbxproj (chaves/parênteses balanceados e todos os Swift no projeto)
pbx_path = ROOT / "FrasesProntas.xcodeproj/project.pbxproj"
check(pbx_path.exists(), "project.pbxproj ausente")
if pbx_path.exists():
    pbx = pbx_path.read_text(encoding="utf-8")
    check(pbx.count("{") == pbx.count("}"), f"Chaves desbalanceadas no pbxproj: {pbx.count('{')} vs {pbx.count('}')}")
    check(pbx.count("(") == pbx.count(")"), f"Parênteses desbalanceados no pbxproj: {pbx.count('(')} vs {pbx.count(')')}")
    check("dstSubfolderSpec = 13;" in pbx, "Embed Foundation Extensions (dstSubfolderSpec = 13) ausente!")
    check("APPLICATION_EXTENSION_API_ONLY = YES;" in pbx, "APPLICATION_EXTENSION_API_ONLY ausente no teclado!")
    check("SKIP_INSTALL = YES;" in pbx, "SKIP_INSTALL ausente no teclado!")
    for swift_file in sorted(ROOT.rglob("*.swift")):
        rel = swift_file.relative_to(ROOT).as_posix()
        check(rel in pbx, f"Arquivo Swift não referenciado no project.pbxproj: {rel}")

# 6. Validar chaves/parênteses básicos nos arquivos Swift
for swift_file in sorted(ROOT.rglob("*.swift")):
    stripped = strip_swift_code(swift_file.read_text(encoding="utf-8"), keep_strings=False)
    rel = swift_file.relative_to(ROOT).as_posix()
    check(stripped.count("{") == stripped.count("}"), f"Chaves {{}} desbalanceadas em {rel}: {stripped.count('{')} vs {stripped.count('}')}")
    check(stripped.count("(") == stripped.count(")"), f"Parênteses () desbalanceados em {rel}: {stripped.count('(')} vs {stripped.count(')')}")

# 7. Validar consistência de Bundle IDs e workflow
yml_workflow = (ROOT / ".github/workflows/ios.yml").read_text(encoding="utf-8")
for needed in ["macos-latest", "workflow_dispatch", "CODE_SIGNING_ALLOWED=NO", "CODE_SIGNING_REQUIRED=NO", "FrasesProntas-unsigned.ipa", "PlugIns/${EXTENSION_NAME}", "upload-artifact@v4"]:
    check(needed in yml_workflow, f"Trecho ausente em .github/workflows/ios.yml: {needed}")

if errors:
    print("❌ FALHAS NA VALIDAÇÃO:")
    for e in errors:
        print("  -", e)
    sys.exit(1)

print(f"✅ TUDO VÁLIDO!")
print(f"   - Seed: {len(make_calls)} frases em {len(situations)} situações (todas as 6 obrigatórias presentes)")
print(f"   - Arquivos Swift validados: {len(list(ROOT.rglob('*.swift')))}")
print(f"   - Plists, entitlements, ícone 1024x1024 RGB, project.pbxproj e ios.yml: OK")
