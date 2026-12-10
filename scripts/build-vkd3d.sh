#!/usr/bin/env bash
# Compila o vkd3d-proton do git (DLLs de Windows, 64 e 32 bits) em build/vkd3d-proton.
# Uso: scripts/build-vkd3d.sh            -> branch master
#      BRANCH=<branch|tag|commit> scripts/build-vkd3d.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${SRC:-$ROOT/src/vkd3d-proton}"
OUT="$ROOT/build/vkd3d-proton"
BRANCH="${BRANCH:-master}"

for t in git meson ninja glslangValidator x86_64-w64-mingw32-gcc i686-w64-mingw32-gcc; do
  command -v "$t" >/dev/null || { echo "Falta: $t (veja README, seção Dependências)"; exit 1; }
done

# --recursive: o vkd3d-proton usa submódulos (dxil-spirv, headers do Vulkan etc.)
if [ ! -d "$SRC/.git" ]; then
  git clone --recursive https://github.com/HansKristian-Work/vkd3d-proton.git "$SRC"
fi
git -C "$SRC" fetch --tags origin
git -C "$SRC" checkout "$BRANCH"
git -C "$SRC" pull --ff-only 2>/dev/null || true   # commit/tag fixo não tem o que puxar
git -C "$SRC" submodule update --init --recursive

COMMIT="$(git -C "$SRC" describe --tags --always --dirty)"
echo ">> Compilando vkd3d-proton $COMMIT"

# package-release.sh é o script oficial: faz o build cruzado (mingw) de x64 e x86
# com os arquivos build-win64.txt / build-win32.txt do próprio repo.
rm -rf "$OUT" && mkdir -p "$OUT"
( cd "$SRC" && ./package-release.sh "$COMMIT" "$OUT/tmp" --no-package )

# Organiza a saída em build/vkd3d-proton/{x64,x86}
PKG="$(find "$OUT/tmp" -mindepth 1 -maxdepth 1 -type d | head -1)"
mv "$PKG/x64" "$PKG/x86" "$OUT/" && rm -rf "$OUT/tmp"
echo "$COMMIT" > "$OUT/VERSION"

ls -l "$OUT"/x64/*.dll "$OUT"/x86/*.dll
echo ">> OK: $OUT (versão $COMMIT)"
