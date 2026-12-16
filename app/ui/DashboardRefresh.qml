import QtQuick 2.5

// remarkable-ai: request e-ink cleanup after each dashboard image settles.
// The dashboard Image loads asynchronously, and on the tablet a
// 2160×1620 PNG takes several hundred milliseconds to decode. A refresh fired
// on a fixed timer after the source changed landed while the old picture was
// still up; the new one was then painted with the fast partial waveform over
// it, leaving the previous dashboard as a ghost under the new one.
//
// The owner sets the Image's source, then calls `arm()`. `refresh` is emitted
// `settleDelay` ms after the Image reports Ready (or Error), allowing time
// for the scene graph to draw (this delay is not a paint acknowledgment).
// If neither comes within `fallbackDelay` ms, it is emitted anyway, so a
// page that never finishes still gets one refresh.
// `arm()` coalesces pending refreshes. A watchdog refresh does not consume a
// late Ready: the final image still needs its own cleanup after it loads.
Item {
    id: gate

    // The dashboard Image's status (Image.Null, Ready, Loading, Error).
    property int status: Image.Null
    property int settleDelay: 140
    property int fallbackDelay: 4000
    // Waiting for the final image, even after the one-shot watchdog refresh.
    property bool armed: false
    property int sequence: 0
    property double armedAt: 0
    property string reason: ""

    signal refresh()

    function arm() {
        sequence++
        armedAt = Date.now()
        console.log("TRMNL panel: image armed seq=" + sequence + " status=" + status)
        armed = true
        settle.stop()
        fallback.restart()
        check()
    }
    function check() {
        if (!armed || (status !== Image.Ready && status !== Image.Error)) return
        armed = false
        fallback.stop()
        reason = status === Image.Ready ? "ready" : "error"
        settle.restart()
    }

    onStatusChanged: {
        if (armed || settle.running)
            console.log("TRMNL panel: image status seq=" + sequence + " status=" + status
                        + " elapsed_ms=" + (Date.now() - armedAt))
        // A replacement can begin loading during the settle delay. Do not
        // clean the old frame and consume the new image's refresh.
        if (status === Image.Loading && settle.running) {
            settle.stop()
            armed = true
            fallback.restart()
        }
        check()
    }

    Timer {
        id: settle
        interval: gate.settleDelay
        onTriggered: {
            console.log("TRMNL panel: cleanup seq=" + gate.sequence + " reason=" + gate.reason
                        + " status=" + gate.status + " elapsed_ms=" + (Date.now() - gate.armedAt))
            gate.refresh()
        }
    }
    Timer {
        id: fallback
        interval: gate.fallbackDelay
        onTriggered: {
            gate.reason = "watchdog"
            settle.restart()
        }
    }
}
