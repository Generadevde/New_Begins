#!/bin/bash
# Exporta o jogo para Linux e deixa a versão pronta em publicado/.
# Uso:  ferramentas/publicar.sh [caminho do Godot]
# Antes de rodar, subir o número em project.godot (config/version).
# Depois de rodar: git add, commit e push. O botão Atualizar do jogo baixa
# publicado/NewBegins.pck sempre que publicado/versao.txt tiver número maior.
set -e
cd "$(dirname "$0")/.."
GODOT="${1:-godot}"
VERSAO=$(grep -oP 'config/version="\K[^"]+' project.godot)
mkdir -p build publicado
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
# catálogo de bichos e itens (README e docs/CATALOGO.md), sempre igual ao jogo
timeout 300 "$GODOT" --headless --path . res://ferramentas/catalogo.tscn
"$GODOT" --headless --path . --export-release "Linux" build/NewBegins.x86_64
cp build/NewBegins.pck publicado/NewBegins.pck
echo "$VERSAO" > publicado/versao.txt
(cd build && rm -f NewBegins-linux.zip && zip -q NewBegins-linux.zip NewBegins.x86_64 NewBegins.pck)
echo "Versão $VERSAO pronta: publicado/NewBegins.pck e build/NewBegins-linux.zip"
