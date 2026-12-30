import QtQuick
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell
import Quickshell.Wayland

ShellRoot {
  id: root
  readonly property string target: Quickshell.env("TINYASR_TARGET")
  property var win: ({})
  readonly property var outputs: JSON.parse(Quickshell.env("TINYASR_OUTPUTS") || "[]")
  readonly property var mon: outputs.find(m => m.id === root.win.monitor) ?? outputs.find(m => m.focused) ?? ({})
  readonly property bool matches: target !== "" && win.address === target && win.mapped !== false && !win.hidden && win.monitor === mon.id && !!win.at && !!win.size
  readonly property var screens: Quickshell.screens.filter(s => s.name === root.mon.name)
  Process {
    id: query
    command: ["hyprctl", "-j", "activewindow"]
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        try { root.win = JSON.parse(text) } catch (e) { root.win = {} }
      }
    }
  }
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (["activewindowv2","movewindowv2","fullscreen","floating","changefloatingmode","workspacev2","openwindow","closewindow","focusedmon"].includes(event.name))
        refresh.restart()
    }
  }
  Timer { id: refresh; interval: 65; onTriggered: query.running = true }
  Timer { interval: 450; repeat: true; running: true; onTriggered: query.running = true }
  property int seconds: 0
  Timer { interval: 1000; repeat: true; running: true; onTriggered: root.seconds++ }
  // Separate surface so the timer and pulse never repaint the tint.
  Variants {
    model: root.matches && Quickshell.env("TINYASR_TINT") === "1" ? root.screens : []
    PanelWindow {
      required property var modelData
      screen: modelData
      anchors { top: true; left: true }
      readonly property int x0: root.matches ? root.win.at[0] - root.mon.x : 0
      readonly property int y0: root.matches ? root.win.at[1] - root.mon.y : 0
      margins.left: Math.max(0, x0)
      margins.top: Math.max(0, y0)
      implicitWidth: root.matches ? Math.max(1, Math.min(screen.width, x0 + root.win.size[0]) - margins.left) : 1
      implicitHeight: root.matches ? Math.max(1, Math.min(screen.height, y0 + root.win.size[1]) - margins.top) : 1
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      mask: Region {}
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      WlrLayershell.namespace: "tinyasr-tint"
      Repeater {
        model: 2
        Rectangle {
          id: edgeTint
          required property int index
          anchors.fill: parent
          gradient: Gradient {
            orientation: edgeTint.index === 0 ? Gradient.Vertical : Gradient.Horizontal
            GradientStop { position: 0; color: "#29ff2035" }
            GradientStop { position: 0.06; color: "#16ff2035" }
            GradientStop { position: 0.16; color: "#08ff2035" }
            GradientStop { position: 0.32; color: "#02ff2035" }
            GradientStop { position: 0.5; color: "#01ff2035" }
            GradientStop { position: 0.68; color: "#02ff2035" }
            GradientStop { position: 0.84; color: "#08ff2035" }
            GradientStop { position: 0.94; color: "#16ff2035" }
            GradientStop { position: 1; color: "#29ff2035" }
          }
        }
      }
    }
  }
  Variants {
    model: root.screens
    PanelWindow {
      required property var modelData
      screen: modelData
      anchors { bottom: true; left: true }
      margins.left: root.matches ? Math.max(0, Math.min(screen.width - 244, Math.round(root.win.at[0] - root.mon.x + (root.win.size[0]-244)/2))) : Math.round((screen.width-244)/2)
      margins.bottom: root.matches ? Math.max(0, Math.min(screen.height-50, screen.height - (root.win.at[1]-root.mon.y+root.win.size[1]) + 24)) : 62
      implicitWidth: 244
      implicitHeight: 50
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      mask: Region {}
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      WlrLayershell.namespace: "tinyasr-recording"
      Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: height/2
        color: "#f51b1d27"
        border.color: "#805f616e"
        Row {
          anchors.centerIn: parent
          spacing: 12
          Rectangle {
            width: 12; height: 12; radius: 6
            anchors.verticalCenter: parent.verticalCenter
            color: "#ff5869"
            SequentialAnimation on opacity {
              loops: Animation.Infinite
              NumberAnimation { to: 0.45; duration: 620 }
              NumberAnimation { to: 1; duration: 620 }
            }
          }
          Text { text: "Escuchando"; color: "#fafafa"; font.pixelSize: 16; font.weight: Font.DemiBold }
          Text {
            text: String(Math.floor(root.seconds/60)).padStart(2,"0") + ":" + String(root.seconds%60).padStart(2,"0")
            color: "#ff9ca6"; font.family: "monospace"; font.pixelSize: 16
          }
        }
      }
    }
  }
}
