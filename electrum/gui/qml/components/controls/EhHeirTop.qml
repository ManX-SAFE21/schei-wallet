// Easy Heirs (schȅi): top of the inheritance wizard pages (screens 2-5): the hills band with
// the 4 steps Who / When / Check / Done (icons eh_st_people, eh_st_cal, eh_st_eye, eh_st_flag).
// It also gives the pages the words for the bridge's step and failure codes, so the 4 pages
// say them the same way.
//   EhHeirTop { stepNow: 2; onStepClicked: (n) => ... }
//   Label { text: top.stepText(bal.step) }      EhInfoBox { text: top.failText(code, message) }
import QtQuick
import QtQuick.Layouts

EhPageTop {
    id: root
    title: ''
    steps: [
        { icon: 'people', word: qsTr('Who'), title: qsTr('Who'), text: qsTr('Who receives?') },
        { icon: 'cal', word: qsTr('When'), title: qsTr('When'), text: qsTr('In how long?') },
        { icon: 'eye', word: qsTr('Check'), title: qsTr('Check'), text: qsTr('All right?') },
        { icon: 'flag', word: qsTr('Done'), title: qsTr('Done'), text: qsTr('If you stop renewing, from the delivery date the keepers send the envelope and the heirs receive.') }
    ]

    // what the bridge is doing now (bal.step), '' = nothing to say
    function stepText(step) {
        switch (step) {
        case 'ping':
        case 'check':
            return qsTr('I ask the keepers…')
        case 'prepare':
        case 'wait':
            return qsTr('I prepare the envelope…')
        case 'sign':
            return qsTr('I sign…')
        case 'send':
            return qsTr('I send it to the keepers…')
        case 'invalidate':
        case 'broadcast':
            return qsTr('I cancel the old envelope…')
        }
        return ''
    }

    // a failed(op, code, message) of the bridge, in the app's words
    function failText(code, message) {
        switch (code) {
        case 'percent':
            return qsTr('The total must be 100%.')
        case 'address':
            return qsTr('This is not a valid bitcoin address. Check that you copied all of it, with no characters missing or added.')
        // owner 18/11: the money errors of the plugin, in Schȅi's words
        case 'too_low':
            return qsTr('In the wallet there is <b>%1</b>: <b>not enough</b> for the inheritance.').arg(
                       Daemon.currentWallet ? app.ehMoney(Daemon.currentWallet.ehTotal).replace(/\s/g, '&nbsp;') : '')
                   + app.ehHeirNeedText(message)
                   + '<br><br>' + qsTr('Today you pay nothing. The inheritance is like an envelope with three post-dated cheques: one for the heir, one for the miners and one for the keeper. It opens only on the day you chose.')
                   + '<br><br>' + qsTr('Receive more bitcoin, then try again.')
        case 'dust':
            return qsTr("The shares of one or more heirs are <b>too small</b>.")
                   + '<br><br>' + qsTr('The bitcoin network does not accept payments of a few hundred sats: they are called «dust», because spending them would cost more than receiving them.')
                   + '<br><br>' + qsTr('Change the percentages or remove someone.')
        }
        // every other code: the same words everywhere (main.qml)
        return app.ehHeirErrorText(code, message)
    }
}
