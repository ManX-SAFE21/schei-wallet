// Easy Heirs (schȅi), owner 22/12: "scroll down" hint, so one sees there is more below
// (anteprima/scorri-freccia-opus.html, number 2). A soft cream fade and a small stitched leather seal
// with the two arrows of the home slide bar, which light up one after the other. A tap goes down by
// about one screen. Hidden when everything fits or at the end; back when you scroll up.
// Put it INSIDE the Flickable / ListView it helps (it does not scroll with the content):
//   Flickable { id: flick; EhScrollHint { flickable: flick } ... }
//   on a paper sheet: tone: S.paper
import QtQuick

import "EhStyle.js" as S

Item {
    id: root
    property Flickable flickable
    property color tone: S.parch        // colour behind the text: the fade ends in it
    readonly property int band: 92
    // less than this is only the empty margin at the bottom: the fade would hide a button one can already see
    readonly property int slack: 24
    readonly property bool still: typeof app !== "undefined" && !!app.ehOption && !!app.ehOption("no_anim")
    readonly property real endY: flickable
        ? flickable.originY + flickable.contentHeight + flickable.bottomMargin - flickable.height : 0
    // not on very short lists: the hint would cover them
    readonly property bool long_: !!flickable && flickable.height >= 180
        && endY - (flickable.originY - flickable.topMargin) > slack
    readonly property bool more: long_ && flickable.contentY < endY - slack

    // the part of the list under the fixed top of the page (EhBackBar, same parent): not readable
    function covered() {
        var c = flickable.parent ? flickable.parent.children : [], h = 0
        for (var i = 0; i < c.length; i++)
            if (c[i].spacerHeight !== undefined && c[i].visible)
                h = Math.max(h, c[i].mapToItem(flickable, 0, c[i].height).y)
        return h
    }

    function scrollDown() {
        var f = flickable
        if (!f || !more) return
        f.cancelFlick()
        var y = Math.min(endY, f.contentY + Math.max(80, f.height - band - covered()))   // no line is skipped
        if (still) { f.contentY = y; return }
        go.to = y
        go.restart()
    }

    objectName: "ehScrollHint"
    parent: flickable
    z: 5
    anchors.left: parent ? parent.left : undefined
    anchors.right: parent ? parent.right : undefined
    anchors.bottom: parent ? parent.bottom : undefined
    height: band
    opacity: more ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { enabled: !root.still; NumberAnimation { duration: 300 } }

    NumberAnimation { id: go; target: root.flickable; property: "contentY"; duration: 350; easing.type: Easing.InOutQuad }
    // the finger wins over the animation
    Connections {
        target: root.flickable
        function onDraggingChanged() { if (root.flickable.dragging) go.stop() }
    }

    // light (owner 26/12, choice A): the last lines stay readable, they only grow paler near the edge
    // the fade has no mouse area: taps and drags go to the content
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(root.tone.r, root.tone.g, root.tone.b, 0) }
            GradientStop { position: 0.35; color: Qt.rgba(root.tone.r, root.tone.g, root.tone.b, 0) }
            GradientStop { position: 0.7; color: Qt.rgba(root.tone.r, root.tone.g, root.tone.b, 0.45) }
            GradientStop { position: 1.0; color: Qt.rgba(root.tone.r, root.tone.g, root.tone.b, 0.9) }
        }
    }

    MouseArea {
        objectName: "ehScrollHintTap"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: 88
        height: 56
        enabled: root.more
        onClicked: root.scrollDown()

        // soft shadow under the seal
        Rectangle {
            anchors.centerIn: seal
            anchors.verticalCenterOffset: 2
            width: seal.width + 2
            height: width
            radius: width / 2
            color: Qt.rgba(0.25, 0.06, 0.13, 0.28)
        }
        Rectangle {
            id: seal
            anchors.centerIn: parent
            width: 46
            height: 46
            radius: 23
            gradient: Gradient {
                GradientStop { position: 0.0; color: S.barTop }
                GradientStop { position: 1.0; color: S.barBottom }
            }
            // the stitching
            EhCanvas {
                anchors.fill: parent
                onPaint: {
                    var c = getContext("2d")
                    c.reset()
                    c.strokeStyle = S.stitch
                    c.globalAlpha = 0.65
                    c.lineWidth = 1.4
                    var n = 20, step = 2 * Math.PI / n
                    for (var i = 0; i < n; i++) {
                        c.beginPath()
                        c.arc(width / 2, height / 2, 19, i * step, (i + 0.58) * step)
                        c.stroke()
                    }
                }
            }
            Repeater {
                model: 2
                EhCanvas {
                    id: arrow
                    required property int index
                    // same drawing as the arrows of EhSlideBar (28 x 16), a little smaller
                    width: 24
                    height: 14
                    x: (seal.width - width) / 2
                    y: 12.5 + index * 9.5
                    opacity: root.still ? 1 : 0.6
                    onPaint: {
                        var c = getContext("2d")
                        c.reset()
                        c.scale(24 / 28, 24 / 28)
                        c.strokeStyle = S.stitch
                        c.lineWidth = 3.2
                        c.lineCap = "round"
                        c.lineJoin = "round"
                        c.beginPath()
                        c.moveTo(4, 3); c.lineTo(14, 12); c.lineTo(24, 3)
                        c.stroke()
                    }
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        running: root.more && !root.still
                        PauseAnimation { duration: arrow.index * 200 }
                        NumberAnimation { to: 1; duration: 500 }
                        NumberAnimation { to: 0.6; duration: 500 }
                        PauseAnimation { duration: (2 - arrow.index) * 200 }
                    }
                }
            }
        }
    }
}
