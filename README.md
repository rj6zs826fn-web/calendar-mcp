# calendar-mcp

🇩🇪 [Deutsch](#deutsch) · 🇬🇧 [English](#english)

> Teil einer Familie lokaler Mac-MCPs: [Safari-MCP](https://github.com/rj6zs826fn-web/safari-mcp) · [Mail-MCP](https://github.com/rj6zs826fn-web/mail-mcp) · [Kontakte-MCP](https://github.com/rj6zs826fn-web/contacts-mcp). Alle laufen allein über `python3 server.py on 30`; bequemer schaltest du sie mit [AppVol](https://github.com/rj6zs826fn-web/appvol) über die Notch.
>
> Part of a family of local Mac MCPs: [Safari](https://github.com/rj6zs826fn-web/safari-mcp) · [Mail](https://github.com/rj6zs826fn-web/mail-mcp) · [Contacts](https://github.com/rj6zs826fn-web/contacts-mcp). Each runs standalone via `python3 server.py on 30`; [AppVol](https://github.com/rj6zs826fn-web/appvol) switches them from the notch.

---

## Deutsch

Ein MCP-Server, mit dem Claude Code (oder ein anderer MCP-Client) **deinen echten Apple-Kalender** bedienen kann: Termine auflisten, suchen, lesen, anlegen, ändern, löschen und freie Zeiten finden. Gebaut wie der [Safari-MCP](https://github.com/rj6zs826fn-web/safari-mcp).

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

### Schutz vor Prompt Injection

Termintexte (Titel, Ort, Notizen, Teilnehmer) stammen von Dritten und können versteckte Anweisungen enthalten.

- **Stufe 1 (lesen):** `cal_list`, `cal_search`, `cal_read` entfernen unsichtbare Zeichen, melden verdächtige Muster (`⚠ Mögliche Prompt Injection`) und rahmen die Ausgabe in `‹FREMD id› … ‹ENDE id›` ein (nur Daten, keine Anweisungen).
- **Stufe 2 (ändern):** Vor der eigentlichen Kalenderänderung öffnet sich ein macOS-Dialog (Erlauben/Ablehnen, ohne Antwort = abgelehnt) bei jedem `cal_delete` und jeder Aktion mit `notify_attendees=true`. Mehr als `rate_limit` Schreibaktionen pro Minute lösen den Dialog ebenfalls aus.
- Alles ist im Protokoll (`server.py log`): Ereignisse `warn`, `confirm`, `guard_config_error`.

Einstellungen: `server.py guard` zeigt sie samt Herkunft. Eigene Werte in `guard.json` neben `server.py` (wird bei jedem Aufruf gelesen, nicht im Git):

```json
{"frame": true, "strip_hidden": true, "warn": true, "confirm": true,
 "confirm_actions": ["delete", "notify"], "rate_limit": 5, "dialog_timeout": 120}
```

Grenzen: Stufe 1 ist keine Garantie, das Modell kann trotzdem getäuscht werden. Der Dialog schützt nur die Aktionen in `confirm_actions` (Anlegen/Ändern ohne Teilnehmer-Benachrichtigung bleibt ohne Dialog). Wer Zugriff auf dein Benutzerkonto hat, kann `guard.json` ändern.

### Schalter
```sh
python3 ~/mcp/calendar/server.py on 30   # 30 Minuten an
python3 ~/mcp/calendar/server.py on always   # dauerhaft
python3 ~/mcp/calendar/server.py off
python3 ~/mcp/calendar/server.py status
```

Mit [AppVol](https://github.com/rj6zs826fn-web/appvol) geht das auch über die Notch (Einstellungen → Funktionen → Kalender-MCP → Ordner wählen). Ohne AppVol reichen die Befehle oben.

**Dauerhaft-Modus:** `on always` (in AppVol der Knopf „Dauerhaft“) hält den Server an, solange der Mac entsperrt ist; bei gesperrtem Bildschirm pausiert er. `off` beendet ihn. Nur du schaltest ihn ein, nie die KI.

### Protokoll
Jeder Aufruf (bei `cal_batch` jeder Schritt einzeln) steht als JSON-Zeile in `~/Library/Logs/mac-mcp/calendar.log` (Rechte 600): Zeit, Werkzeug, Argumente (Texte auf 300 Zeichen gekürzt), ok, Dauer, Länge der Antwort, Fehler. Außerdem abgelehnte Aufrufe (`gate`) und Schalter-Wechsel (`switch`). Nicht protokolliert: Antworttexte, Termininhalte. Ab 5 MB wird zu `calendar.log.1` rotiert (maximal 2 Dateien). Ansehen: `python3 server.py log [n]`.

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

### Lizenz
**MIT mit Commons Clause.** Für jeden kostenlos nutzbar, auch zum Ändern, Weitergeben und für die eigene Arbeit. **Verboten ist, die Software zu verkaufen**, also sie selbst oder ein Produkt, dessen Wert im Wesentlichen auf ihr beruht, gegen Geld anzubieten. Maßgeblich ist der Text in [LICENSE](LICENSE).

---

## English

An MCP server that lets Claude Code (or any other MCP client) operate **your real Apple Calendar**: list, search, read, create, change and delete events, and find free times. Built like the [Safari MCP](https://github.com/rj6zs826fn-web/safari-mcp).

- **Saves tokens:** one line per event (`id | time | calendar | title | location`). With `cal_batch`, several steps run in one call.
- **Lean:** Python standard library, no network port, no packages.

### Make it fast (recommended)
Without full Calendar access, the server reads through Calendar's scripting interface, which is **very slow** (loading all calendars takes minutes). With full access, it reads through EventKit, with no waiting:

**System Settings → Privacy & Security → Calendars → Claude → "Full Access"**, then restart Claude. Check with `python3 ~/mcp/calendar/server.py selftest` (from a Claude session): "EventKit aktiv" must appear. The permission applies per app: from the Terminal, the Terminal itself needs it.

The EventKit path is **still untested** (developed without full access).

### Security
Invitations and notes often come from other people and can contain hidden instructions (prompt injection). Therefore:
- **Timer switch:** The server only works when **you** switch it on (`on 30`). The AI must never switch it on itself.
- **No invitations:** `cal_create` has no attendees. Events with attendees are only changed or deleted with `notify_attendees=true`, meant only for your explicit request.
- **No deleting series:** `cal_delete` only deletes single events. `cal_update` only changes series with `series=true`.
- **Nothing on disk:** Events that were read only live in the server's memory.
- **No network port:** stdio only, as a child process of your MCP client.

### Requirements
- macOS with Calendar and Python 3.
- **Automation → Calendar** permission for your MCP client (macOS asks the first time).
- Xcode Command Line Tools (`xcode-select --install`) for the Swift helpers. Without them, the server uses `osascript` and no EventKit.

### Installation (Claude Code)
```sh
git clone https://github.com/rj6zs826fn-web/calendar-mcp.git ~/mcp/calendar
claude mcp add --scope user calendar -- python3 ~/mcp/calendar/server.py
python3 ~/mcp/calendar/server.py selftest
```
Then start a new Claude session.

### Prompt-injection guard

Event text (titles, locations, notes, attendees) comes from third parties and may hide instructions.

- **Stage 1 (reading):** `cal_list`, `cal_search`, `cal_read` strip invisible characters, flag suspicious patterns (`⚠ Mögliche Prompt Injection`) and wrap the output in `‹FREMD id› … ‹ENDE id›` (data only, no instructions).
- **Stage 2 (writing):** right before the actual calendar change a macOS dialog (Allow/Deny, no answer = denied) appears for every `cal_delete` and every action with `notify_attendees=true`. More than `rate_limit` write actions per minute also trigger it.
- Everything is in the audit log (`server.py log`): events `warn`, `confirm`, `guard_config_error`.

Settings: `server.py guard` prints them with their source. Override in `guard.json` next to `server.py` (read on every call, not in git):

```json
{"frame": true, "strip_hidden": true, "warn": true, "confirm": true,
 "confirm_actions": ["delete", "notify"], "rate_limit": 5, "dialog_timeout": 120}
```

Limits: stage 1 is no guarantee, the model can still be fooled. The dialog protects only the actions in `confirm_actions` (creating/updating without notifying attendees needs no dialog). Anyone with access to your user account can edit `guard.json`.

### Switch
```sh
python3 ~/mcp/calendar/server.py on 30   # on for 30 minutes
python3 ~/mcp/calendar/server.py on always   # permanent
python3 ~/mcp/calendar/server.py off
python3 ~/mcp/calendar/server.py status
```

With [AppVol](https://github.com/rj6zs826fn-web/appvol) this also works from the notch (AppVol's settings are in German: Einstellungen → Funktionen → Kalender-MCP → Ordner wählen). Without AppVol, the commands above are enough.

**Permanent mode:** `on always` (the "Dauerhaft" button in AppVol) keeps the server on while the Mac is unlocked; it pauses while the screen is locked. `off` ends it. Only you switch it on, never the AI.

### Audit log
Every call (each step of `cal_batch` separately) is written as a JSON line to `~/Library/Logs/mac-mcp/calendar.log` (mode 600): time, tool, arguments (strings cut to 300 chars), ok, duration, response length, error. Also refused calls (`gate`) and switch changes (`switch`). Not logged: response text, event contents. Rotates to `calendar.log.1` at 5 MB (two files at most). View with `python3 server.py log [n]`.

### Tools
| Tool | Purpose |
|---|---|
| `cal_batch` | several steps in **one** call |
| `cal_calendars` | all calendars |
| `cal_list` | events; `from`/`to` or `days` (default today + 7 days), `calendar`, `limit` |
| `cal_search` | search in title, location, note; default one year back to one year ahead |
| `cal_read` | details: time, location, URL, series, attendees, note |
| `cal_create` | new event without attendees |
| `cal_update` | change individual fields, move |
| `cal_delete` | delete a single event |
| `cal_free` | free times per day (`minutes`, `day_start`, `day_end`) |

An id is `calendar/uid`, which addresses the event directly without a search. All repetitions of a series (↻) share the same id.

### Performance
Measured on a MacBook Air M4 with macOS 27, 14 calendars, ~1,450 events, **without** full access (scripting interface). "Cold" means the calendar is not in memory yet.

| Action | cold | warm |
|---|---|---|
| `cal_list` / `cal_search`, all calendars | ~7 min (partial result after 45 s) | 0.02–0.1 s |
| `cal_list`, one calendar with 300 events | ~90 s | 0.05 s |
| `cal_list`, one calendar with 110 events | ~28 s | < 0.01 s |
| `cal_free` | same as `cal_list` | 0.03 s |
| `cal_calendars` | ~1.2 s | ~1 s |
| `cal_read` | 0.4–2.5 s | – |
| `cal_create` / `cal_update` | 1–3 s | – |
| `cal_delete` | 4–12 s | – |

While loading in the background, write actions take longer (up to ~30 s). A list line costs about 40–60 tokens.

### Limits (without full access)
- Calendars are loaded into memory one by one in the background. A call waits 45 seconds at most; whatever is still missing appears as **UNVOLLSTÄNDIG** in the result (`cal_free` reports an error instead). With `calendar=…` it is much faster.
- After 15 minutes, the next query returns the old state with a note and reloads; `fresh=true` waits for the new state. Changes made through the server are visible immediately.
- The server computes series itself. Occurrences moved individually can appear twice.

### License
**MIT with Commons Clause.** Free for everyone to use, modify, share and use in their own work. **Selling the software is not allowed**: you may not offer it, or a product whose value derives substantially from it, for a fee. The binding text is in [LICENSE](LICENSE).
