// Easy Heirs (schȅi): "Inheritance updated" (owner 22/12): the update is done, said clearly. It opens
// when EhHeirUpdateSheet has closed (main.qml ehHeirUpdatedNext).
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "controls"
import "controls/EhStyle.js" as S

EhBottomSheet {
    id: root
    readonly property var bal: AppController.plugin('bal')
    readonly property var st: app.ehHeirState(bal)   // M1: only the wallet open
    readonly property var cust: st.custodians || ({ ok: 0, total: 0 })

    dimOpacity: 0.32
    onClosed: destroy()

    component Kv: RowLayout {
        id: kv
        property string key
        property string value
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(40, implicitHeight)
        spacing: 10
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: kv.key
            color: S.ink
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsText
        }
        Label {
            text: kv.value
            color: S.wineDark
            font.family: SerifFont ? SerifFont : font.family
            font.weight: Font.ExtraBold
            font.pixelSize: app.ehFsStrong * 1.2
        }
    }

    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 74
        implicitHeight: 74
        radius: 37
        color: S.olive
        Label {
            anchors.centerIn: parent
            text: '✓'
            color: S.ivory
            font.pixelSize: app.ehFsTitle * 1.6
            font.bold: true
        }
    }
    Label {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: qsTr('Inheritance updated')
        color: S.wine
        font.family: SerifFont ? SerifFont : font.family
        font.weight: Font.ExtraBold
        font.pixelSize: app.ehFsTitle
    }
    EhSheet {
        topPadding: 6
        bottomPadding: 6
        spacing: 2
        Kv { key: qsTr('Delivery'); value: app.ehHeirDate(root.st.delivery || 0) }
        EhDotLine {}
        Kv {
            key: qsTr('Keepers with the new envelope')
            value: qsTr('%1 out of %2').arg(root.cust.ok || 0).arg(root.cust.total || 0)
        }
    }
    EhStitchButton {
        kind: 'wine'
        text: qsTr('Got it')
        onClicked: root.close()
    }
}
