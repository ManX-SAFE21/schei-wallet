// Easy Heirs (schȅi), 1.0.8: the crucible (left) and the coin press (right), owner 27/12.
// The gold coins melt in the crucible, the gold runs into the press, the press strikes the new
// coins. Only a drawing: no money here. It is drawn at 361 x 200 and scaled to the room it gets.
//   EhMint { id: mint; hot: true; caption: qsTr('crucible') }
//   mint.pour()    the crucible tips and the gold runs into the press (2.5 s)
//   mint.strike()  one blow of the press (0.8 s); the coin is there after 0.5 s
//   mint.reset()   everything still
// Children are laid over the drawing, in its 361 x 200 coordinates.
import QtQuick
import QtQuick.Shapes

import "EhStyle.js" as S

Item {
    id: root
    default property alias over: overlay.data
    property bool hot: false            // flames and glow
    property bool shaking: false        // it is melting
    property bool dropHere: false       // a coin is being dragged over it
    property bool still: !!app.ehOption('no_anim')
    property string caption: qsTr('crucible')
    property real tilt: 0               // 0..1
    property real flow: 0               // 0 no gold, 1 running, 2 gone
    property real blow: 0               // the press, 0 up .. 1 down
    property bool full: false           // gold on the bed of the press
    readonly property real k: Math.min(width / 361, height / 200)
    readonly property alias stage: overlay
    // where a coin goes in and where a new one comes out (361 x 200)
    readonly property point mouth: Qt.point(98, 72)
    readonly property point bed: Qt.point(279, 128)

    function pour() { pourAnim.restart() }
    function strike() { strikeAnim.restart() }
    function reset() {
        pourAnim.stop(); strikeAnim.stop()
        tilt = 0; flow = 0; blow = 0; full = false; shaking = false
    }

    SequentialAnimation {
        id: pourAnim
        ScriptAction { script: { root.shaking = false; root.flow = 0; root.full = false } }
        NumberAnimation { target: root; property: 'tilt'; to: 1; duration: 650; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root; property: 'flow'; to: 1; duration: 750 }
        ScriptAction { script: root.full = true }
        PauseAnimation { duration: 350 }
        NumberAnimation { target: root; property: 'flow'; to: 2; duration: 400 }
        ScriptAction { script: root.hot = false }
        NumberAnimation { target: root; property: 'tilt'; to: 0; duration: 350; easing.type: Easing.InOutQuad }
    }
    SequentialAnimation {
        id: strikeAnim
        NumberAnimation { target: root; property: 'blow'; to: 1; duration: 300; easing.type: Easing.InCubic }
        PauseAnimation { duration: 180 }
        NumberAnimation { target: root; property: 'blow'; to: 0; duration: 320; easing.type: Easing.OutQuad }
    }
    // the flames move and the pot trembles only while they are seen
    property real flick: 0
    NumberAnimation on flick {
        from: 0; to: 2 * Math.PI; duration: 700; loops: Animation.Infinite
        running: root.visible && root.hot && !root.still
    }

    component Pic: Image { sourceSize.width: width * 2; sourceSize.height: height * 2; smooth: true }
    component Label2: Text {
        color: S.muted
        font.family: BodyFont ? BodyFont : Qt.application.font.family
        font.pixelSize: app.ehFsText
        font.bold: true
        horizontalAlignment: Text.AlignHCenter
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 10
        maximumLineCount: 1
    }

    Item {
        id: overlayBox
        width: 361; height: 200
        x: (root.width - width * root.k) / 2
        y: root.height - height * root.k
        scale: root.k
        transformOrigin: Item.TopLeft

        // ---- the press: the screw and its bar go down, the frame stands in front ----
        Pic { x: 210; y: 24 + 15.5 * root.blow; width: 138; height: 156; source: Qt.resolvedUrl('../../../icons/eh_press_ram.svg') }
        Pic { x: 210; y: 24; width: 138; height: 156; source: Qt.resolvedUrl('../../../icons/eh_press.svg') }

        // ---- the gold that runs: a dash as long as the way, moved along it ----
        Shape {
            anchors.fill: parent
            visible: root.flow > 0 && root.flow < 2
            ShapePath {
                strokeColor: '#ffb52e'
                strokeWidth: 7
                fillColor: 'transparent'
                capStyle: ShapePath.FlatCap
                strokeStyle: ShapePath.DashLine
                dashPattern: [18, 18]
                dashOffset: 18 * (1 - root.flow)
                startX: 168; startY: 69
                PathQuad { controlX: 203; controlY: 62; x: 213; y: 110 }
                PathLine { x: 257; y: 132 }
            }
        }
        Rectangle { visible: root.full; x: 260; y: 131; width: 38; height: 8; radius: 4; color: '#ffb52e'; border.width: 1; border.color: '#f7931a' }

        // ---- the crucible ----
        Rectangle {        // «put it here» while a coin is dragged
            visible: root.dropHere
            x: 24; y: 48; width: 148; height: 132; radius: 26
            color: 'transparent'; border.width: 3; border.color: S.bitcoin
        }
        Pic {
            x: 31; y: 55; width: 134; height: 123
            source: Qt.resolvedUrl('../../../icons/eh_crucible_fire.svg')
            opacity: root.hot ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 300 } }
            transformOrigin: Item.Bottom
            scale: 1 + 0.04 * Math.sin(root.flick)
        }
        Item {
            x: 31 + 4 * root.tilt; y: 55 - 26 * root.tilt
            width: 134; height: 123
            transform: Rotation {
                origin.x: 83; origin.y: 55
                angle: 24 * root.tilt + (root.shaking && !root.still ? 1.2 * Math.sin(root.flick * 4) : 0)
            }
            Pic { anchors.fill: parent; source: Qt.resolvedUrl('../../../icons/eh_crucible.svg') }
            Pic {
                anchors.fill: parent
                source: Qt.resolvedUrl('../../../icons/eh_crucible_glow.svg')
                opacity: root.hot ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 300 } }
            }
        }
        Label2 { x: 0; y: 181; width: 204; text: root.caption }
        Label2 { x: 210; y: 181; width: 138; text: qsTr('press') }

        Item { id: overlay; anchors.fill: parent }
    }
}
