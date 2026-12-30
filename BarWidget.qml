import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "apoxia.tinyasr"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  property string phase: "idle"
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  FileView {
    id: statusFile
    path: Quickshell.env("HOME") + "/.local/share/omarchy-tinyasr/dictation.state"
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: root.phase = text().trim()
  }
  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    active: root.phase === "recording"
    text: active ? "● " + strings.t("rec") : root.phase === "busy" ? "◌ " + strings.t("busy") : "󰍬 ASR"
    tooltipText: strings.t("tip")
    onPressed: function(mouseButton) {
      const action = mouseButton === Qt.RightButton ? "edit" : mouseButton === Qt.MiddleButton ? "cancel" : "toggle"
      Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/omarchy/plugins/apoxia.tinyasr/launch.sh", action])
    }
  }
}
