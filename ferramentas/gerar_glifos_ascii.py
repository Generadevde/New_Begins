"""Gera arte/ascii/glifos.png: os caracteres do modo ASCII lado a lado, em
branco sobre transparente, cada um num quadro de 16x28 px.
A ordem tem que bater com os índices em shaders/ascii.gdshader.
Fonte: DejaVu Sans Mono Bold (licença livre, só a imagem das letras vai junto)."""
import os
from PIL import Image, ImageDraw, ImageFont

GLIFOS = " .:-=+*#%@/\\|',;`~_QO08&$o"
L, A = 16, 28
FONTE = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"

fonte = ImageFont.truetype(FONTE, 22)
img = Image.new("RGBA", (L * len(GLIFOS), A), (255, 255, 255, 0))
d = ImageDraw.Draw(img)
for i, g in enumerate(GLIFOS):
    caixa = d.textbbox((0, 0), g, font=fonte)
    x = i * L + (L - (caixa[2] - caixa[0])) / 2 - caixa[0]
    d.text((x, 2), g, font=fonte, fill=(255, 255, 255, 255))
destino = os.path.join(os.path.dirname(__file__), "..", "arte", "ascii")
os.makedirs(destino, exist_ok=True)
img.save(os.path.join(destino, "glifos.png"))
for i, g in enumerate(GLIFOS):
    print(i, repr(g))
