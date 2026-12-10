#!/usr/bin/env bash
# Monta o Proton-NV: cópia de um Proton base + DLLs do vkd3d-proton compilado + defaults NVIDIA.
# Uso: scripts/make-proton-nv.sh [caminho/do/proton-base]
# Padrão: "Proton - Experimental" da Steam; se não houver, o "Proton <versão>" estável mais novo.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STEAM="${STEAM:-$HOME/.local/share/Steam}"
BASE="${1:-$STEAM/steamapps/common/Proton - Experimental}"
if [ -z "${1:-}" ] && [ ! -x "$BASE/proton" ]; then
  BASE="$(ls -d "$STEAM"/steamapps/common/Proton\ [0-9]* 2>/dev/null | sort -V | tail -1)"
fi
DEST="$STEAM/compatibilitytools.d/Proton-NV"
VK="$ROOT/build/vkd3d-proton"

[ -x "$BASE/proton" ] || { echo "Proton base não encontrado: $BASE"; exit 1; }
[ -f "$VK/x64/d3d12.dll" ] || { echo "Rode scripts/build-vkd3d.sh antes."; exit 1; }

# Copia inteira: o Proton-NV fica independente. Atualizar o Experimental na Steam
# não mexe nele, e apagar a pasta desfaz tudo.
echo ">> Copiando base: $BASE"
rm -rf "$DEST" && mkdir -p "$(dirname "$DEST")"
cp -a "$BASE" "$DEST"

# Troca só as DLLs do vkd3d-proton (pastas .../vkd3d-proton/...). A d3d12.dll que
# fica solta em lib/wine é o vkd3d do Wine e não deve ser tocada.
n=0
for pair in "x64:x86_64-windows" "x86:i386-windows"; do
  arch="${pair%%:*}"; winarch="${pair##*:}"
  for dll in d3d12 d3d12core; do
    while IFS= read -r target; do
      cp -f "$VK/$arch/$dll.dll" "$target"; n=$((n+1)); echo "   trocado: ${target#$DEST/}"
    done < <(find "$DEST/files" -path "*vkd3d-proton*/$winarch/$dll.dll")
  done
done
[ "$n" -gt 0 ] || { echo "Nenhuma DLL do vkd3d-proton encontrada no Proton base."; exit 1; }

# Registra como ferramenta de compatibilidade (aparece na lista da Steam).
cat > "$DEST/compatibilitytool.vdf" <<'EOF'
"compatibilitytools"
{
  "compat_tools"
  {
    "Proton-NV"
    {
      "install_path" "."
      "display_name" "Proton-NV"
      "from_oslist" "windows"
      "to_oslist" "linux"
    }
  }
}
EOF

# Defaults NVIDIA. Variáveis da opção de inicialização do jogo têm prioridade sobre este arquivo.
cp "$ROOT/config/user_settings.py" "$DEST/user_settings.py"
echo "Proton-NV ($(cut -d' ' -f2 "$BASE/version") + vkd3d-proton $(cat "$VK/VERSION"))" > "$DEST/PROTON_NV_VERSION"

echo ">> OK: $DEST ($n DLLs trocadas). Reinicie a Steam para aparecer na lista."
