"""Kennzahlen der Messläufe vom 29.11.2026 aus den beiden runs.jsonl (je Variante, Sprache und Fragetyp).

Aufruf aus dem Projektordner: python3 messungen/2026-11-29_messlauf/auswertung.py
Kosten sind eine Obergrenze: Cache-Lesezugriffe sind in input_tokens enthalten und werden hier voll berechnet.
"""
import json
import statistics as st
from pathlib import Path

HERE = Path(__file__).resolve().parent
PRICE_IN, PRICE_OUT = 4, 20  # USD je 1 Mio. Tokens, Claude Opus 5.5
ORDER = ["agent_websearch", "bm25_abstract", "hybrid_abstract", "bm25_volltext", "hybrid_volltext"]


def load():
    runs = []
    for path, suffix in [(HERE / "runs.jsonl", "_abstract"), (HERE.parent / "2026-11-29_messlauf_volltext" / "runs.jsonl", "_volltext")]:
        for line in path.read_text(encoding="utf-8").splitlines():
            run = json.loads(line)
            run["group"] = run["variant"] if run["variant"] == "agent_websearch" else run["variant"] + suffix
            run["type"] = "Volltext-Frage" if int(run["nr"][1:]) <= 13 else "Abstract-Frage"
            runs.append(run)
    return runs


def de(value, digits=0):
    """German number format: 12.345 or 19,2."""
    text = f"{value:,.{digits}f}"
    return text.replace(",", "_").replace(".", ",").replace("_", ".")


def row(group, runs):
    n, hits = len(runs), sum(r["found_source"] for r in runs)
    cost = sum(r["input_tokens"] * PRICE_IN + r["output_tokens"] * PRICE_OUT for r in runs) / 1e6
    return (f"| {group} | {n} | {hits}/{n} ({de(100 * hits / n)} %) | {de(st.mean(r['input_tokens'] for r in runs))} | "
            f"{de(st.median(r['input_tokens'] for r in runs))} | {de(st.mean(r['duration_ms'] for r in runs) / 1000, 1)} | "
            f"{de(st.mean(len(r['tool_calls']) for r in runs), 1)} | {de(cost / n, 2)} |")


def table(title, runs):
    print(f"\n### {title}\n")
    print("| Variante | Läufe | Quelle gefunden | Ø Input-Tokens | Median Input-Tokens | Ø Dauer (s) | Ø Tool-Aufrufe | Ø Kosten ($) |")
    print("|---|---|---|---|---|---|---|---|")
    for group in ORDER:
        selected = [r for r in runs if r["group"] == group]
        if selected:
            print(row(group, selected))


if __name__ == "__main__":
    runs = load()
    table("Alle 25 Fragen", runs)
    table("Ohne F10 (Ablehnung durch das Modell in allen Tool-Varianten)", [r for r in runs if r["nr"] != "F10"])
    for key, label in [("type", "Fragetyp"), ("language", "Sprache")]:
        for value in sorted({r[key] for r in runs}):
            table(f"{label}: {value}", [r for r in runs if r[key] == value])
    print("\nAblehnungen (stop_reason refusal):", sorted({(r["nr"], r["group"]) for r in runs if r["stop_reason"] == "refusal"}))
    print("Läufe mit erreichtem Limit von 3 Tool-Aufrufen:", sum(any(c.get("limit_reached") for c in r["tool_calls"]) for r in runs))
