#!/usr/bin/env bash
# Compila o OFS (ofscc + wrapper `ofs`) a partir de um clone do Obsidian-Fault-Script,
# do mesmo jeito que o CI do proprio OFS (.github/workflows/build.yml).
#
#   scripts/install-ofs.sh <pasta do Obsidian-Fault-Script>
#
# Saida: <pasta>/selfhost/ofs. Use com OFS=<pasta>/selfhost/ofs nos scripts de pacote.
# O alvo Windows (build-ofs-app.sh windows) pede clang/llc 15 ou mais novo e o mingw-w64:
# com o clang 14 o ofs compila o IR do Windows sem otimizar, pelo llc, que nao le os
# ponteiros opacos. O executavel Linux compila com o clang 14 (Ubuntu 22.04, glibc antiga).
set -euo pipefail

SRC="$(cd "${1:?uso: install-ofs.sh <pasta do Obsidian-Fault-Script>}" && pwd)"
OUT="$SRC/selfhost"
mkdir -p "$OUT"

LLVM_IR_FLAGS=()
clang --version | grep -Eq 'version 14\.|clang-1400\.' && LLVM_IR_FLAGS=(-mllvm -opaque-pointers)
cp "$SRC/ofs/dist/magma.ll" "$OUT/magma.ll"
clang -Wno-override-module "${LLVM_IR_FLAGS[@]}" -O2 -c "$OUT/magma.ll" -o "$OUT/magma.o"
clang -Wno-override-module "${LLVM_IR_FLAGS[@]}" -Wl,--allow-multiple-definition -no-pie -rdynamic -O2 \
    "$SRC/ofs/dist/ofscc.ll" "$OUT/magma.o" -lm -o "$OUT/ofscc"
# runtime do alvo Windows (ofs build --target windows), procurado ao lado do ofscc
clang -Wno-override-module "${LLVM_IR_FLAGS[@]}" --target=x86_64-pc-windows-gnu -O2 \
    -c "$SRC/ofs/dist/magma_windows.ll" -o "$OUT/magma_win.o"
sed 's/__OFS_VERSION__/tbx-ci/g' "$SRC/src/packaging/linux/ofs" > "$OUT/ofs"
cp "$SRC/src/packaging/linux/ir_hoist.awk" "$OUT/ir_hoist.awk"
chmod +x "$OUT/ofs" "$OUT/ofscc"
"$OUT/ofs" version
echo "OFS pronto: $OUT/ofs"
