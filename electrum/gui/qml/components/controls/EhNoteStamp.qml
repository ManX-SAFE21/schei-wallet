// Easy Heirs (schȅi): the banknote dry-stamped into the leather of the home wallet (owner 15/11,
// point 6g). Owner 22/12: drawn from the colour of the wallet; it was a picture with the wine
// painted inside, ugly on a wallet of another colour. Same shapes as the picture, in a 66 x 42 box.
import QtQuick

EhCanvas {
    id: root
    property color leather: '#5e1a33'
    property bool pressed: false
    onLeatherChanged: requestPaint()
    onPressedChanged: requestPaint()
    onWidthChanged: requestPaint()

    function _box(c, x, y, w, h, r) {
        c.beginPath()
        c.moveTo(x + r, y)
        c.arcTo(x + w, y, x + w, y + h, r)
        c.arcTo(x + w, y + h, x, y + h, r)
        c.arcTo(x, y + h, x, y, r)
        c.arcTo(x, y, x + w, y, r)
        c.closePath()
    }
    function _dot(c, x, y, r) { c.beginPath(); c.arc(x, y, r, 0, 2 * Math.PI); c.fill() }
    function _line(c, x1, y1, x2, y2) { c.beginPath(); c.moveTo(x1, y1); c.lineTo(x2, y2); c.stroke() }
    function _note(c, dx, dy, color) {
        c.save()
        c.translate(dx, dy)
        c.strokeStyle = color
        c.fillStyle = color
        c.lineCap = 'round'
        c.lineWidth = 3.2
        _box(c, 4.6, 5.6, 56.8, 30.8, 4.2)
        c.stroke()
        _dot(c, 33, 21, 9)
        _dot(c, 13.6, 14, 2.4)
        _dot(c, 52.4, 28, 2.4)
        c.lineWidth = 1.9
        _line(c, 11.6, 23, 19.6, 23)
        _line(c, 11.6, 27.6, 19.6, 27.6)
        _line(c, 46.4, 14.4, 54.4, 14.4)
        _line(c, 46.4, 19, 54.4, 19)
        c.restore()
    }
    function _euro(c, dx, dy, color) {
        c.save()
        c.translate(dx, dy)
        c.strokeStyle = color
        c.lineCap = 'round'
        c.lineWidth = 2
        c.beginPath()
        c.arc(33.06, 21, 4.6, -0.74, 0.74, true)
        c.stroke()
        _line(c, 27.6, 19.9, 33.2, 19.9)
        _line(c, 27.6, 22.1, 32.6, 22.1)
        c.restore()
    }

    onPaint: {
        var c = getContext('2d')
        c.reset()
        if (width <= 0) return
        c.scale(width / 66, width / 66)
        // the ground, a little sunk
        c.fillStyle = Qt.rgba(0, 0, 0, pressed ? 0.42 : 0.18)
        _box(c, 6.2, 7.2, 53.6, 27.6, 2.6)
        c.fill()
        _note(c, 0.8, 0.9, Qt.rgba(1, 0.85, 0.77, pressed ? 0.2 : 0.36))   // light on the lower edge
        _note(c, -0.5, -0.6, Qt.rgba(0, 0, 0, 0.55))                       // shadow on the upper edge
        _note(c, 0, 0, Qt.darker(leather, 2.4))
        _euro(c, 0.5, 0.6, Qt.rgba(0, 0, 0, 0.6))
        _euro(c, 0, 0, Qt.darker(leather, 1.22))
    }
}
