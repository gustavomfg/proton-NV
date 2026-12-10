#!/usr/bin/env bash
# Benchmark A/B com MangoHud: descriptor heap ligado (padrão) vs desligado.
#
#   scripts/bench.sh opts heap      -> imprime a opção de inicialização para colar na Steam
#   scripts/bench.sh opts noheap
#   scripts/bench.sh compare        -> compara todos os logs em logs/
#
# Na partida: vá ao ponto de teste, aperte Shift_L+F2 e não mexa. O MangoHud grava 60 s e para sozinho.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOGS="$ROOT/logs"
DUR="${DUR:-60}"

case "${1:-}" in
  opts)
    label="${2:?label: heap | noheap | <outro>}"
    extra=""
    # Qualquer label que comece com "noheap" (noheap, noheap-rebar...) desliga o heap.
    [[ "$label" == noheap* ]] && extra="VKD3D_CONFIG=no_descriptor_heap "
    # Importante: o MangoHud NÃO cria a pasta de saída; sem ela, os logs somem sem aviso.
    mkdir -p "$LOGS/$label"
    # no_display: sem HUD na tela (não interfere na medição); o log funciona igual.
    echo "${extra}MANGOHUD=1 MANGOHUD_CONFIG=no_display,output_folder=$LOGS/$label,log_duration=$DUR %command%"
    ;;
  compare)
    python3 "$ROOT/scripts/compare.py" "$LOGS"
    ;;
  *) sed -n '2,9p' "$0"; exit 1 ;;
esac
