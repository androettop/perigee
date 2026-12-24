import QtQuick
import Quickshell
import qs.services

// The root of an extra. Everything is optional.
Scope {
    property string name // its folder
    property string title: name // in the settings window
    property string icon: "puzzle" // in the settings: a name of Icon
    property Component bar // an item for the bar; it can hide itself with a "shown" property
    property Component settings // a settings page
    property var translations: ({}) // { es: { "English text": "traducción" } }

    function t(text) {
        return translations[I18n.code]?.[text] ?? I18n.t(text);
    }
}
