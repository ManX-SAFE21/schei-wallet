// Easy Heirs (schȅi): the Bitcoin After Life logo as a waiting sign (owner 26/12). While it waits only the
// outer ring turns and the plant is pale; when done becomes true the ring stops in its place, the
// stem grows and the green leaves open, then finished() is emitted.
// It draws on S.ivory (EhWaitBox): the parts still to come are covered with that colour, no mask.
import QtQuick
import QtQuick.Shapes

import "EhStyle.js" as S

Item {
    id: root
    property bool done: false
    signal finished
    implicitWidth: 72
    implicitHeight: 74

    property real turn: 0        // degrees of the ring
    property real stem: 0        // 0 .. 1
    property real leaf: 0        // 0 .. 1 (a little more while it opens)
    readonly property real k: width / 216          // the drawing is 216 x 222, from (-6, -4)
    property real _from: 0
    property real _to: 360

    // a part of the drawing: its rectangle in the units of the drawing
    component Part: Image {
        property rect box
        x: (box.x + 6) * root.k
        y: (box.y + 4) * root.k
        width: box.width * root.k
        height: box.height * root.k
        sourceSize.width: Math.ceil(width * 3)
        sourceSize.height: Math.ceil(height * 3)
        smooth: true
        mipmap: true
        antialiasing: true
    }

    Part {
        box: Qt.rect(-6, -4, 216, 222)
        source: Qt.resolvedUrl('../../../icons/eh_bal_ring.svg')
        transform: Rotation { origin.x: 104.4 * root.k; origin.y: 118.4 * root.k; angle: root.turn }
    }
    // the leaves stay clear of the ring that passes behind them
    Part { box: Qt.rect(102, -12, 114, 102); source: Qt.resolvedUrl('../../../icons/eh_bal_halo.svg') }
    Part {
        visible: root.stem > 0
        box: Qt.rect(-6, 88, 216, 130)
        source: Qt.resolvedUrl('../../../icons/eh_bal_stem.svg')
    }
    // the part of the stem that has not grown yet: from its tip on the left, along the bottom, to the leaves
    Shape {
        visible: root.stem > 0 && root.stem < 1
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: 'transparent'
            strokeColor: S.ivory
            strokeWidth: 12 * root.k
            capStyle: ShapePath.FlatCap
            PathAngleArc {
                centerX: 103 * root.k
                centerY: 112 * root.k
                radiusX: 72.5 * root.k
                radiusY: 72.5 * root.k
                startAngle: 186 - 207 * root.stem
                sweepAngle: -207 * (1 - root.stem)
            }
        }
    }
    Part {
        opacity: 0.2
        box: Qt.rect(-6, -4, 216, 222)
        source: Qt.resolvedUrl('../../../icons/eh_bal_plant.svg')
    }
    Part {
        visible: root.leaf > 0
        box: Qt.rect(102, -4, 108, 93)
        source: Qt.resolvedUrl('../../../icons/eh_bal_leaves.svg')
        transform: Scale { origin.x: 65 * root.k; origin.y: 90 * root.k; xScale: root.leaf; yScale: root.leaf }
    }
    Part { box: Qt.rect(-6, -4, 216, 222); source: Qt.resolvedUrl('../../../icons/eh_bal_b.svg') }

    NumberAnimation on turn {
        id: spin
        running: root.visible && !root.done
        from: 0
        to: 360
        duration: 2200
        loops: Animation.Infinite
    }
    SequentialAnimation {
        id: bloom
        ParallelAnimation {
            NumberAnimation { target: root; property: 'turn'; from: root._from; to: root._to; duration: 900; easing.type: Easing.OutCubic }
            SequentialAnimation {
                PauseAnimation { duration: 250 }
                NumberAnimation { target: root; property: 'stem'; from: 0; to: 1; duration: 750; easing.type: Easing.InOutQuad }
            }
            SequentialAnimation {
                PauseAnimation { duration: 950 }
                NumberAnimation { target: root; property: 'leaf'; from: 0; to: 1; duration: 450; easing.type: Easing.OutBack }
            }
        }
        PauseAnimation { duration: 900 }        // the time to see it
        onFinished: root.finished()
    }
    onDoneChanged: {
        if (done) {
            _from = turn % 360
            _to = 360 * Math.ceil((_from + 60) / 360)
            bloom.start()
        } else {
            bloom.stop()
            stem = 0
            leaf = 0
        }
    }
}
