# Leitfragen der Evaluation

Was die Messläufe beantworten sollen. Grundlage ist das Projektziel aus der README: weniger Halluzinationen, weniger Tokens, kürzere Laufzeit. Die Fragen für die Läufe stehen in `testfragen.md`, die Daten in der Tabelle `runs`, die Auswertung macht `kpi_by_variant.sql`.

Die Erfolgskriterien sind **Vorschläge** und müssen vor der Messung festgelegt werden, nicht danach.

| Nr. | Leitfrage | Kennzahl | Vergleich | Erfolgskriterium (Vorschlag) |
|---|---|---|---|---|
| L1 | Spart das Tool Tokens gegenüber der eigenen Websuche des Agenten? | Ø `input_tokens` je Variante | `bm25` und `hybrid` gegen `agent_websearch` | mindestens 50 % weniger Input-Tokens; die Schätzung im Prototyp lag bei 69 % |
| L2 | Findet der Agent mit dem Tool die richtige Quelle mindestens so oft wie ohne? | Trefferquote: Anteil `found_source = true` an den bewerteten Läufen | `bm25` und `hybrid` gegen `agent_websearch` | Trefferquote mit Tool nicht schlechter als ohne |
| L3 | Lohnt sich die Vektorsuche gegenüber BM25 allein? | Trefferquote und Ø `duration_ms` | `hybrid` gegen `bm25` | `hybrid` trifft öfter; der Zeitaufschlag (Voyage) bleibt unter wenigen Sekunden |
| L4 | Wie lange dauert eine Recherche mit Tool? | Ø `duration_ms` | alle drei Varianten | mit Tool nicht langsamer als `agent_websearch` |
| L5 | Ändert sich das Bild zwischen deutschen und englischen Fragen? | L1 und L2 getrennt nach Sprache der Frage | je Variante | kein Einbruch bei deutschen Fragen |
| L6 | Hilft der Volltext gegenüber Titel und Abstract? | Trefferquote bei Fragen mit Fundstelle im Volltext | Volltext-Version gegen Abstract-Version des Tools | bei Volltext-Fragen deutlich höhere Trefferquote |

## Entscheidungen

- **Halluzinationen** werden nicht direkt gemessen; sie lassen sich kaum zuverlässig bewerten. Als Näherung gilt `found_source`: Steht die erwartete Quelle unter den Belegen, ist die Antwort belegt. `runs` bekommt keine weitere Bewertungsspalte.
- **Höchstens 3 Recherche-Aufrufe pro Antwort**, für alle Varianten gleich (entschieden 29.11.2026): Websuche mit `max_uses: 3`, das Tool `research_papers` antwortet ab dem 4. Aufruf nur noch mit „Limit erreicht, antworte jetzt“. Grund: Im ersten Testlauf (F01, Abstract-Version, ohne Limit) rief das Modell das Tool 10- bzw. 6-mal auf, weil die gesuchte Angabe nur im Volltext steht; jeder Schritt zahlt den ganzen Verlauf erneut als Input (214.120 bzw. 79.344 Input-Tokens gegen 40.698 mit Websuche). Ohne Limit misst die Token-Kennzahl vor allem die Hartnäckigkeit des Modells.
- **Reihenfolge:** erst Websuche und Volltext (Produktivstand), danach optional die Abstract-Runde für L6. Volltext-Läufe stehen in `runs` mit dem Präfix „[Volltext]“ vor der Frage.
- **Volltexte innerhalb eines Laufs merken:** Ohne Datenbank-Cache lud jeder der bis zu 3 Tool-Aufrufe einer Antwort alle 20 Paper neu (F01 bm25: 220 s). Jetzt wird jedes Paper pro Lauf höchstens einmal geladen und vor dem nächsten Lauf vergessen; der erste Abruf bleibt also echt gemessen, nur Wiederholungen innerhalb derselben Antwort entfallen.
- **Cache** ist für Messläufe abgeschaltet, damit die Dauer die echte Recherche misst. `runs` braucht deshalb keine Cache-Spalte.

## Offene Punkte

- **L5** braucht die Sprache je Lauf; sie steht in `testfragen.md` und lässt sich über `question` zuordnen, eine eigene Spalte gibt es nicht.
- **L6** braucht zwei Tool-Versionen; geht nur, wenn die Abstract-Version vor dem Umbau auf Volltext gemessen wird.
- Gleiches Modell, gleicher System-Prompt und gleiches `k` für alle Varianten, sonst sind die Zahlen nicht vergleichbar.

## Ergebnis der Messläufe vom 29.11.2026

Details und Tabellen: `messungen/2026-11-29_messlauf/README.md`.

| Nr. | Ergebnis | Kriterium |
|---|---|---|
| L1 | 40–50 % weniger Ø Input-Tokens mit Tool (Abstract-Fragen 55–71 %) | knapp verfehlt: bestes Ergebnis `hybrid` mit Volltext −49,5 % (18.711 gegen 37.086); bei Abstract-Fragen in allen Varianten erfüllt |
| L2 | richtige Quelle: Websuche 25/25, Tool 18–20/25 | nicht erfüllt |
| L3 | `hybrid` 20 bzw. 19 Treffer gegen `bm25` 18; Dauer auf Abstracts +2,7 s | tendenziell ja, bei 25 Fragen nicht belastbar |
| L4 | Abstract 13–16 s gegen 19 s Websuche; Volltext ohne Cache 127–149 s | erfüllt für Abstract, nicht für Volltext ohne Cache |
| L5 | deutsch 69–85 %, englisch 75 % Treffer mit Tool | erfüllt, kein Einbruch |
| L6 | Volltext-Fragen: Volltext 8/13, Abstract 8–9/13 | nicht erfüllt (nur Quelle gemessen, nicht das Detail) |

