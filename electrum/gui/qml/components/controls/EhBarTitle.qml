// Easy Heirs (schȅi): the page title at the right of the back link, on the same row (owner 26/12: less
// empty room at the top of the pages). Used by EhBackBar and EhBackLink, which show it only when it fits.
import QtQuick
import QtQuick.Controls

import "EhStyle.js" as S

Row {
    id: root
    property string text
    property string icon: ''          // file name in gui/icons
    property color color: S.wine
    spacing: 8
    Image {
        visible: root.icon !== ''
        anchors.verticalCenter: parent.verticalCenter
        source: root.icon !== '' ? Qt.resolvedUrl(S.iconPath(root.icon)) : ''
        sourceSize.width: 28
        sourceSize.height: 28
    }
    Label {
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: root.color
        font.family: SerifFont ? SerifFont : font.family
        font.weight: Font.ExtraBold
        font.pixelSize: app.ehFsBox
    }
}
