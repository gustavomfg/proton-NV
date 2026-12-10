#!/usr/bin/env python3
"""Lê os CSVs do MangoHud em logs/<label>/ e compara FPS médio e 1% low entre labels."""
import csv
import statistics
import sys
from pathlib import Path


def frametimes(path: Path) -> list[float]:
    # O CSV do MangoHud tem um cabeçalho com dados do sistema antes da tabela;
    # a tabela começa na linha que começa por "fps,".
    lines = path.read_text(errors="ignore").splitlines()
    start = next((i for i, l in enumerate(lines) if l.startswith("fps,")), None)
    if start is None:  # não é log do MangoHud (ex.: logs/gpu do gpu-monitor.sh)
        return []
    ft = [float(r["frametime"]) for r in csv.DictReader(lines[start:]) if r.get("frametime")]
    # Com frame generation o MangoHud às vezes grava frametimes absurdos (horas). Um quadro
    # de mais de 10 s não é stutter, é erro de medição: descarta e avisa.
    bad = [x for x in ft if x > 10_000]
    if bad:
        print(f"aviso: {path.name}: {len(bad)} frametime(s) absurdo(s) descartado(s)", file=sys.stderr)
    return [x for x in ft if x <= 10_000]


def stats(ft: list[float]) -> tuple[float, float]:
    # FPS médio = quadros / tempo total. Não é a média dos valores de FPS, que distorce.
    avg = 1000 * len(ft) / sum(ft)
    # 1% low = FPS médio do 1% de quadros mais lentos. É o número que "sente" o stutter.
    worst = sorted(ft)[-max(1, len(ft) // 100):]
    return avg, 1000 / statistics.mean(worst)


def main(logdir: Path) -> None:
    rows = []
    for d in sorted(p for p in logdir.iterdir() if p.is_dir()):
        fts = [frametimes(f) for f in sorted(d.glob("*.csv")) if not f.name.endswith("_summary.csv")]
        runs = [stats(ft) for ft in fts if ft]
        if runs:
            rows.append((d.name, len(runs), statistics.mean(r[0] for r in runs), statistics.mean(r[1] for r in runs)))
    if not rows:
        sys.exit(f"Nenhum log em {logdir}")

    ref = next((r for r in rows if r[0] == "noheap"), rows[0])
    print(f"{'config':<12}{'runs':>5}{'FPS médio':>12}{'1% low':>10}   vs {ref[0]}")
    for name, n, avg, low in rows:
        print(f"{name:<12}{n:>5}{avg:>12.1f}{low:>10.1f}   {100*(avg/ref[2]-1):+.1f}% / {100*(low/ref[3]-1):+.1f}%")


if __name__ == "__main__":
    main(Path(sys.argv[1] if len(sys.argv) > 1 else "logs"))
