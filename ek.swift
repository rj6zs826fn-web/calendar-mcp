// Schneller Leseweg ueber EventKit: je Zeile {"from": ms, "to": ms} rein, {"ok": true, "r": [[...]]} raus.
// Arbeitet nur mit Kalender-Vollzugriff und fragt nie selbst danach (keine Abfrage-Dialoge).
import EventKit
import Foundation

func reply(_ obj: [String: Any]) {
    var data = try! JSONSerialization.data(withJSONObject: obj)
    data.append(0x0A)
    FileHandle.standardOutput.write(data)
}

while let line = readLine() {
    guard EKEventStore.authorizationStatus(for: .event) == .fullAccess,
          let req = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Double],
          let from = req["from"], let to = req["to"] else {
        reply(["ok": false, "e": "kein Vollzugriff"])
        continue
    }
    let store = EKEventStore()
    let pred = store.predicateForEvents(withStart: Date(timeIntervalSince1970: from / 1000),
                                        end: Date(timeIntervalSince1970: to / 1000), calendars: nil)
    reply(["ok": true, "r": store.events(matching: pred).map { e -> [Any] in
        [e.calendar.title, (e.calendarItemExternalIdentifier ?? "").components(separatedBy: "/RID=")[0], e.startDate.timeIntervalSince1970 * 1000,
         e.endDate.timeIntervalSince1970 * 1000, e.isAllDay, e.title ?? "", e.location ?? "", e.notes ?? "", e.hasRecurrenceRules]
    }])
}
