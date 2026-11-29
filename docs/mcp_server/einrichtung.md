# Einrichtung des MCP-Tools für neue Nutzer

Ziel: Das Tool `research_papers` läuft auf einem neuen Rechner und lässt sich aus Claude Desktop (oder Claude Code) aufrufen. Dauer etwa 20–30 Minuten. Geschrieben für die Übungssession am 30.11.2026.

Was **nicht** nötig ist:

- **Voyage-Key:** Ohne `VOYAGE_API_KEY` arbeitet das Tool nur mit BM25 (Regel R6). Für einen ersten Test reicht das.
- **PostgreSQL:** Ohne Datenbank läuft das Tool ohne Cache weiter und meldet „Cache nicht verfügbar“ in `warnings` (R15).
- **Anthropic-API-Key:** Nur für die Messläufe (`evaluation.messlauf`), nicht für das Tool.

Gut zu wissen: Das Tool lädt seit dem 28.11.2026 den Volltext der Paper (HTML-Fassung, sonst PDF; ADR 0006). Der erste Aufruf zu einer Frage dauert deshalb deutlich länger (Rauchtest mit 5 Dokumenten: 16 s; bei 20 Dokumenten geschätzt über eine Minute), eine wiederholte Suche kommt aus dem Cache. Wer nur Titel und Abstract will, startet den Server mit `--abstract-only`.

## 1. Voraussetzungen

| | macOS | Windows |
|---|---|---|
| Python 3.15 | `brew install python@3.15` | Installer von python.org, Haken bei „Add python.exe to PATH“ und „py launcher“ |
| Git | `xcode-select --install` | git-scm.com |
| Claude Desktop | claude.ai/download | claude.ai/download |

Prüfen: `python3.15 --version` (macOS) bzw. `py -3.15 --version` (Windows) zeigt `Python 3.15.x`. Ältere Versionen gehen nicht; macOS bringt ein Python 3.9 mit, das hier **nicht** funktioniert.

## 2. Projekt holen und einrichten

macOS:

```
git clone https://github.com/luca-1893/AlgorithmusProjekt.git
cd AlgorithmusProjekt
python3.15 -m venv .venv
.venv/bin/pip install -r requirements.txt
```

Windows (PowerShell):

```
git clone https://github.com/luca-1893/AlgorithmusProjekt.git
cd AlgorithmusProjekt
py -3.15 -m venv .venv
.venv\Scripts\pip install -r requirements.txt
```

## 3. Prüfen, ob alles läuft

Tests (aus dem Projektordner; ohne Datenbank werden die Storage-, Cache- und Teile der Evaluation-Tests übersprungen, das ist hier in Ordnung):

```
.venv/bin/python -m unittest discover -s src -t src          # macOS
.venv\Scripts\python -m unittest discover -s src -t src      # Windows
```

Erwartet: am Ende `OK` (ggf. mit `skipped=…`).

Server von Hand starten (macOS; Windows analog mit `.venv\Scripts\python` und `$env:PYTHONPATH="src"`):

```
PYTHONPATH=src .venv/bin/python -m mcp_server
```

Der Server wartet dann still auf Eingaben über stdio; das ist richtig. Mit Strg+C beenden.

## 4. In Claude Desktop eintragen

Claude Desktop → Einstellungen → Entwickler → „Konfiguration bearbeiten“ öffnet `claude_desktop_config.json`:

- macOS: `~/Library/Application Support/Claude/claude_desktop_config.json`
- Windows: `%APPDATA%\Claude\claude_desktop_config.json`

Eintrag (Pfade an den eigenen Projektordner anpassen, **absolute** Pfade verwenden):

macOS:

```json
{
  "mcpServers": {
    "recherche": {
      "command": "/Users/<name>/AlgorithmusProjekt/.venv/bin/python",
      "args": ["-m", "mcp_server"],
      "env": {
        "PYTHONPATH": "/Users/<name>/AlgorithmusProjekt/src"
      }
    }
  }
}
```

Windows (Backslashes in JSON doppelt schreiben):

```json
{
  "mcpServers": {
    "recherche": {
      "command": "C:\\Users\\<name>\\AlgorithmusProjekt\\.venv\\Scripts\\python.exe",
      "args": ["-m", "mcp_server"],
      "env": {
        "PYTHONPATH": "C:\\Users\\<name>\\AlgorithmusProjekt\\src"
      }
    }
  }
}
```

Steht in der Datei schon etwas, nur den Block `"recherche": {…}` innerhalb von `"mcpServers"` ergänzen.

Danach Claude Desktop **ganz beenden** (macOS: ⌘Q, Windows: im Infobereich „Beenden“) und neu starten. Im Chat erscheint unter dem Werkzeug-Symbol der Server `recherche` mit einem Tool.

## 5. Testfrage

> A method copies the terms that a cross-encoder treats as decisive in semantic search results into the BM25 query. How much does it raise Recall@100 on Natural Questions?

Erwartet: Claude ruft `research_papers` auf (beim ersten Mal nach Erlaubnis fragen lassen) und zitiert arXiv **2608.00452**, Antwort „von 0,32 auf 0,47“ (Frage F21 aus `docs/evaluation/testfragen.md`). Ohne Voyage-Key steht kein Hinweis zur Vektorsuche in `warnings`; ohne Datenbank steht dort „Cache nicht verfügbar“.

## 6. Optional: Vektorsuche mit Voyage

Eigenen Key bei voyageai.com anlegen (kostenloses Kontingent reicht für Tests); Keys nicht weitergeben. In der Konfiguration unter `"env"` ergänzen:

```json
"VOYAGE_API_KEY": "<eigener-key>"
```

Die Datei liegt nur lokal; sie nicht ins Repo kopieren. Danach Claude Desktop neu starten.

## 7. Optional: Datenbank für den Cache

Ein Dump der Datenbank ist nicht nötig: Der Cache füllt sich mit der ersten Recherche, eine leere Datenbank mit dem Schema reicht. Gespeicherte Suchen gelten 7 Tage (R13).

macOS (siehe README, Abschnitt „Datenbank“):

```
brew install postgresql@18
brew services start postgresql@18
/opt/homebrew/opt/postgresql@18/bin/createdb algorithmusprojekt
/opt/homebrew/opt/postgresql@18/bin/psql -d algorithmusprojekt -f sql/schema.sql
```

Windows: PostgreSQL 18 mit dem Installer von postgresql.org (EDB) installieren, dabei ein Passwort für den Nutzer `postgres` vergeben (braucht Adminrechte). Dann in PowerShell aus dem Projektordner:

```
& "C:\Program Files\PostgreSQL\18\bin\createdb.exe" -U postgres algorithmusprojekt
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -d algorithmusprojekt -f sql/schema.sql
```

Unter Windows findet das Tool die Datenbank nicht von selbst; in der Konfiguration unter `"env"` ergänzen:

```json
"DATABASE_URL": "postgresql://postgres:<passwort>@localhost:5432/algorithmusprojekt"
```

Danach liefert eine wiederholte Frage „Dokumente aus dem Cache“ in `warnings`.

## 8. Firmenrechner

Möglich, aber mit Hürden. Für die Demo am 30.11.2026 nutzen wir deshalb einen Privatrechner.

1. **Richtlinie klären.** Das Tool schickt Anfragen an arXiv und (mit Key) an Voyage, Claude Desktop an Anthropic. Ob das auf dem Firmenrechner erlaubt ist, entscheidet die IT.
2. **Ohne Adminrechte.** Windows: Python-Installer von python.org mit „Install for me only“; Claude Desktop installiert sich pro Nutzer. Alternativ `uv python install 3.15` (installiert Python ins Nutzerverzeichnis). PostgreSQL weglassen, das Tool läuft ohne Cache (R15).
3. **Proxy.** Das Tool nutzt `urllib` und liest die üblichen Umgebungsvariablen. Unter `"env"` ergänzen:

   ```json
   "HTTPS_PROXY": "http://<proxy>:<port>",
   "HTTP_PROXY": "http://<proxy>:<port>"
   ```

   Für pip: `pip install --proxy http://<proxy>:<port> -r requirements.txt`.
4. **Zertifikat bei TLS-Inspektion.** Bricht der Firmen-Proxy HTTPS auf, meldet Python `CERTIFICATE_VERIFY_FAILED`. Das Root-Zertifikat der Firma als `.pem` exportieren (oder von der IT holen) und unter `"env"` setzen: `"SSL_CERT_FILE": "C:\\pfad\\firma-ca.pem"`. Für pip: `--cert C:\pfad\firma-ca.pem`.
5. **Vorher prüfen, ob die Dienste erreichbar sind:**

   ```
   curl -sI "https://export.arxiv.org/api/query?search_query=all:bm25"
   curl -sI https://api.voyageai.com
   ```

   Ist arXiv gesperrt, findet das Tool nichts („research source not reachable“), egal wie es eingerichtet ist.

## 9. Vor der Demo

- Testfrage aus Abschnitt 5 und die Demo-Frage F14 einmal stellen. Volltext ist Standard; der erste Aufruf ohne Cache dauert etwa 1 bis 1,5 Minuten (F14 in den Messläufen: 78–90 s pro Antwort).
- Für die Cache-Demo (gleiche Frage zweimal, „Dokumente aus dem Cache“) muss PostgreSQL laufen (Abschnitt 7). Ohne Datenbank steht dort „Cache nicht verfügbar“.
- Für den Fallback „nur BM25“ einen **ungültigen** Voyage-Key eintragen (z. B. `"VOYAGE_API_KEY": "ungueltig"`) und Claude Desktop neu starten: Voyage antwortet mit HTTP 401, das Tool meldet „Vektorsuche nicht verfügbar, nur BM25“ (R10). Ganz ohne Key gibt es keinen Hinweis (R6).
- Ist es zu langsam: Server ohne Volltext starten, dazu `"args": ["-m", "mcp_server", "--abstract-only"]`.

## Wenn es nicht klappt

| Zeichen | Ursache | Lösung |
|---|---|---|
| `recherche` erscheint nicht in Claude Desktop | Desktop nicht ganz beendet, oder JSON fehlerhaft | ⌘Q bzw. Beenden im Infobereich; JSON z. B. auf jsonlint.com prüfen |
| Server „failed“ in den Einstellungen | falscher Pfad zu `python` oder `src` | Log ansehen: macOS `~/Library/Logs/Claude/mcp-server-recherche.log`, Windows `%APPDATA%\Claude\logs\` |
| `ModuleNotFoundError: fastmcp` | falsches Python (z. B. System-Python 3.9) | `command` muss auf `.venv/…/python` zeigen; Schritt 2 wiederholen |
| `ModuleNotFoundError: mcp_server` | `PYTHONPATH` fehlt oder zeigt nicht auf `src` | absoluten Pfad zu `src` eintragen |
| Tool antwortet „research source not reachable“ | keine Verbindung zu arXiv | Netzwerk/VPN prüfen; arXiv drosselt bei vielen Anfragen kurz hintereinander |
| `CERTIFICATE_VERIFY_FAILED` im Log | Firmen-Proxy bricht HTTPS auf | `SSL_CERT_FILE` setzen (Abschnitt 8) |
| Tool hängt oder meldet „research source not reachable“ nur im Firmennetz | Proxy nicht eingetragen oder arXiv gesperrt | `HTTPS_PROXY` setzen, mit `curl` prüfen (Abschnitt 8) |
| Immer „Cache nicht verfügbar“ unter Windows | `DATABASE_URL` fehlt oder Passwort falsch | `DATABASE_URL` mit Passwort eintragen (Abschnitt 7) |
| In PyCharm läuft nichts | PyCharm nutzt ein anderes Python | Settings → Python Interpreter → `.venv` auswählen |
