#!/usr/bin/env bash
# Compila o app (ofs/app.oal) com o OFS.
#
#   scripts/build-ofs-app.sh linux   <saida>      # executavel Linux x86-64
#   scripts/build-ofs-app.sh windows <saida.exe>  # .exe do Windows (compilacao cruzada com mingw)
#
# Variaveis: OFS (padrao: ofs no PATH), OFS_SOURCE e OFS_STDLIB_PATH (pastas do
# Obsidian-Fault-Script: ofs/ e ofs/stdlib), TBX_BUILD_NUMBER (vira "<versao>-build-<n>",
# como o current_version do Rust), TBX_MINGW_LLD=1 (alvo Windows: liga com clang + lld no lugar
# do ld do mingw; o ld 2.41 do Ubuntu 24.04 gera um .exe cujo TLS do runtime quebra ao abrir).
#
# Compila uma copia de ofs/ (com assets/ e locales/ ao lado, como no repositorio): o numero do
# build e gravado so na copia. O app procura icone, fontes e locales ao lado do executavel.
set -euo pipefail

ALVO="${1:?uso: build-ofs-app.sh linux|windows <saida>}"
SAIDA="${2:?uso: build-ofs-app.sh linux|windows <saida>}"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OFS="${OFS:-ofs}"
# llc e ofscc ao lado do wrapper (scripts/install-ofs.sh) entram no PATH
if [[ "$OFS" == */* ]]; then export PATH="$(cd "$(dirname "$OFS")" && pwd):$PATH"; fi
export OFS_SEMI=off

case "$SAIDA" in /*) ;; *) SAIDA="$PWD/$SAIDA" ;; esac
mkdir -p "$(dirname "$SAIDA")"

WORK="$(mktemp -d "${TMPDIR:-/tmp}/tbx-build.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
cp -a "$PROJECT_DIR/ofs" "$WORK/ofs"
rm -f "$WORK/ofs/tbx_app" "$WORK/ofs/tbx_app.exe"
ln -s "$PROJECT_DIR/assets" "$WORK/assets"
ln -s "$PROJECT_DIR/locales" "$WORK/locales"
if [[ -n "${TBX_BUILD_NUMBER:-}" ]]; then
    sed -i -E "s/forge BUILD: obsidian = \"[^\"]*\";/forge BUILD: obsidian = \"${TBX_BUILD_NUMBER}\";/" "$WORK/ofs/core/updater.ofs"
    grep -q "forge BUILD: obsidian = \"${TBX_BUILD_NUMBER}\";" "$WORK/ofs/core/updater.ofs" \
        || { echo "Erro: nao achei 'forge BUILD' em ofs/core/updater.ofs" >&2; exit 1; }
fi

cd "$WORK/ofs"
case "$ALVO" in
    linux)
        "$OFS" build app.oal -o "$SAIDA"
        ;;
    windows)
        if [[ "${TBX_MINGW_LLD:-}" == 1 ]]; then
            mkdir -p "$WORK/shim"
            printf '#!/bin/sh\nexec clang --target=x86_64-w64-mingw32 -fuse-ld=lld "$@"\n' > "$WORK/shim/x86_64-w64-mingw32-gcc"
            chmod +x "$WORK/shim/x86_64-w64-mingw32-gcc"
            export PATH="$WORK/shim:$PATH"
        fi
        "$OFS" build --target windows app.oal -o "$SAIDA"
        # subsistema GUI (2) no cabecalho PE: sem a janela de console atras do app
        python3 - "$SAIDA" <<'PY'
import struct, sys
p = sys.argv[1]
b = bytearray(open(p, "rb").read())
pe = struct.unpack_from("<I", b, 0x3C)[0]
if b[pe:pe + 4] != b"PE\0\0":
    sys.exit("cabecalho PE invalido: " + p)
struct.pack_into("<H", b, pe + 24 + 68, 2)
open(p, "wb").write(b)
PY
        ;;
    *)
        echo "Erro: alvo desconhecido '$ALVO' (use linux ou windows)" >&2
        exit 1
        ;;
esac
echo "Compilado: $SAIDA"
