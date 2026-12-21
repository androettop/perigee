pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root

    property var arrivals: ({}) // id -> arrival time
    property var toasts: [] // newest first
    property bool hovering: false
    property var unseen: []  // app names
    readonly property var entries: [...server.trackedNotifications.values].reverse()

    // The panel shows the latest notification of each app; the rest are expandable.
    property var expandedApps: []
    readonly property var groups: {
        const g = {};
        for (const n of entries)
            (g[n.appName] = g[n.appName] ?? []).push(n);
        return g;
    }
    property var order: [] // only arrivals reorder the apps, so nothing jumps under the pointer
    readonly property var grouped: {
        const r = [], apps = Object.keys(groups);
        for (const app of [...order.filter(a => apps.includes(a)), ...apps.filter(a => !order.includes(a))])
            r.push(...(expandedApps.includes(app) ? groups[app] : groups[app].slice(0, 1)));
        return r;
    }
    function toggleGroup(app) {
        expandedApps = expandedApps.includes(app) ? expandedApps.filter(a => a !== app) : [...expandedApps, app];
    }
    function dismissGroup(app) {
        for (const n of [...(groups[app] ?? [])])
            n.dismiss();
    }

    function plainText(t) {
        return (t ?? "").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">")
            .replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").replace(/\s+/g, " ").trim();
    }
    function action(n) {
        return n.actions.find(a => a.identifier !== "default" && a.text) ?? null;
    }
    function activate(n) {
        if (!n)
            return;
        const a = n.actions.find(a => a.identifier === "default") ?? n.actions[0];
        if (a)
            a.invoke();
    }
    function hideToast(n) {
        toasts = toasts.filter(x => x !== n);
        if (!toasts.length)
            hovering = false;
    }
    function clearAll() {
        for (const n of [...server.trackedNotifications.values])
            n.dismiss();
        unseen = [];
    }
    function hasUnseen(...names) {
        const b = names.map(n => (n ?? "").toLowerCase()).filter(n => n.length > 2);
        return unseen.some(a => b.some(n => n.includes(a) || a.includes(n)));
    }

    Connections {
        target: UiState
        function onPanelChanged() {
            root.expandedApps = [];
            if (UiState.panel === "notifications")
                root.unseen = root.toasts = [];
        }
    }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => {
            n.tracked = true;
            root.order = [n.appName, ...root.order.filter(a => a !== n.appName)];
            n.closed.connect(() => root.hideToast(n));
            const h = root.arrivals;
            h[n.id] = Qt.formatTime(new Date(), "HH:mm");
            root.arrivals = h;
            if (UiState.panel === "notifications")
                return;
            root.unseen = [...root.unseen, (n.appName || I18n.t("notification")).toLowerCase()];
            if (!Settings.doNotDisturb || n.urgency === NotificationUrgency.Critical)
                root.toasts = [n, ...root.toasts.filter(x => x !== n)].slice(0, 4);
        }
    }
}
