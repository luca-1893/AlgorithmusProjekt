# Messläufe vom 29.11.2026

Durchgeführt von Luca auf dem Mac mit `bash messungen/messlauf_starten.sh` (Stand `262b236`). Modell Claude Opus 5.5, adaptives Denken, gleicher System-Prompt für alle Varianten, ohne Datenbank-Cache, **höchstens 3 Recherche-Aufrufe pro Antwort** (Websuche `max_uses: 3`, Tool mit Limit-Antwort; Entscheidung in `docs/evaluation/leitfragen.md`). 25 Fragen aus `docs/evaluation/testfragen.md`: F01–F13 haben die Antwort nur im Volltext, F14–F25 im Abstract; 13 deutsch, 12 englisch.

## Dateien

| Datei | Inhalt |
|---|---|
| `runs.jsonl` | 75 Läufe: `agent_websearch`, `bm25` und `hybrid` auf Abstracts, mit Antworten und Tool-Aufrufen |
| `../2026-11-29_messlauf_volltext/runs.jsonl` | 50 Läufe: `bm25` und `hybrid` mit Volltext |
| `runs.csv` | Export der Tabelle `runs` (128 Zeilen; die Zeilen 6–8 sind der erste Testlauf **ohne** Limit und gehören nicht zur Auswertung) |
| `runs_ohne_limit.json`, `runs_test_f01.jsonl`, `../2026-11-29_messlauf_volltext_test_f01/` | Testläufe von F01 vor den Änderungen, als Beleg (Journal 29.11.) |
| `auswertung.py` | erzeugt die Tabellen unten aus den beiden `runs.jsonl` |

`found_source` heißt: Die erwartete arXiv-ID steht in der Antwort. Das ist eine Näherung für „belegte Antwort“, keine Prüfung, ob die Antwort inhaltlich stimmt (L6). Die Kosten sind eine Obergrenze, weil Cache-Lesezugriffe in `input_tokens` enthalten sind und voll berechnet werden. Die Gesamtkosten aller 125 Läufe lagen damit bei höchstens etwa 14 $.

## Ergebnisse

### Alle 25 Fragen

| Variante | Läufe | Quelle gefunden | Ø Input-Tokens | Median Input-Tokens | Ø Dauer (s) | Ø Tool-Aufrufe | Ø Kosten ($) |
|---|---|---|---|---|---|---|---|
| agent_websearch | 25 | 25/25 (100 %) | 37.086 | 33.777 | 19,2 | 0,0 | 0,17 |
| bm25_abstract | 25 | 18/25 (72 %) | 21.249 | 24.303 | 13,2 | 2,7 | 0,10 |
| hybrid_abstract | 25 | 20/25 (80 %) | 21.719 | 22.272 | 15,9 | 2,6 | 0,10 |
| bm25_volltext | 25 | 18/25 (72 %) | 22.266 | 16.845 | 148,8 | 2,6 | 0,11 |
| hybrid_volltext | 25 | 19/25 (76 %) | 18.711 | 11.955 | 127,2 | 2,2 | 0,09 |

### Ohne F10 (Ablehnung durch das Modell in allen Tool-Varianten)

| Variante | Läufe | Quelle gefunden | Ø Input-Tokens | Median Input-Tokens | Ø Dauer (s) | Ø Tool-Aufrufe | Ø Kosten ($) |
|---|---|---|---|---|---|---|---|
| agent_websearch | 24 | 24/24 (100 %) | 37.784 | 33.983 | 19,5 | 0,0 | 0,17 |
| bm25_abstract | 24 | 18/24 (75 %) | 22.100 | 24.351 | 13,7 | 2,8 | 0,11 |
| hybrid_abstract | 24 | 20/24 (83 %) | 22.408 | 26.438 | 16,0 | 2,7 | 0,11 |
| bm25_volltext | 24 | 18/24 (75 %) | 22.068 | 15.421 | 146,2 | 2,5 | 0,11 |
| hybrid_volltext | 24 | 19/24 (79 %) | 19.456 | 12.326 | 132,4 | 2,3 | 0,09 |

### Fragetyp: Abstract-Frage

| Variante | Läufe | Quelle gefunden | Ø Input-Tokens | Median Input-Tokens | Ø Dauer (s) | Ø Tool-Aufrufe | Ø Kosten ($) |
|---|---|---|---|---|---|---|---|
| agent_websearch | 12 | 12/12 (100 %) | 29.715 | 21.309 | 16,3 | 0,0 | 0,14 |
| bm25_abstract | 12 | 10/12 (83 %) | 10.881 | 5.322 | 8,8 | 1,7 | 0,06 |
| hybrid_abstract | 12 | 11/12 (92 %) | 8.689 | 5.130 | 10,2 | 1,4 | 0,05 |
| bm25_volltext | 12 | 10/12 (83 %) | 13.496 | 5.498 | 110,3 | 1,7 | 0,07 |
| hybrid_volltext | 12 | 11/12 (92 %) | 11.282 | 5.514 | 110,4 | 1,6 | 0,06 |

### Fragetyp: Volltext-Frage

| Variante | Läufe | Quelle gefunden | Ø Input-Tokens | Median Input-Tokens | Ø Dauer (s) | Ø Tool-Aufrufe | Ø Kosten ($) |
|---|---|---|---|---|---|---|---|
| agent_websearch | 13 | 13/13 (100 %) | 43.891 | 37.128 | 21,9 | 0,0 | 0,20 |
| bm25_abstract | 13 | 8/13 (62 %) | 30.819 | 30.691 | 17,3 | 3,6 | 0,14 |
| hybrid_abstract | 13 | 9/13 (69 %) | 33.747 | 35.103 | 21,2 | 3,8 | 0,16 |
| bm25_volltext | 13 | 8/13 (62 %) | 30.362 | 35.800 | 184,3 | 3,4 | 0,14 |
| hybrid_volltext | 13 | 8/13 (62 %) | 25.568 | 34.562 | 142,7 | 2,8 | 0,12 |

### Sprache: de

| Variante | Läufe | Quelle gefunden | Ø Input-Tokens | Median Input-Tokens | Ø Dauer (s) | Ø Tool-Aufrufe | Ø Kosten ($) |
|---|---|---|---|---|---|---|---|
| agent_websearch | 13 | 13/13 (100 %) | 37.489 | 33.777 | 19,8 | 0,0 | 0,17 |
| bm25_abstract | 13 | 9/13 (69 %) | 21.247 | 24.303 | 15,5 | 2,9 | 0,10 |
| hybrid_abstract | 13 | 11/13 (85 %) | 26.566 | 32.682 | 18,0 | 3,0 | 0,13 |
| bm25_volltext | 13 | 9/13 (69 %) | 28.017 | 35.800 | 179,1 | 3,0 | 0,13 |
| hybrid_volltext | 13 | 10/13 (77 %) | 23.750 | 16.519 | 161,9 | 2,7 | 0,11 |

### Sprache: en

| Variante | Läufe | Quelle gefunden | Ø Input-Tokens | Median Input-Tokens | Ø Dauer (s) | Ø Tool-Aufrufe | Ø Kosten ($) |
|---|---|---|---|---|---|---|---|
| agent_websearch | 12 | 12/12 (100 %) | 36.650 | 29.492 | 18,5 | 0,0 | 0,17 |
| bm25_abstract | 12 | 9/12 (75 %) | 21.251 | 17.308 | 10,7 | 2,4 | 0,10 |
| hybrid_abstract | 12 | 9/12 (75 %) | 16.468 | 5.178 | 13,7 | 2,2 | 0,08 |
| bm25_volltext | 12 | 9/12 (75 %) | 16.037 | 5.607 | 115,9 | 2,1 | 0,08 |
| hybrid_volltext | 12 | 9/12 (75 %) | 13.251 | 5.456 | 89,7 | 1,8 | 0,06 |

Ablehnungen (stop_reason refusal): [('F10', 'bm25_abstract'), ('F10', 'bm25_volltext'), ('F10', 'hybrid_abstract'), ('F10', 'hybrid_volltext')]
Läufe mit erreichtem Limit von 3 Tool-Aufrufen: 43

## Einordnung

- **Tokens (L1):** Mit Tool sinken die Input-Tokens im Schnitt um 40–50 % gegenüber der eigenen Websuche (37.086 → 18.711 bis 22.266), im Median um 28–65 %. Am deutlichsten bei Fragen, deren Antwort im Abstract steht: 29.715 → 8.689 bis 13.496 (−55 bis −71 %). Das Ziel „mindestens 50 % weniger“ erreicht nur `hybrid_volltext` über alle Fragen (−50 %), bei Abstract-Fragen alle Tool-Varianten.
- **Richtige Quelle (L2):** Die Websuche findet die erwartete Quelle in 25 von 25 Fällen, das Tool in 18–20 von 25 (72–80 %). Das Kriterium „mit Tool nicht schlechter“ ist **nicht erfüllt**. Die Fehlschläge liegen fast alle bei der Quelle, nicht beim Ranking: Bei F02, F13 und F24 schreiben alle Tool-Varianten, dass sie keine passende Arbeit gefunden haben; das gesuchte Paper kam also nicht unter die 20 arXiv-Treffer. Eine wahrscheinliche Ursache: Die arXiv-Suche verknüpft die Schlagwörter mit ODER, allgemeine Begriffe verdrängen dann das gesuchte Paper (Vermutung, nicht einzeln geprüft).
- **Ablehnungen:** F10 (Toxizität von Agrochemikalien für Honigbienen) wurde in allen vier Tool-Varianten vom Modell abgelehnt (`stop_reason: refusal`), mit Websuche nicht. Ohne F10 liegt das Tool bei 75–83 %.
- **Vektorsuche (L3):** `hybrid` trifft etwas öfter als `bm25` (20 gegen 18 auf Abstracts, 19 gegen 18 mit Volltext) und braucht mit Volltext weniger Tokens; der Unterschied ist bei 25 Fragen klein.
- **Dauer (L4):** Auf Abstracts ist das Tool schneller als die Websuche (13–16 s gegen 19 s). Mit Volltext dauert ein Lauf 127–149 s, weil das Messskript ohne Datenbank-Cache jedes Paper beim ersten Abruf herunterlädt (arXiv-Drosselung, 3 s Pause). Im Betrieb mit Cache entfällt das bei wiederholten Suchen; der erste Abruf bleibt langsam.
- **Sprache (L5):** Kein Einbruch bei deutschen Fragen; `hybrid` trifft auf Deutsch sogar öfter (85 % auf Abstracts), weil die Frage eingebettet wird.
- **Volltext gegen Abstract (L6):** Bei den Volltext-Fragen trifft der Volltext **nicht** öfter (62 % gegen 62–69 %). Die Quelle ist dort meist schon gefunden; was fehlt, ist das Paper selbst in der arXiv-Trefferliste. `found_source` misst nicht, ob die Antwort das Detail aus dem Volltext richtig wiedergibt; das wäre eine Stichprobe von Hand gegen die Referenzantworten.
- **Kein Raten:** In den gesichteten Fehlschlägen (F01, F02, F12, F13, F24) sagt das Modell mit Tool offen, dass es die Arbeit oder das Detail nicht gefunden hat, und nennt keine erfundene Quelle. Umgekehrt heißt `found_source = true` nicht, dass das Detail beantwortet ist: Bei F01 (`hybrid`, Abstract) und F12 (`bm25`, Abstract) ist die Quelle genannt, die Antwort sagt aber, dass die gesuchte Zahl im Abstract fehlt. Systematisch ausgezählt ist das nicht.
- **Limit:** In 43 von 100 Tool-Läufen wurde das Limit von 3 Aufrufen erreicht, vor allem bei Volltext-Fragen.

## Was daraus folgt

1. Die größte Lücke ist die Quelle, nicht der Algorithmus: bessere arXiv-Anfragen (Schlagwörter mit UND bzw. Phrasen gewichten, mehrere Anfragen zusammenführen) oder eine zweite Quelle.
2. Für den Pitch ehrlich formulieren: „spart rund 40–50 % Input-Tokens und ist auf Abstracts schneller, findet die richtige Quelle aber seltener als die Websuche (72–80 % gegen 100 %)“.
3. Inhaltliche Richtigkeit bei Volltext-Fragen per Stichprobe prüfen, bevor man „Volltext ist besser“ behauptet.

**Nachtrag 29.11.2026 (Review):** Unter „Tokens (L1)“ ist `hybrid_volltext` mit −50 % gerundet; genau sind es −49,5 % (18.711 gegen 37.086). Das Ziel „mindestens 50 %“ ist über alle Fragen damit knapp verfehlt (so jetzt in `docs/evaluation/leitfragen.md`, `Phase5/Reflexion.md` und auf Folie 22).
