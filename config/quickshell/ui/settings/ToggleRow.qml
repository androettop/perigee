import QtQuick
import qs.components
import qs.services

SettingRow {
    id: root
    property bool on
    signal toggled
    Item { width: 40; height: 34; Switch { y: 7; on: root.on; onToggled: root.toggled() } }
}
