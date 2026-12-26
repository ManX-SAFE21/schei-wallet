// Easy Heirs (schei), "Bottega": the FIXED top of a page with a back link (owner 17/12): the hills band
// (EhPageTop, or the steps band of the wizards) and, under it, the back link (bold wine "< Back" with a wine
// underline), BIG, on one opaque parchment strip with a soft fade at its bottom edge. The page scrolls under
// it: text only disappears under the fade below the link, nothing shows above it.
// Put it in the page Item OUTSIDE the Flickable (above it, same parent); the Flickable content starts with a
// spacer of the same height, so at rest the page looks as before:
//   EhBackBar { id: bar; text: '‹ ' + qsTr('Settings'); onClicked: app.stack.pop() }
//   Flickable { ... ColumnLayout { Item { Layout.preferredHeight: bar.spacerHeight(parent.spacing) } EhTitle ... } }
// A page with another header gives it as a child (it replaces the plain hills band):
//   EhBackBar { id: bar; onClicked: ...; EhPageTop { title: ''; steps: app.ehSendSteps(); stepNow: 1 } }
//   EhBackBar { id: bar; onClicked: ...; EhHeirTop { id: top; stepNow: 2 } }
// title (owner 26/12): on the same row as the link (titleInRow; EhBarTitle makes it fit), with the gold rule
// under the row; only a very long one stays under the link, as before:
//   EhBackBar { id: bar; title: qsTr('Settings'); titleIcon: 'eh_gear.svg'; ... }
//   EhTitle { visible: !bar.titleInRow; text: bar.title; icon: bar.titleIcon }
// showLink: false = band only (no link, e.g. after the payment left); linkEnabled: false = dimmed, no tap.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "EhStyle.js" as S

Item {
    id: root
    property string text: '‹ ' + qsTr('Back')
    property color color: S.wine
    property int sideInset: S.margin       // page margin
    property bool showLink: true
    property bool linkEnabled: true
    property bool customTop: false         // the page gave its own header as a child
    property string title: ''
    property string titleIcon: ''
    property color titleColor: S.wine
    readonly property bool titleInRow: showLink && rowTitle.level > 0
    // the free room between the link and the title, for a badge of the page (EhHeirStatusPage)
    readonly property real freeX: link.x + rowTitle.linkNow
    readonly property real freeW: titleInRow ? rowTitle.x - freeX : 0
    readonly property real hillsH: holder.implicitHeight
    default property alias topData: holder.data
    signal clicked

    // height the Flickable's column must reserve at its top, for a column with this spacing
    // (title in the row: the column's own spacing under the rule is enough, owner 26/12)
    function spacerHeight(sp) { return !showLink ? hillsH : titleInRow ? hillsH + 50 : hillsH + 40 + sp }

    z: 10
    x: 0
    y: 0
    width: parent ? parent.width : 360
    height: hillsH + (showLink ? 62 : 10)

    Component.onCompleted: customTop = holder.children.length > 1

    Rectangle {          // opaque strip, fade only at the bottom edge
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: S.parch }
            GradientStop { position: Math.max(0, (root.height - 14) / root.height); color: S.parch }
            GradientStop { position: 1.0; color: Qt.rgba(S.parch.r, S.parch.g, S.parch.b, 0) }
        }
    }

    // owner 22/12: a tap on the bar never reaches the row scrolled under it (below the header and
    // the link, which are declared after and so stay on top)
    MouseArea { anchors.fill: parent }

    ColumnLayout {
        id: holder
        x: 22
        y: 0
        width: root.width - 44
        spacing: 0
        EhPageTop {
            title: ''
            bandHeight: 46       // owner 26/12: lower landscape, more room for the page
            visible: !root.customTop
        }
    }

    EhBarTitle {
        id: rowTitle
        visible: root.titleInRow
        anchors.right: parent.right
        anchors.rightMargin: root.sideInset + 2
        y: root.hillsH - 4 + (48 - height) / 2
        text: root.title
        icon: root.titleIcon
        color: root.titleColor
        linkText: root.text
        room: root.width - 2 * root.sideInset - 8
    }
    ColumnLayout {
        visible: root.titleInRow
        x: root.sideInset
        y: root.hillsH + 45
        width: root.width - 2 * root.sideInset
        EhRule {}
    }

    Item {
        id: link
        visible: root.showLink
        x: root.sideInset + 6
        y: root.hillsH - 4
        width: lbl.implicitWidth
        height: 48
        Label {
            id: lbl
            anchors.verticalCenter: parent.verticalCenter
            text: root.titleInRow ? rowTitle.link : root.text
            color: root.color
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsStrong * 1.15
            font.bold: true
            opacity: !root.linkEnabled ? 0.35 : (tap.pressed ? 0.6 : 1)
        }
        Rectangle {
            x: lbl.x
            y: lbl.y + lbl.height + 1
            width: lbl.width
            height: 3
            color: root.color
            opacity: lbl.opacity
        }
        TapHandler {
            id: tap
            enabled: root.linkEnabled
            margin: 10
            gesturePolicy: TapHandler.ReleaseWithinBounds   // takes the tap for itself
            onTapped: root.clicked()
        }
    }
}
