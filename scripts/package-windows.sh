#!/usr/bin/env bash
# Build the Windows installer locally. Run this from an MSYS2 MINGW64 shell.
# O TBX-Translator.exe vem pronto (compilado com o OFS no Linux, por compilacao cruzada:
# scripts/build-ofs-app.sh windows). Caminho em TBX_WINDOWS_EXE (padrao:
# release/TBX-Translator.exe).
set -euo pipefail

if [[ "${MSYSTEM:-}" != "MINGW64" ]]; then
    echo "Erro: execute no terminal 'MSYS2 MINGW64'." >&2
    exit 1
fi

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"
export PATH="/mingw64/bin:/c/Program Files/dotnet:$PATH"
VERSION="$(sed -nE 's/.*forge VERSAO: obsidian = "([^"]+)".*/\1/p' ofs/core/updater.ofs | head -n 1)"
export TBX_PACKAGE_VERSION="$VERSION"

need() {
    command -v "$1" >/dev/null 2>&1 || {
        echo "Erro: é necessário o comando '$1'." >&2
        exit 1
    }
}

need dotnet.exe

EXE="${TBX_WINDOWS_EXE:-$PROJECT_DIR/release/TBX-Translator.exe}"
if [[ ! -f "$EXE" ]]; then
    echo "Erro: $EXE nao existe. Gere no Linux: scripts/build-ofs-app.sh windows release/TBX-Translator.exe" >&2
    exit 1
fi

STAGE_DIR="$PROJECT_DIR/release/TBX-Translator-Windows-x64"
rm -rf "$STAGE_DIR"
mkdir -p "$STAGE_DIR"
cp "$EXE" "$STAGE_DIR/TBX-Translator.exe"

echo "==> Publicando extrator Unity"
dotnet.exe publish unity_static_extractor/unity_static_extractor.csproj \
    --configuration Release --runtime win-x64 --self-contained true \
    --output "$STAGE_DIR/unity_static_extractor"

echo "==> Copiando assets e dependências"
cp -a assets locales BepInEx XUnity_AutoTranslator_bepInEx "$STAGE_DIR/"
mkdir -p "$STAGE_DIR/third_party/UnityPy"
cp -a third_party/UnityPy/UnityPy "$STAGE_DIR/third_party/UnityPy/"
cp unity_static_extractor/unitypy_extract.py "$STAGE_DIR/unity_static_extractor/"
cp README.md LICENSE THIRD_PARTY_NOTICES.md "$STAGE_DIR/"

echo "==> Criando pacote portátil (.zip)"
cd "$PROJECT_DIR/release"
if command -v zip >/dev/null 2>&1; then
    zip -r -q "TBX-Translator-Windows-x64.zip" "TBX-Translator-Windows-x64"
else
    powershell.exe -NoProfile -Command "Compress-Archive -Path 'TBX-Translator-Windows-x64' -DestinationPath 'TBX-Translator-Windows-x64.zip' -Force"
fi
cd "$PROJECT_DIR"

echo "✓ Pacote portátil criado: $PROJECT_DIR/release/TBX-Translator-Windows-x64.zip"

INNO_SETUP="/c/Program Files (x86)/Inno Setup 6/ISCC.exe"
if [[ -x "$INNO_SETUP" ]]; then
    echo "==> Criando instalador Inno Setup (opcional)"
    "$INNO_SETUP" packaging/windows/tbx-translator.iss
    echo "✓ Instalador pronto em: $PROJECT_DIR/release/TBX-Translator-Setup.exe"
else
    echo "ℹ Inno Setup não instalado. O pacote portátil (.zip) já está pronto para uso e distribuição!"
fi
