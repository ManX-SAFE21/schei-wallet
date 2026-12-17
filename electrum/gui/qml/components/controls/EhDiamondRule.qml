// Easy Heirs (schȅi), "Bottega": thin gold line with a small diamond in the middle,
// between the topics of a reading page (owner 17/12: one text, no boxes).
import QtQuick
import QtQuick.Layouts

import "EhStyle.js" as S

Item {
    id: root
    property color color: S.gold
    Layout.fillWidth: true
    Layout.preferredHeight: 12
    Layout.topMargin: 8
    Layout.bottomMargin: 8
    implicitHeight: 12

    component Half: Rectangle {
        property bool isLeft: true
        y: root.height / 2 - 0.75
        height: 1.5
        width: root.width / 2 - 14
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: isLeft ? 'transparent' : root.color }
            GradientStop { position: 0.3; color: root.color }
            GradientStop { position: 0.7; color: root.color }
            GradientStop { position: 1.0; color: isLeft ? root.color : 'transparent' }
        }
    }
    Half { isLeft: true; x: 0 }
    Half { isLeft: false; x: root.width / 2 + 14 }
    Rectangle {
        width: 7; height: 7
        anchors.centerIn: parent
        rotation: 45
        antialiasing: true
        color: root.color
    }
}
