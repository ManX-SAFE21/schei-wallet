// Easy Heirs (schȅi): the page title at the right of the back link, on the same row (owner 26/12: less
// empty room at the top of the pages, on EVERY page). Used by EhBackBar and EhBackLink. A long title
// makes room for itself, in this order (level): 1 all as given, 2 the link becomes "< Back", 3 smaller
// title, 4 without the icon, 5 two lines. 0 = not even so (a very long name): the page shows it below.
import QtQuick
import QtQuick.Controls

import "EhStyle.js" as S

Item {
    id: root
    property string text
    property string icon: ''          // file name in gui/icons
    property color color: S.wine
    property string linkText: ''      // the back link as the page wants it
    property real room: 300           // width of the row: link + gap + title
    readonly property string shortText: '‹ ' + qsTr('Back')
    readonly property real linkSize: app.ehFsStrong * 1.15
    readonly property int smallSize: Math.max(18, Math.round(19 * app.ehFs))
    readonly property real linkW: tmLink.advanceWidth + 2
    readonly property real shortW: Math.min(linkW, tmShort.advanceWidth + 2)
    readonly property real iconW: icon !== '' ? 36 : 0
    readonly property real freeShort: room - 20 - shortW
    readonly property int level: {
        if (text === '') return 0
        var t = tmTitle.advanceWidth + 4
        var s = t * smallSize / app.ehFsBox
        if (t + iconW <= room - 20 - linkW) return 1
        if (t + iconW <= freeShort) return 2
        if (s + iconW <= freeShort) return 3
        if (s <= freeShort) return 4
        var words = text.split(' ')
        var longest = 0
        for (var i = 0; i < words.length; i++) longest = Math.max(longest, words[i].length)
        if (words.length > 1 && s <= freeShort * 1.7 && s * longest / text.length * 1.15 <= freeShort) return 5
        return 0
    }
    // what the link must say, and its width
    readonly property string link: level >= 2 && linkW > shortW ? shortText : linkText
    readonly property real linkNow: level >= 2 ? shortW : linkW

    implicitWidth: row.width
    implicitHeight: row.height

    TextMetrics { id: tmTitle; text: root.text; font.family: SerifFont ? SerifFont : lbl.font.family; font.weight: Font.ExtraBold; font.pixelSize: app.ehFsBox }
    TextMetrics { id: tmLink; text: root.linkText; font.family: BodyFont ? BodyFont : lbl.font.family; font.bold: true; font.pixelSize: root.linkSize }
    TextMetrics { id: tmShort; text: root.shortText; font.family: BodyFont ? BodyFont : lbl.font.family; font.bold: true; font.pixelSize: root.linkSize }

    Row {
        id: row
        spacing: 8
        Image {
            visible: root.icon !== '' && root.level < 4
            anchors.verticalCenter: parent.verticalCenter
            source: root.icon !== '' ? Qt.resolvedUrl(S.iconPath(root.icon)) : ''
            sourceSize.width: 28
            sourceSize.height: 28
        }
        Label {
            id: lbl
            anchors.verticalCenter: parent.verticalCenter
            // from the measure, not from implicitWidth (it changes with the wrapping: binding loop)
            width: root.level === 5 ? root.freeShort : Math.ceil(tmTitle.advanceWidth * font.pixelSize / app.ehFsBox) + 2
            horizontalAlignment: Text.AlignRight
            wrapMode: root.level === 5 ? Text.WordWrap : Text.NoWrap
            lineHeight: root.level === 5 ? 0.88 : 1
            text: root.text
            color: root.color
            font.family: SerifFont ? SerifFont : font.family
            font.weight: Font.ExtraBold
            font.pixelSize: root.level >= 3 ? root.smallSize : app.ehFsBox
        }
    }
}
