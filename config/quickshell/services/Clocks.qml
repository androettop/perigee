pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// QML has no time zone support, so date(1) provides the offsets.
Singleton {
    id: root

    // "flag" is a drawing in Flag.qml or, failing that, the letters to show.
    readonly property var zones: [
        { zone: "", flag: "", name: "local time" },
        { zone: "America/Argentina/Buenos_Aires", flag: "ar", name: "Argentina" },
        { zone: "Europe/Rome", flag: "it", name: "Italy" },
        { zone: "Europe/Madrid", flag: "es", name: "Spain" },
        { zone: "Europe/Paris", flag: "fr", name: "France" },
        { zone: "Europe/Berlin", flag: "de", name: "Germany" },
        { zone: "Europe/London", flag: "UK", name: "London" },
        { zone: "America/New_York", flag: "NY", name: "New York" },
        { zone: "America/Los_Angeles", flag: "LA", name: "Los Angeles" },
        { zone: "America/Mexico_City", flag: "mx", name: "Mexico" },
        { zone: "America/Bogota", flag: "co", name: "Colombia" },
        { zone: "America/Lima", flag: "pe", name: "Peru" },
        { zone: "America/Santiago", flag: "CL", name: "Chile" },
        { zone: "America/Montevideo", flag: "UY", name: "Uruguay" },
        { zone: "America/Sao_Paulo", flag: "BR", name: "Brazil" },
        { zone: "Asia/Tokyo", flag: "JP", name: "Japan" },
        { zone: "Australia/Sydney", flag: "SY", name: "Sydney" },
        { zone: "UTC", flag: "UTC", name: "UTC" }
    ]
    property var offsets: []

    readonly property var entries: Settings.clocks.map((zone, i) => {
        const d = new Date(clock.date.getTime() + (offsets[i] ?? 0) * 60000);
        const two = n => String(n).padStart(2, "0");
        return {
            flag: (zones.find(z => z.zone === zone) ?? { flag: "" }).flag,
            time: two(d.getUTCHours()) + ":" + two(d.getUTCMinutes()),
            day: I18n.days[d.getUTCDay()] + " " + d.getUTCDate(),
            month: I18n.months[d.getUTCMonth()]
        };
    })
    // Goes through a number so that it only changes once a day.
    readonly property real todayNumber: Math.floor((clock.date.getTime() + (offsets[0] ?? 0) * 60000) / 86400000)
    readonly property var today: new Date(todayNumber * 86400000)
    readonly property bool sameDay: entries.every(l => l.day === entries[0].day)
    onEntriesChanged: if (offsets.length !== entries.length) query.running = true

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
        onMinutesChanged: if (minutes === 0) query.running = true // daylight saving time
    }
    Process {
        id: query
        running: true
        command: ["sh", "-c", 'for z; do if [ "$z" ]; then TZ=$z date +%z; else date +%z; fi; done', "_"].concat(Settings.clocks)
        stdout: StdioCollector {
            onStreamFinished: root.offsets = text.trim().split("\n").filter(z => z)
                .map(z => (z[0] === "-" ? -1 : 1) * (Number(z.slice(1, 3)) * 60 + Number(z.slice(3, 5))))
        }
    }
}
