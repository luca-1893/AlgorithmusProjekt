# Arbeitsjournal

## 2026-10-10

- Projektziel festgehalten: hybride RAG-Pipeline für die Recherche als MCP-Tool; README und früherer Entwurf im Repo beschrieben andere Algorithmen.
- Kanban-Board als GitHub Project angelegt (Spalten Backlog, Next, In Progress, Review, Done), Karten für die acht Bausteine, die Pflichtabgaben des Hackathons und Milestones für die Phasen 2 bis 6.
- Repo aufgeräumt: README neu geschrieben, `.gitignore` und `docs/` angelegt.
- Flowchart der Pipeline als Entwurf in `Phase2/Flowchart_RAG-Pipeline.drawio` (zwei Seiten: Anfrage, Indexaufbau); Audit und Pseudocode stehen noch aus.
- Entscheidung: kein Token-Budget als Parameter; die Antwortgröße ist durch `k` und die Chunk-Größe begrenzt. Der Knapsack bleibt als Lernübung außerhalb der Pipeline. Flowchart entsprechend umgebaut (MMR als Schleife).
- KPI-Idee festgehalten: Tokenverbrauch derselben Anfrage mit und ohne MCP-Tool messen, Delta als Ersparnis.

## 2026-10-12

- BM25 (Karte #4) als eigenständige Übung begonnen: reines Python, nur Standardbibliothek, ein Mini-Korpus aus drei Einkaufszetteln statt echter Chunks.
- Formeln geklärt und in `docs/bm25/bm25-formelsammlung.md` festgehalten. Wichtigster Unterschied: Termhäufigkeit `f(q,D)` (wie oft im Dokument) gegen Dokumenthäufigkeit `n(q)` (in wie vielen Dokumenten).
- Altes `Phase2/Pseudocode.drawio` (Keyword-Satzfilter) entfernt, es beschrieb einen anderen Algorithmus.
- Tokenizer entworfen, als Pseudocode ausgearbeitet und mit Unittests umgesetzt. Laufzeit O(n), n = Zeichen. Ausgabe ist eine Liste, kein Set, weil `f(q,D)` und `|D|` die Duplikate brauchen.

## 2026-10-13

- Handrechnung für „apfel milch“ mit `k1 = 1.5`, `b = 0.75`: Z1 = 0.694, Z3 = 0.767. Das ist die Referenz für den Score-Test.
- Tokenizer überarbeitet: `casefold` statt `lower` („Strasse“ = „Straße“); Bindestrich und Apostroph verbinden („E-Mail“ → `email`, „don't“ → `dont`); Satzzeichen und Gedankenstriche trennen („and/or“ → `and`, `or`; „10–20“ → `10`, `20`). Regex bewusst vermieden.
- Bekannte Grenzen: Homonyme wie Arm/arm verschmelzen; „baum“ findet „Apfel-Baum“ nicht mehr; „z.B.“ wird zu `z`, `b`. Für eine Vorauswahl vor der Vektorsuche akzeptiert.
- Keine Queue zwischen Tokenizer und Index: Der Code läuft synchron, Aufbau und Abfrage sind getrennte Phasen.

## 2026-10-15

- Invertierter Index `build_index`: Wort → (Dok-ID → Anzahl), dazu Dokumentlängen, N und avgdl. Dok-ID = Position in der Liste; leere Dokumente werden nach dem Tokenisieren übersprungen, die IDs der anderen bleiben stabil. Laufzeit O(T), T = Tokens. `k1` und `b` gehören nicht in den Index, damit man sie ohne Neuaufbau ändern kann.
- IDF mit +1 (Lucene), gleichwertig zu `ln((N + 1) / (df + 0.5))` und nie negativ; begründet in ADR 0003. `compute_idf(df, N)` bekommt nur Zahlen, ein unbekanntes Wort hat df = 0.
- Score in zwei Funktionen: Beitrag eines Worts zu einem Dokument und Score eines Dokuments für die ganze Anfrage. Ergebnis stimmt mit der Handrechnung überein.
- Anfrage nach dem Tokenisieren als Set dedupliziert: Doppelte Schlagwörter sind eher Zufall oder Halluzination.
- `top_m`: nur Dokumente aus den Postings der Anfragewörter sind Kandidaten (Score > 0 automatisch), IDF einmal pro Wort statt pro Dokument, Top-m per Heap mit `(−score, doc_id)` und `nsmallest`, bei Gleichstand die kleinere Dok-ID zuerst. Laufzeit O(P + C · |q| + C · log m) statt O(C · log C) beim kompletten Sortieren.
- Experiment mit k1 und b: k1 steuert, wie sehr Wiederholung zählt, b, wie sehr Länge bestraft wird. Das kurze Dokument mit zweimal „apfel“ überholt das lange mit beiden Wörtern erst ab k1 ≈ 3 und nur bei b > 0; bei b = 0 nie. Dabei Division durch null bei `k1 = 0` gefunden und behoben (`f = 0` ergibt Beitrag 0).
- 51 Unittests, Edge Cases teils mit KI-Hilfe gesammelt. Lehre: Ändert sich eine Designentscheidung, müssen alle Tests gesucht werden, die die alte festhalten.
- Rollen aus Zeitgründen neu verteilt: Luca baut BM25 und schreibt das SQL selbst, die übrigen Module aus dem Flowchart entstehen mit Claude, jeweils mit Pseudocode, Unittests und Review nach jeder Funktion.
- Chunking: `split_into_chunks` mit Pseudocode und 13 Unittests entworfen, wartet auf Review.
- Entscheidungen: Zielversion Python 3.15; Deployment auf eigenem Server; Embeddings über eine API mit Schlüssel (ADR 0001, Anbieter offen); PostgreSQL als Datenbank für Cache, Duplikaterkennung und Messläufe (ADR 0002).
- Quelle: arXiv angebunden (`src/sources/`), zunächst nur Titel und Abstract aus Performance-Gründen. Schlagwörter werden mit OR verknüpft, die Feinauswahl macht BM25.
- Chunking um die Struktur `Chunk` erweitert; Chunks verweisen nur über `document_id` auf ihr Dokument, passend zum geplanten Datenbankschema.
- Vektorsuche (`src/vector_search/`): Cosinus-Ähnlichkeit, Top-k mit begrenztem Min-Heap, Einbetter-Schnittstelle ohne konkreten Anbieter, MMR-Auswahl.
- Ranking (`src/ranking/`): Reciprocal Rank Fusion und Min-Max-Normalisierung. Gewichtung nach Metadaten fehlt noch, die Kriterien legt Luca fest.
- Code ohne Kommentare, nur kurze Docstrings (Lucas Vorgabe); Ausnahme ist mathematischer Code wie BM25, `top_k`, MMR und RRF, dort erklären kurze Kommentare die Formeln.

## 2026-10-16

- BM25 per PR #23 nach `master` gemergt. Die Regel auf `master` sperrte jede Änderung, auch über Pull Requests („Restrict updates“); Luca hat sie entfernt, Löschschutz, Force-Push-Sperre und PR-Pflicht bleiben.
- Übrige Module auf das Niveau des BM25-Moduls gebracht: eine Testklasse pro Funktion, zusätzliche Invarianten- und Randfall-Tests (z. B. Eingabe wird nicht verändert, Top-k stimmt mit vollständiger Sortierung überein), Laufzeit und bekannte Grenzen im Pseudocode, Formelsammlungen mit Handrechnung für Vektorsuche, MMR und RRF.
- Fehler gefunden: Ein Anführungszeichen im Schlagwort hätte die arXiv-Phrase beendet; es wird jetzt entfernt.
- Module zu Paketen gemacht: Jedes `__init__.py` reicht sein Modul weiter, dadurch bleiben die bestehenden Tests unverändert und alle laufen mit `python3 -m unittest discover -s src -t src`.
- Pipeline (`src/pipeline/`): Quelle, Chunking, BM25-Vorauswahl, dann entweder direkt die besten k (ohne Einbetter) oder hybrid mit Vektorsuche, RRF und MMR. Fällt der Einbetter aus, liefert sie BM25-Ergebnisse mit Hinweis. Ausgabe als JSON-fähiges Dict für das MCP-Tool. Ohne Einbetter gegen das echte arXiv getestet: 0,5 s, drei passende Paper.
- Embedding-Anbieter entschieden: Voyage AI (ADR 0001, Nachtrag). `VoyageEmbedder` nur mit Standardbibliothek, Schlüssel aus `VOYAGE_API_KEY`, Modell `voyage-4`. Anfrage und Chunks werden getrennt eingebettet (`input_type`), weil Voyage beide unterschiedlich darstellt. Fehler führen zum BM25-Fallback.
- Erster Lauf gegen arXiv und Voyage („UML, class diagram, semantics“, k = 5, deutsche Frage nach der formalen Semantik von Klassendiagrammen): BM25 allein 0,1 s, hybrid 1,3 s. Hybrid ersetzt „From user requirements to UML class diagram“ durch „A Formal Semantic for UML 2.0 Activity Diagram“, passt also besser zur Frage, obwohl sie deutsch und die Abstracts englisch sind.
- Flowchart auf den umgesetzten Stand gebracht: Frage als optionale Eingabe, Abzweig ohne Einbetter (nur BM25), Kandidaten aus BM25 oder bei null Treffern alle Chunks, Voyage mit getrennter Einbettung von Anfrage und Kandidaten, Fallback auf BM25 bei Einbettungsfehler, RRF und MMR, Ausgabe als JSON mit Hinweisen. Der Schritt „Dokument laden und in Markdown umwandeln“ ist entfallen, weil nur Titel und Abstract verarbeitet werden.
- Python 3.15.0 per Homebrew installiert, virtuelle Umgebung `.venv` im Projekt. Alle 200 Tests laufen auf 3.15; FastMCP 4.1.0 lässt sich installieren und importieren, das MCP-Tool ist damit nicht blockiert.
- Prototyp-Notebook `Phase3/Prototyp.ipynb`: Bausteine einzeln mit den Handrechnungen, die ganze Pipeline gegen arXiv mit 20 Dokumenten (nur BM25: 6 ms ohne Netzwerk; hybrid: 2,7 s inklusive Voyage), Vergleich der Rangfolgen, JSON-Ausgabe, geschätzte Ersparnis von 69 % (5 Chunks statt 20 Abstracts, Zeichen geteilt durch 4) und sechs Fehler- und Sonderfälle. Läuft ohne Schlüssel nur mit BM25 und ohne Internet mit eingebauten Beispieldokumenten. `requirements.txt` angelegt.
- MCP-Server mit FastMCP (`src/mcp_server/`): ein Tool `research_papers(keywords, k, question)`, nur lesend, k zwischen 1 und 20; ungültige Eingaben und Quellenfehler kommen als Tool-Fehler beim Sprachmodell an, der Server läuft weiter. Start über stdio (lokal) oder HTTP (Server). Voyage wird genutzt, wenn der Schlüssel gesetzt ist, sonst nur BM25. Als echter Prozess über stdio getestet: „Wie reduziert RAG Halluzinationen?“ liefert in 2,4 s drei passende Paper. `.mcp.json` trägt das Tool für Claude Code im Projekt ein. Offen: Anmeldung für den HTTP-Betrieb.
- Filter: `SearchFilter` mit Zeitraum, Kategorien und „nur begutachtet“. Zeitraum und Kategorien filtert arXiv selbst (`submittedDate`, `cat:`), „nur begutachtet“ behält nur Paper mit Zeitschriftenverweis oder DOI; dafür wird das Dreifache geholt. Seitenzahl ist kein Filter, weil sie nur unregelmäßig im Kommentarfeld steht. Durchgereicht über Pipeline und MCP-Tool (`published_after`, `peer_reviewed_only`). Live geprüft. Beobachtung: Zwei arXiv-Einträge (1409.6928 und 1409.6919) tragen dieselbe DOI, die DOI eignet sich also zur Duplikaterkennung in der Datenbank.
- PostgreSQL 18.6 lokal per Homebrew eingerichtet, Datenbanken `algorithmusprojekt` und `algorithmusprojekt_test`, Treiber `psycopg` 3.3.6. `src/storage/` baut die Verbindung auf (`DATABASE_URL`) und führt SQL-Dateien aus `sql/` aus; das SQL selbst schreibt Luca, die Anforderungen dafür stehen in `docs/storage/sql-aufgaben.md`.
- Phase-2-Nachzug: `Phase2/Pseudocode.md` mit Eingaben und Parametern, Start- und Endbedingungen, Gesamtalgorithmus, Entscheidungsregeln R1 bis R12, Schleifen S1 und S2, Komplexität und Annahmen. Die Rauten im Flowchart tragen dieselben Nummern. README-Projektstruktur und -Stand aktualisiert, Einrichtung unter Windows ergänzt.

## 2026-10-19

- Cache-Verhalten entschieden und in `Phase2/Pseudocode.md` und das Flowchart übernommen (R13 bis R16): Der Such-Cache gilt 7 Tage, weil täglich neue Paper erscheinen. Dokumente und Embeddings veralten nicht und bleiben unbegrenzt, Embeddings gebunden an Modell und Chunk-Parameter. Ist die Datenbank nicht erreichbar, läuft die Recherche ohne Cache weiter. Umsetzung folgt mit dem SQL.
- DataGrip auf dem Mac installiert; System-Prompt für einen SQL-Tutor-Thread erstellt, weil Luca SQL von Grund auf lernt.
- Messungen aus dem Review von PR #24 lokal nachgestellt (`messungen/2026-10-19_review-pr24/`), die Ergebnisse stimmen mit dem Review überein. ADR 0004 hält zwei Einschränkungen fest: Auf Titel und Abstract sortiert die BM25-Vorauswahl nur Chunks ohne Schlagwort aus, und das Hauptschlagwort bekommt eine IDF nahe null, weil der Korpus nur aus den Treffern besteht. Beides löst erst der Volltext mit Datenbank-Cache.

## 2026-10-20

- SQL-Grundlagen in DataGrip an einer Übungs-Bibliothek (`buch`, `buch2`, `ausleihe`) selbst geschrieben: Tabellen mit passenden Typen, WHERE, ORDER BY, LIMIT, PRIMARY KEY, NOT NULL, UNIQUE, Fremdschlüssel mit `ON DELETE CASCADE`, INNER und LEFT JOIN.
- Erlebt statt gelesen: `= NULL` liefert nie einen Treffer, also `IS NULL`; ein Insert mit mehreren Zeilen scheitert ganz (Atomarität); `CREATE TABLE` überschreibt keine bestehende Tabelle; Werte ohne Anführungszeichen werden gerechnet (`3-930685-28-0` wird zu −930710).
- Übungs-Datenbank korrigiert: Die ersten Tabellen lagen versehentlich in `postgres`; Prüfung ab jetzt mit `SELECT current_database()`. Syntax-Übungen laufen weiter über sqlbolt.com (bis Lektion 12).

## 2026-10-28

- Schema-Entwurf in `docs/storage/schema-entwurf.md` begonnen, Entscheidungen jeweils mit Begründung.
- `documents`: künstliche ID mit `UNIQUE (source, source_id)`, damit weitere Quellen dieselben IDs vergeben können; `source_id` ohne Versionsnummer, weil v1 und v2 dasselbe Paper sind. Eine Zeile ist ein Quell-Eintrag, kein Werk: Die DOI ist deshalb nicht eindeutig, Duplikate findet eine Abfrage mit `GROUP BY … HAVING`.
- Fehlende Werte als `NULL` statt `''`; Autoren und Kategorien als Array, weil arXiv dazu nur Namen und Kürzel liefert (keine Uni, keine ORCID).
- Volltext wird gespeichert, weil die Chunks mit Overlap rund 25 % mehr Platz brauchen (6.000 Wörter ergeben 38 Chunks mit 7.600 Wörtern). Herkunft `html`, `pdf` oder `abstract`; Dokumente ohne Volltext bleiben mit dem Abstract im Cache. Chunk-Parameter stehen am Dokument und werden wie in `split_into_chunks` per `CHECK` geprüft.
- `chunks` mit PK `(document_id, position)` und `CASCADE`; Such-Cache als m:n (`searches`, `search_documents`), Schlagwörter in Python kleingeschrieben und sortiert, gespeichert wird die Reihenfolge von arXiv, kein BM25-Score.

## 2026-10-29

- Entwurf abgeschlossen: `searches` (Zeitraum als `date`, `NULL` heißt keine Grenze; `searched_at` als `timestamptz` von der Datenbank), `runs` mit den Varianten `agent_websearch`, `bm25` und `hybrid` (Vergleich mit einem Agenten, der selbst im Web recherchiert), exakten Tokens und Dauer in ms, `found_source` später bewertet, Startzeitpunkt von Python. `chunk_embeddings` als `real[]` je Chunk und Modell, ohne `pgvector`. Insgesamt 29 Entscheidungen, dazu ein ER-Diagramm (`docs/storage/schema.drawio`) und ein SQL-Cheatsheet (`docs/storage/sql-cheatsheet.md`).
- `documents` in `sql/schema.sql` umgesetzt (IDENTITY, `UNIQUE (source, source_id)`, `CHECK` für Herkunft, Chunk-Parameter und „Volltext fehlt genau bei `origin = 'abstract'`“, `DEFAULT now()` und `'{}'`) und mit acht Testfällen in `sql/uebungen/test_documents.sql` geprüft: Alle Regeln greifen wie geplant.
- Gelernt: Eine Schemaänderung kommt wegen `IF NOT EXISTS` erst nach einem `DROP` an, das nur in der Test-Datenbank und nie in `schema.sql` steht. Gescheiterte Inserts verbrauchen IDENTITY-Nummern. DataGrip bricht beim Ausführen mehrerer Statements nach dem ersten Fehler ab.
- Nächster Schritt: `CHECK`-Regeln benennen, weil Namen wie `documents_check1` in Fehlermeldungen nicht verraten, welche Regel verletzt wurde; danach die übrigen fünf Tabellen. Dabei einheitlich schreiben: Schlüsselwörter durchgehend groß (`NOT NULL`, `DEFAULT`, `CHECK`), kein Leerzeichen vor Kommas, jedes Statement mit `;` abschließen.

## 2026-11-02

- `documents` auf einheitlichen Stil gebracht (Schlüsselwörter groß, Namen klein, `;` am Ende) und alle Constraints benannt: `documents_invalid_origin`, `…_chunk_size`, `…_overlap`, `…_full_text` und `documents_source_unique`. Mit Tabellennamen als Präfix, weil Index-Namen im ganzen Schema eindeutig sein müssen. Die acht Testfälle erneut ausgeführt; die Fehlermeldungen nennen jetzt die verletzte Regel.
- `chunks` und `chunk_embeddings` begonnen. Erkannt: Der Fremdschlüssel von `chunk_embeddings` muss über `(document_id, position)` auf `chunks` zeigen, weil `position` allein keinen Chunk identifiziert; ein zusätzlicher Verweis auf `documents` ist überflüssig, das Löschen läuft über die Kette `documents` → `chunks` → `chunk_embeddings`.
- Session bei Müdigkeit bewusst beendet statt Leichtsinnsfehler zu machen; Stand als Parknotiz festgehalten.

## 2026-11-04

- `chunks` fertiggestellt: Primärschlüssel `(document_id, position)` als benannte Zeile, Fremdschlüssel auf `documents (id)` mit `CASCADE`, `chunks_invalid_position` (ab 0) und `chunks_invalid_text`. Leere Texte sind verboten (E30), weil `NOT NULL` einen leeren String durchlässt und ein leerer Chunk BM25 und die Einbettung nur stört.
- Elf Testfälle in `sql/uebungen/test_chunks.sql`, alle wie vorhergesagt: gleiche Position in verschiedenen Dokumenten erlaubt, Duplikat, negative Position, fehlendes Dokument, fehlende Werte, leerer Text und das Mitlöschen beim Löschen eines Dokuments.
- Gelernt: Ein `CHECK` beschreibt, was gelten soll, nicht den Fehlerfall; `<>` ist ein Operator zwischen zwei Werten; Anführungszeichen gehören zur Schreibweise, nicht zum Wert.
- Offen: `schema.sql` läuft als Ganzes noch nicht, weil der Entwurf für `chunk_embeddings` darin steht. Nächster Schritt: `chunk_embeddings` reparieren und die Datei zweimal komplett ausführen.

## 2026-11-05

- `chunk_embeddings` fertiggestellt: Primärschlüssel `(document_id, position, model)`, ein Fremdschlüssel über `(document_id, position)` auf `chunks` mit `CASCADE`. Auf die Spalten wird verwiesen, nicht auf den Namen der Regel; Postgres braucht dort nur einen passenden Primärschlüssel oder `UNIQUE`.
- Leere Vektoren (E31) und leere Modellnamen (E32) verboten, konsistent zu E30. Die Vektorlänge bleibt ungeprüft (E29), weil sie vom Modell abhängt. `'{}'` ist das leere Array, `''` der leere Text.
- Zwölf Testfälle in `sql/uebungen/test_chunk_embeddings.sql`, alle wie vorhergesagt, darunter der Fall, dass Dokument und Position je für sich existieren, die Kombination aber nicht, und das Löschen über die ganze Kette `documents` → `chunks` → `chunk_embeddings`. Ein erster Fehlschlag lag an leeren Testdaten, nicht am Schema.
- `schema.sql` läuft jetzt als ganze Datei; drei von sechs Tabellen sind fertig.

## 2026-11-14

- Bestandsaufnahme vor Phase 5 (16.11.) und Pitch (30.11.): Issues, Board, Review-Kommentare an PR #24 und lokaler Stand abgeglichen. 240 Unittests grün.
- Lokale Datenbank auf dem Mac nachgezogen: `schema.sql` in `algorithmusprojekt` (war leer) und `algorithmusprojekt_test` (hatte nur 3 von 6 Tabellen) eingespielt, je zweimal hintereinander ohne Fehler; beide Schemas sind jetzt identisch.
- Rauchtest aller 11 SQL-Dateien über `load_sql` und psycopg (Transaktion zurückgerollt): 10 laufen, `insert_chunks.sql` scheitert mit `function unnest(unknown) is not unique`, weil psycopg eine Liste von Strings ohne Typ schickt. Lösung liegt bei Luca (SQL), z. B. ein Cast auf `text[]`.

## 2026-11-15

- `storage.py` fertiggestellt: je SQL-Datei eine Funktion (Dokumente, Chunks, Vektoren, Such-Cache, Messläufe, KPI), Pseudocode in `docs/storage/storage-pseudocode.md`, 23 neue Tests gegen die Test-Datenbank, jeder in einer zurückgerollten Transaktion. 5 davon sind rot, bis `insert_chunks.sql` den Parameter in `text[]` umwandelt; mit dem Cast laufen alle 30.
- Phase 4: `Phase4/Testdokumentation.md` mit Kategorien, Coverage (95 %, Algorithmus-Module 100 %), je 7–8 ausgewählten Normal-, Rand- und Fehlerfällen mit live berechnetem Output und Abweichungsanalyse; `Phase4/Testkatalog.md` listet alle 264 Tests und wird von `Phase4/testkatalog.py` erzeugt.
- Phase 5: Limitationen in `Phase5/Reflexion.md` ausführlich ausgeschrieben (Was, Beleg, Warum, Bedeutung, Stand, Lösung). Für Luca: `docs/storage/aufgaben-2026-11-15.md` mit dem `insert_chunks`-Bug, `EXPLAIN ANALYZE` und der fehlenden `find_documents.sql`.
- Nachmittags die SQL-Aufgaben im Auftrag von Luca erledigt: `insert_chunks.sql` wandelt den Parameter jetzt in `text[]` um, damit sind alle Storage-Tests grün. `EXPLAIN ANALYZE` auf `find_cached_search` mit 50.000 Suchen: Seq Scan ≈ 3,3–4,0 ms, mit Index `searches_keywords_searched_at (keywords, searched_at DESC)` ≈ 0,025 ms; Schreiben kostet etwa 2–3 µs mehr pro Zeile (ADR 0005). Neu: `find_documents.sql` und `storage.find_documents`, die Reihenfolge der IDs übernimmt Python. 269 Tests grün, Coverage 96 %.
- Ein Agent hat 25 Messfragen plus 4 Ersatzfragen entworfen (`docs/evaluation/messfragen-entwurf.md`), alle gegen die arXiv-API geprüft; Luca wählt aus.
- Cache R13–R15 umgesetzt: `CachedSource` (`src/cache/`) schaltet die Datenbank vor arXiv, die Pipeline reicht Hinweise der Quelle in `warnings` weiter, der MCP-Server nutzt den Cache standardmäßig. Live gemessen mit derselben Anfrage: 3,5 s ohne, 1,7 s mit Cache; danach 20 Dokumente und 1 Suche in der Arbeits-DB. Beim Testen gefunden: Eine leere ID-Liste ließ `insert_search.sql` scheitern (Cast auf `integer[]`); leere Ergebnisse werden jetzt gar nicht gespeichert (C9). 285 Tests grün, Coverage 96 %.
- Abends R16 umgesetzt, weil `chunks` und `chunk_embeddings` trotz Voyage-Aufrufen leer blieben: `CachedSource` speichert jetzt auch die Chunks (nur wenn sich ihre Texte geändert haben, sonst löschte `CASCADE` die Vektoren, C10), `CachedEmbedder` schaltet sich vor Voyage und bettet nur Chunks ein, deren Text noch keinen Vektor hat; die Frage wird nie gecacht. Neue SQL-Dateien `find_embeddings_by_text.sql` und `insert_embedding_by_text.sql`, Hash-Index auf `chunks.text`. Live: erster Aufruf 22 Chunks an Voyage (2,3 s), zweiter nur die Frage (0,3 s). 303 Tests grün, Coverage 97 %.
- Messfragen festgelegt: Luca übernimmt alle 25 aus dem Entwurf, die Tabelle steht jetzt in `docs/evaluation/testfragen.md`. Für den Pitch: F01, F06, F14, F21, optional F20 als Risiko-Beispiel. Offen vor der Messung: Bewertung von Teiltreffern und gerundeten Zahlen.
- Messskript `src/evaluation/messlauf.py`: jede Frage in `agent_websearch` (Websuche der Claude API), `bm25` und `hybrid` (Tool `research_papers` mit denselben Parametern wie der MCP-Server, ohne Cache), Tokens über alle Schritte summiert, `found_source` automatisch aus der Antwort, Antworten zusätzlich in `messungen/<datum>_messlauf/runs.jsonl`. Probelauf `--probe` ohne API und arXiv, markiert mit „[Probe]“. Die Tests fanden zwei Fehler: eine längere arXiv-ID zählte als Treffer, und ein Fehler beim Anlegen des API-Clients brach den ganzen Lauf ab. Probelauf in der Arbeits-DB geprüft und wieder gelöscht. Klicktest-Anleitung `Phase4/Klicktest-runs.md`, README auf den Stand gebracht. 325 Tests grün, Coverage 97 %. Der echte Lauf folgt am 16.11. (braucht `ANTHROPIC_API_KEY`).

## 2026-11-23

- Stand nach der Besprechung: PR #24 bis #27 sind gemergt, `runs` hat noch keine echten Läufe (auf dem Mac fehlt `ANTHROPIC_API_KEY`), PR #28 (README von Sandra) wartet auf ein Review.
- Board aufgeräumt: elf Karten aus Review nach Done, die zugehörigen Issues und #3 geschlossen. Messläufe (#6) und Pitch (#17) stehen in In Progress, im Backlog liegen UML (#2), Doku (#7) und die Knapsack-Übung (#10).
- Einrichtungsanleitung für neue Nutzer (`docs/mcp_server/einrichtung.md`) für die Übungssession am 30.11.: venv, Claude Desktop auf macOS und Windows, Testfrage F21, Fehlersuche. Ohne Voyage-Key läuft das Tool mit BM25, ohne Datenbank ohne Cache.
- Nächster Schritt: Key einrichten, Bewertung der Teiltreffer festlegen, Messläufe bis 27.11.


## 2026-11-28

- Volltext umgesetzt (Entscheidung von Luca, umgesetzt von Claude auf dem Branch `volltext`, noch nicht gemergt, weil die Abstract-Messläufe laufen): `ArxivSource(full_text=True)` lädt pro Paper die HTML-Fassung von `export.arxiv.org`, sonst das PDF mit `pypdf`, sonst bleibt das Abstract mit Hinweis in `warnings` (neue Regel R17, ADR 0006, `src/sources/fulltext.py`). Anfragen laufen nacheinander mit 3,1 s Abstand; HTTP 429/503 wird mit 5, 10, 20 s Wartezeit wiederholt, danach bleiben die übrigen Dokumente des Aufrufs beim Abstract.
- `Document` trägt jetzt `origin` und `full_text`; `document.text` ist Titel plus Volltext, wenn einer vorliegt, die Pipeline bleibt unverändert. Der Cache speichert beides und lädt bei einer gespeicherten Suche nur die Dokumente nach, die noch als Abstract vorliegen (C8, C14–C16). Am Schema hat sich nichts geändert.
- MCP-Server: Volltext standardmäßig an, `--abstract-only` schaltet ihn aus. Messlauf: ohne Option unverändert (Abstract, ohne Cache), mit `--volltext` Volltext ohne Cache, Frage in `runs` mit „[Volltext]“ markiert, Log unter `<datum>_messlauf_volltext/`.
- Live-Rauchtest (`["BM25", "information retrieval"]`, 5 Dokumente, nur BM25, lokale Arbeits-DB): erster Abruf 15,9 s, gleiche Suche aus dem Cache 0,1 s, Abstract ohne Cache 0,3 s; 5 × HTML, 278 Chunks. Gefunden und behoben: Die aktuelle LaTeXML-Ausgabe gibt `<article>` die Klasse `ltx_authors_1line`, der Teilstring-Vergleich aus dem Messskript übersprang dadurch den ganzen Text (alle Paper fielen auf PDF zurück, 32,5 s); `pypdf` liefert NUL-Zeichen, die PostgreSQL ablehnt, deshalb meldete der erste Lauf „Cache nicht verfügbar“.
- 390 Tests grün, 0 übersprungen, Coverage 97 % (`fulltext.py` und `cache` 100 %).
- Gelernt: Fail-open versteckt Fehler gut. Beide Bugs hätten ohne den Live-Test nur als Hinweis bzw. langsamer PDF-Rückfall ausgesehen, nicht als Absturz.
- Nächster Schritt: nach den Abstract-Messläufen mergen, dann Messlauf mit `--volltext` (Leitfrage L6). Offen für Luca: Zeitlimit pro Tool-Aufruf, Anzahl Dokumente im Volltext-Modus, eine SQL-Abfrage „Dokumente nach arXiv-ID“ für die Wiederverwendung über Suchen hinweg.

## 2026-11-29

- Erster echter Testlauf F01 auf dem Mac (Abstract, ohne Limit): Websuche 40.698 Input-Tokens, bm25 214.120 (10 Tool-Aufrufe bis zum Iterationslimit), hybrid 79.344 (6 Aufrufe); Quelle in allen drei gefunden. Ursache: F01 ist eine Volltext-Frage, das Modell sucht das Detail immer weiter. Belegt L3, hätte die Messung aber verteuert (Hochrechnung ca. 65 $).
- Entscheidung: höchstens 3 Recherche-Aufrufe pro Antwort für alle Varianten (Websuche `max_uses`, Tool mit Limit-Antwort), Reihenfolge Websuche → Volltext → optional Abstract. Festgehalten in `docs/evaluation/leitfragen.md`.
- `messungen/messlauf_starten.sh` führt alle Runden mit Rückfragen aus und exportiert `runs` als CSV; Trockenlauf mit `MESSLAUF_PROBE=1`.
- Abends alle Messläufe auf dem Mac: 25 × Websuche, 50 × Tool auf Abstracts, 50 × Tool mit Volltext, Kosten höchstens etwa 14 $. Ergebnis: 40–50 % weniger Input-Tokens mit Tool, aber richtige Quelle nur in 72–80 % statt 100 % der Fälle; Volltext trifft nicht öfter als Abstract. Fehlschläge liegen an der arXiv-Suche (gesuchtes Paper nicht unter den Treffern), F10 wird in allen Tool-Varianten vom Modell abgelehnt. Auswertung in `messungen/2026-11-29_messlauf/`, eingetragen in Reflexion (L3, L5, L6) und Leitfragen.

- Review des Stands vom 29.11. (Claude): Messdaten konsistent (CSV = JSONL in allen 125 Läufen, Tabellen in `messungen/2026-11-29_messlauf/README.md` reproduzierbar), 397 Tests grün, 0 übersprungen, Coverage 97 %. Kein Fehler im neuen Code gefunden.
- Foliendeck nachgezogen: Folie 18 (397 Tests: 179 / 145 / 73), 20 (mcp_server 79 %), 25 (5 Varianten), 17 (Fallback-Demo braucht einen ungültigen Voyage-Schlüssel, ohne Schlüssel gibt es keinen Hinweis, R6), 13 (Hinweis nur bei R10); Sprechernotizen zu Volltext im Tool, Commit-Zahlen und Demo-Dauer aktualisiert. Testkatalog neu erzeugt (390 → 397), Testdokumentation angepasst.
- Gelernt: Die Folien sind Bilder ohne Quelldatei im Repo; jede Zahl im Deck muss beim nächsten Stand von Hand nachgezogen werden.
- Offen für Luca: Bewertung der Leitfragen L1–L6 auf eine Folie bringen? L1 ist mit −49,5 % streng genommen knapp verfehlt. Leitfragen L1–L6 und Limitationen L1–L10 tragen dieselben Kürzel.
- Folie 22 bekommt auf Lucas Wunsch eine Spalte „Ergebnis“: L1 knapp verfehlt (−49,5 %), L2 verfehlt, L3 erfüllt, L4 teils, L5 erfüllt, L6 verfehlt. L1 in `leitfragen.md` und Reflexion entsprechend korrigiert (vorher „erfüllt“ für `hybrid` mit Volltext), Nachtrag im Mess-README. Das ist der finale Folienstand für den Pitch.
- Einrichtung für die Demo: Die Demo läuft am 30.11. auf dem Privatrechner eines Kommilitonen, weil der Mac mini nicht transportabel ist. `docs/mcp_server/einrichtung.md` ergänzt um PostgreSQL unter Windows (mit `DATABASE_URL`), einen Abschnitt Firmenrechner (Richtlinie, ohne Adminrechte, Proxy, Zertifikat, Erreichbarkeit prüfen) und eine Checkliste vor der Demo. Ein Dump der Datenbank ist nicht nötig: Der Cache der Arbeitsdatenbank war leer, in `runs` stehen nur die Messläufe, die schon in `messungen/` liegen.
- Aufgeräumt: Karte #6 (Evaluation) erledigt und geschlossen; #2 (UML), #7 (arc42) und #10 (Knapsack-Übung) als nicht umgesetzt geschlossen, sie waren eigene Ziele, keine Pflichtabgaben. Offen bleibt nur #17 bis nach dem Pitch. In der Reflexion „Offen bis zum Pitch“ abgehakt, die offenen Punkte stehen jetzt unter „Nach dem Pitch“ (wie Ausblick auf Folie 31).
- Nächster Schritt: Demo-Rechner des Kommilitonen nach `docs/mcp_server/einrichtung.md` einrichten und die Demo einmal komplett durchspielen.

## 2026-11-30

- Pitch-Tag: Eine Testfrage über `research_papers` scheiterte zweimal an arXiv (Timeout, dann HTTP 429). Genau der Fall, den die Demo abfangen muss.
- Neue ausgeblendete Folie 18 „Plan B: gespeicherte Antwort des Tools“ direkt hinter der Live-Demo: echter, gespeicherter Lauf in Claude Code (Frage nach Problemen von RAG-Systemen mit mehreren Quellen, sechs Problemfelder mit arXiv-Links). Im Präsentationsmodus mit „18“ + Enter aufrufbar, sonst übersprungen. Sprechernotizen zu Folie 17 und 18 ergänzt (ohne Cache-Treffer ist ein arXiv-Ausfall ein Fehler, R2).
- Gelernt: Kopfzeile der Bildfolien lässt sich ohne Quelldatei rekonstruieren (Median über alle Folien, Titeltext maskiert).
- Nächster Schritt: Pitch halten; Plan B nur bei arXiv-Ausfall.
