import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

WlSessionLock {
    locked: Session.locked

    WlSessionLockSurface {
        id: surface
        color: Theme.plainColor
        LoginScreen {
            id: login
            anchors.fill: parent
            image: Wallpapers.currentFile(Math.round(surface.width * (surface.screen?.devicePixelRatio ?? 1)), Math.round(surface.height * (surface.screen?.devicePixelRatio ?? 1)))
            fallback: Wallpapers.path(Theme.shown, surface.width)
            message: Session.message
            busy: Session.checking
            onSubmitted: c => Session.unlock(c)
            Component.onCompleted: field.grabFocus()
        }
        Connections {
            target: Session
            function onRejected() {
                login.field.reject();
            }
        }
    }
}
