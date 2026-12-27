// Schȅi: a small choice: paper tab, the chosen one in wine leather.
//   EhChip { on: value === 20; text: '20'; onPicked: page.choose(20) }
import QtQuick
import QtQuick.Controls

import "EhStyle.js" as S

Rectangle {
    id: ch
    property bool on: false
    property alias text: chL.text
    signal picked
    width: Math.max(64, chL.implicitWidth + 32)
    height: 48
    radius: 14
    border.width: on ? 0 : 1.5
    border.color: S.edge
    gradient: Gradient {
        GradientStop { position: 0.0; color: ch.on ? S.leatherWine1 : (chTap.pressed ? S.sand : S.paper) }
        GradientStop { position: 0.7; color: ch.on ? S.leatherWine2 : (chTap.pressed ? S.sand : S.paper) }
        GradientStop { position: 1.0; color: ch.on ? S.leatherWine3 : (chTap.pressed ? S.sand : S.paper) }
    }
    Label {
        id: chL
        anchors.centerIn: parent
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsText
        font.bold: true
        color: ch.on ? S.ivory : S.ink
    }
    TapHandler { id: chTap; onTapped: ch.picked() }
}
