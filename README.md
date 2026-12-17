# calendar-mcp

Ein MCP-Server, mit dem Claude Code (oder ein anderer MCP-Client) **deinen echten Apple-Kalender** bedienen kann: Termine auflisten, suchen, lesen, anlegen, ändern, löschen und freie Zeiten finden. Gebaut wie der [Safari-MCP](https://github.com/rj6zs826fn-web/safari-mcp).

> Teil einer Familie lokaler Mac-MCPs: [Safari-MCP](https://github.com/rj6zs826fn-web/safari-mcp) · [Mail-MCP](https://github.com/rj6zs826fn-web/mail-mcp) · [Kontakte-MCP](https://github.com/rj6zs826fn-web/contacts-mcp). Alle laufen allein über `python3 server.py on 30`; bequemer schaltest du sie mit [AppVol](https://github.com/rj6zs826fn-web/appvol) über die Notch.

- **Spart Tokens:** eine Zeile pro Termin (`id | Zeit | Kalender | Titel | Ort`). Mit `cal_batch` laufen mehrere Schritte in einem Aufruf.
- **Schlank:** Python-Standardbibliothek, kein Netzwerk-Port, keine Pakete.

### Schnell machen (empfohlen)
Ohne Kalender-Vollzugriff liest der Server über die Skript-Schnittstelle von Kalender, und die ist **sehr langsam** (alle Kalender laden dauert Minuten). Mit Vollzugriff liest er über EventKit, ohne Wartezeit:

**Systemeinstellungen → Datenschutz & Sicherheit → Kalender → Claude → „Voller Zugriff“**, danach Claude neu starten. Prüfen mit `python3 ~/mcp/calendar/server.py selftest` (aus einer Claude-Sitzung): Es muss „EventKit aktiv“ erscheinen. Die Freigabe gilt je App: Aus dem Terminal heraus braucht das Terminal sie selbst.

Der EventKit-Weg ist **noch ungetestet** (Entwicklung ohne Vollzugriff).

### Sicherheit
Einladungen und Notizen stammen oft von anderen und können versteckte Anweisungen enthalten (Prompt Injection). Deshalb gilt:
- **Zeitschalter:** Der Server arbeitet nur, wenn **du** ihn einschaltest (`on 30`). Die KI soll ihn nie selbst einschalten.
- **Keine Einladungen:** `cal_create` kennt keine Teilnehmer. Termine mit Teilnehmern werden nur mit `notify_attendees=true` geändert oder gelöscht, gedacht nur für deine ausdrückliche Bitte.
- **Keine Serien löschen:** `cal_delete` löscht nur Einzeltermine. Serien ändert `cal_update` nur mit `series=true`.
- **Nichts auf der Platte:** Gelesene Termine liegen nur im Arbeitsspeicher des Servers.
- **Kein Netzwerk-Port:** nur stdio als Kindprozess deines MCP-Clients.

### Voraussetzungen
- macOS mit Kalender und Python 3.
- Freigabe **Automation → Kalender** für deinen MCP-Client (fragt macOS beim ersten Mal).
- Xcode Command Line Tools (`xcode-select --install`) für die Swift-Helfer. Ohne sie nutzt der Server `osascript` und kein EventKit.

### Installation (Claude Code)
```sh
git clone https://github.com/rj6zs826fn-web/calendar-mcp.git ~/mcp/calendar
claude mcp add --scope user calendar -- python3 ~/mcp/calendar/server.py
python3 ~/mcp/calendar/server.py selftest
```
Danach eine neue Claude-Sitzung starten.

### Schalter
```sh
python3 ~/mcp/calendar/server.py on 30   # 30 Minuten an
python3 ~/mcp/calendar/server.py off
python3 ~/mcp/calendar/server.py status
```

Mit [AppVol](https://github.com/rj6zs826fn-web/appvol) geht das auch über die Notch (Einstellungen → Funktionen → Kalender-MCP → Ordner wählen). Ohne AppVol reichen die Befehle oben.

### Werkzeuge
| Werkzeug | Zweck |
|---|---|
| `cal_batch` | mehrere Schritte in **einem** Aufruf |
| `cal_calendars` | alle Kalender |
| `cal_list` | Termine; `from`/`to` oder `days` (Standard heute + 7 Tage), `calendar`, `limit` |
| `cal_search` | Suche in Titel, Ort, Notiz; Standard ein Jahr zurück bis ein Jahr voraus |
| `cal_read` | Details: Zeit, Ort, URL, Serie, Teilnehmer, Notiz |
| `cal_create` | neuer Termin ohne Teilnehmer |
| `cal_update` | einzelne Felder ändern, verschieben |
| `cal_delete` | einen Einzeltermin löschen |
| `cal_free` | freie Zeiten je Tag (`minutes`, `day_start`, `day_end`) |

Eine id ist `Kalender/uid`, damit wird der Termin ohne Suche direkt angesprochen. Alle Wiederholungen einer Serie (↻) haben dieselbe id.

### Leistung
Gemessen auf einem MacBook Air M4 mit macOS 27, 14 Kalender, ~1.450 Termine, **ohne** Vollzugriff (Skript-Schnittstelle). „Kalt“ heißt: Kalender noch nicht im Speicher.

| Aktion | kalt | warm |
|---|---|---|
| `cal_list` / `cal_search`, alle Kalender | ~7 min (nach 45 s Teilergebnis) | 0,02–0,1 s |
| `cal_list`, ein Kalender mit 300 Terminen | ~90 s | 0,05 s |
| `cal_list`, ein Kalender mit 110 Terminen | ~28 s | < 0,01 s |
| `cal_free` | wie `cal_list` | 0,03 s |
| `cal_calendars` | ~1,2 s | ~1 s |
| `cal_read` | 0,4–2,5 s | – |
| `cal_create` / `cal_update` | 1–3 s | – |
| `cal_delete` | 4–12 s | – |

Während im Hintergrund geladen wird, dauern Schreibaktionen länger (bis ~30 s). Eine Listenzeile kostet etwa 40–60 Tokens.

### Grenzen (ohne Vollzugriff)
- Kalender werden einzeln im Hintergrund in den Speicher geladen. Ein Aufruf wartet höchstens 45 Sekunden; was dann noch fehlt, steht als **UNVOLLSTÄNDIG** im Ergebnis (`cal_free` meldet stattdessen einen Fehler). Mit `calendar=…` geht es viel schneller.
- Nach 15 Minuten liefert die nächste Abfrage den alten Stand mit Hinweis und lädt neu; `fresh=true` wartet auf den neuen Stand. Änderungen über den Server sind sofort sichtbar.
- Serien rechnet der Server selbst aus. Einzeln verschobene Vorkommen können doppelt erscheinen.
