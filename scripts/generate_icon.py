#!/usr/bin/env python3
"""Gera um ícone PNG 1024x1024 RGB (sem canal alfa) para o app Frases Prontas."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parent.parent / "App/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
SIZE = 1024


def make_gradient(size: int) -> Image.Image:
    img = Image.new("RGB", (size, size))
    pixels = img.load()
    # Degradê diagonal escuro -> verde-petróleo elegante
    for y in range(size):
        for x in range(size):
            t = (x * 0.45 + y * 0.55) / size
            r = int(10 + 10 * t)
            g = int(26 + 38 * t)
            b = int(24 + 28 * t)
            pixels[x, y] = (r, g, b)
    return img


def draw_icon() -> None:
    img = make_gradient(SIZE)
    overlay = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)

    # Halo esmeralda suave atrás do balão
    for i in range(60, 0, -1):
        alpha = int(4 * (60 - i) / 60)
        pad = 120 + i * 2
        d.ellipse([pad, pad - 20, SIZE - pad, SIZE - pad - 20], fill=(38, 202, 125, alpha))

    # Balão traseiro (português - escuro com borda sutil)
    d.rounded_rectangle([140, 195, 690, 560], radius=98, fill=(21, 49, 43, 255), outline=(66, 214, 145, 175), width=10)
    d.polygon([(245, 550), (208, 668), (345, 550)], fill=(21, 49, 43, 255))

    # Linhas de frase estilizadas no balão de trás (sem sobrepor o balão da frente)
    d.rounded_rectangle([216, 274, 496, 316], radius=21, fill=(195, 242, 220, 230))
    d.rounded_rectangle([216, 344, 386, 384], radius=20, fill=(195, 242, 220, 130))

    # Balão principal (inglês - verde esmeralda vibrante, com sombra escura sutil)
    d.rounded_rectangle([308, 405, 888, 785], radius=104, fill=(6, 18, 15, 95))
    d.rounded_rectangle([300, 392, 880, 772], radius=104, fill=(34, 197, 94, 255))
    d.polygon([(745, 760), (808, 868), (656, 760)], fill=(34, 197, 94, 255))

    # Texto "EN" + seta sutil no balão principal
    font = None
    for path in [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    ]:
        if Path(path).exists():
            font = ImageFont.truetype(path, 196)
            break
    if font is None:
        font = ImageFont.load_default()

    text = "EN"
    bbox = d.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = 300 + (576 - tw) // 2 - bbox[0]
    ty = 385 + (380 - th) // 2 - bbox[1]
    d.text((tx, ty), text, fill=(9, 26, 20, 255), font=font)

    # Seta minimalista PT -> EN no topo direito
    d.line([(765, 290), (855, 290)], fill=(120, 242, 178, 255), width=18)
    d.polygon([(840, 250), (900, 290), (840, 330)], fill=(120, 242, 178, 255))

    final = Image.alpha_composite(img.convert("RGBA"), overlay).convert("RGB")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    final.save(OUT, format="PNG", optimize=True)
    print(f"Generated {OUT} ({final.size[0]}x{final.size[1]}, mode={final.mode})")


if __name__ == "__main__":
    draw_icon()
