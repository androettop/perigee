pragma Singleton

import QtQuick
import Quickshell

// Weather from open-meteo.com, which needs no key. Nothing is requested until a city is set.
Singleton {
    id: root

    readonly property bool shown: Settings.showWeather && Settings.city.trim() !== ""
    readonly property bool active: Settings.city.trim() !== "" && (Settings.showWeather || Settings.nightSchedule === "sun")
    property var place: null // { request, name, region, lat, lon }
    property var data: null
    property bool notFound: false

    // WMO codes
    function sky(code, night) {
        const c = code;
        return c <= 1 ? { name: "clear", icon: night ? "moon" : "sun" }
            : c === 2 ? { name: "partly cloudy", icon: night ? "cloud" : "sunCloud" }
            : c === 3 ? { name: "cloudy", icon: "cloud" }
            : c <= 48 ? { name: "fog", icon: "fog" }
            : c <= 57 ? { name: "drizzle", icon: "rain" }
            : c <= 67 ? { name: "rain", icon: "rain" }
            : c <= 77 ? { name: "snow", icon: "snow" }
            : c <= 82 ? { name: "showers", icon: "rain" }
            : c <= 86 ? { name: "snow", icon: "snow" }
            : { name: "storm", icon: "storm" };
    }

    function get(url, done) {
        const x = new XMLHttpRequest();
        x.onreadystatechange = () => {
            if (x.readyState !== XMLHttpRequest.DONE)
                return;
            let r = null;
            try {
                r = x.status === 200 ? JSON.parse(x.responseText) : null;
            } catch (e) {}
            r ? done(r) : retry.restart();
        };
        x.open("GET", url);
        x.send();
    }
    function refresh() {
        const request = Settings.city.trim();
        if (!active)
            return;
        if (place?.request === request)
            return fetch();
        // What follows the comma picks among cities with the same name.
        const [city, region] = request.split(",").map(s => s.trim());
        get("https://geocoding-api.open-meteo.com/v1/search?count=10&language=" + I18n.code + "&name=" + encodeURIComponent(city), r => {
            if (request !== Settings.city.trim())
                return;
            const l = r.results ?? [], plainText = s => (s ?? "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
            const c = region && l.find(c => [c.admin1, c.admin2, c.admin3, c.country, c.country_code].some(a => a && plainText(a).includes(plainText(region)))) || l[0];
            notFound = !c;
            if (!c)
                return;
            place = { request, name: c.name, region: [c.admin1, c.country_code].filter(Boolean).join(", "), lat: c.latitude, lon: c.longitude };
            fetch();
        });
    }
    function fetch() {
        const l = place;
        get(`https://api.open-meteo.com/v1/forecast?latitude=${l.lat}&longitude=${l.lon}&timezone=auto&forecast_days=5`
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,precipitation,weather_code,wind_speed_10m,is_day"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset,uv_index_max", r => {
            if (l !== place)
                return;
            const a = r.current, d = r.daily;
            data = {
                place: l.name,
                degrees: Math.round(a.temperature_2m),
                feelsLike: Math.round(a.apparent_temperature),
                humidity: a.relative_humidity_2m,
                wind: Math.round(a.wind_speed_10m),
                code: a.weather_code,
                night: !a.is_day,
                uv: Math.round(d.uv_index_max[0]),
                sunrise: d.sunrise[0].slice(11),
                sunset: d.sunset[0].slice(11),
                offset: r.utc_offset_seconds / 60,
                days: d.time.map((t, i) => ({
                    day: new Date(t + "T00:00:00Z").getUTCDay(),
                    code: d.weather_code[i],
                    max: Math.round(d.temperature_2m_max[i]),
                    min: Math.round(d.temperature_2m_min[i]),
                    rain: d.precipitation_probability_max[i] ?? 0
                }))
            };
        });
    }

    onActiveChanged: typing.restart()
    Component.onCompleted: refresh()
    Connections {
        target: Settings
        function onCityChanged() {
            root.notFound = false;
            typing.restart();
        }
    }
    Connections {
        target: I18n
        function onCodeChanged() {
            root.place = null;
            typing.restart();
        }
    }
    Timer { id: typing; interval: 1200; onTriggered: root.refresh() }
    Timer { id: retry; interval: 60000; onTriggered: root.refresh() }
    Timer { interval: 900000; repeat: true; running: root.active; onTriggered: root.refresh() }
}
