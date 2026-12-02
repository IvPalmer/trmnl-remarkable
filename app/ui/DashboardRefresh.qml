import QtQuick 2.5

// remarkable-ai: one full e-ink refresh per dashboard image, once the image
// has drawn. The dashboard Image loads asynchronously, and on the tablet a
// 2160×1620 PNG takes several hundred milliseconds to decode. A refresh fired
// on a fixed timer after the source changed landed while the old picture was
// still up; the new one was then painted with the fast partial waveform over
// it, leaving the previous dashboard as a ghost under the new one.
//
// The owner sets the Image's source, then calls `arm()`. `refresh` is emitted
// `settleDelay` ms after the Image reports Ready (or Error), so the scene graph
// has drawn the frame first. If neither comes within `fallbackDelay` ms, it is
// emitted anyway, so a page that never finishes still gets one refresh. Each
// `arm()` gives exactly one `refresh`; arming again before it fires starts over.
Item {
    id: gate

    // The dashboard Image's status (Image.Null, Ready, Loading, Error).
    property int status: Image.Null
    property int settleDelay: 140
    property int fallbackDelay: 4000
    // True from `arm()` until the image is drawn or the fallback runs out.
    property bool armed: false

    signal refresh()

    function arm() {
        armed = true
        settle.stop()
        fallback.restart()
        check()
    }
    function check() {
        if (!armed || (status !== Image.Ready && status !== Image.Error)) return
        armed = false
        fallback.stop()
        settle.restart()
    }

    onStatusChanged: check()

    Timer { id: settle; interval: gate.settleDelay; onTriggered: gate.refresh() }
    Timer {
        id: fallback
        interval: gate.fallbackDelay
        onTriggered: { gate.armed = false; settle.restart() }
    }
}
