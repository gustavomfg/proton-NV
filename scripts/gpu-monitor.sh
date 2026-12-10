#!/usr/bin/env bash
# Grava uso da GPU, clocks, VRAM, energia e PCIe a cada 1 s direto do driver (nvidia-smi),
# porque o MangoHud dentro do Steam Runtime está lendo 0% de GPU.
#   scripts/gpu-monitor.sh <label>    -> logs/gpu/<label>_<hora>.csv  (Ctrl+C para parar)
#   scripts/gpu-monitor.sh resumo     -> média/máximo de cada arquivo
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/logs/gpu"; mkdir -p "$OUT"

if [ "${1:-}" = resumo ]; then
  python3 - "$OUT" <<'EOF'
import csv, sys, glob, statistics as st
for f in sorted(glob.glob(sys.argv[1] + "/*.csv")):
    rows = [r for r in csv.DictReader(open(f), skipinitialspace=True)]
    # Ignora os segundos de menu/carregamento: só conta amostras com GPU em uso (>10%).
    rows = [r for r in rows if r["utilization.gpu [%]"].split()[0].isdigit() and int(r["utilization.gpu [%]"].split()[0]) > 10]
    if not rows:
        print(f"{f}: sem amostras com GPU em uso"); continue
    num = lambda k: [float(r[k].split()[0]) for r in rows if r[k].split()[0].replace('.', '', 1).isdigit()]
    gpu, vram, clk, pw = num("utilization.gpu [%]"), num("memory.used [MiB]"), num("clocks.current.graphics [MHz]"), num("power.draw [W]")
    print(f"{f.split('/')[-1]:40} amostras={len(rows):4}  GPU={st.mean(gpu):4.0f}% (mín {min(gpu):.0f})  "
          f"VRAM máx={max(vram)/1024:4.2f} GB  clock={st.mean(clk):5.0f} MHz  energia={st.mean(pw) if pw else 0:5.1f} W")
EOF
  exit 0
fi

label="${1:?label (ex.: noheap)}"
f="$OUT/${label}_$(date +%H-%M-%S).csv"
echo ">> Gravando em $f (Ctrl+C para parar)"
nvidia-smi --query-gpu=timestamp,utilization.gpu,memory.used,memory.total,clocks.gr,clocks.mem,power.draw,pstate,pcie.link.gen.current,pcie.link.width.current,clocks_event_reasons.active \
  --format=csv -l 1 > "$f"
