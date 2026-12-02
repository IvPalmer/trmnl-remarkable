import QtQuick 2.5

// remarkable-ai: which way the dashboard, and the Today view with it, is turned.
// "portrait" never turns it and "landscape" always turns it by 90°. "auto" (the
// default) turns it when the dashboard image's shape does not match the
// screen's, so its long side runs along the screen's long side: on the upright
// tablet a wider-than-tall image is shown like "landscape", any other image
// upright. The shape is taken from the image only once it is Ready, and kept
// while the next one loads or if it fails, so the screen does not flip back and
// forth. The rotation changes on the same Ready that lets DashboardRefresh
// start its settle delay, so the turned frame is drawn before its one full
// e-ink refresh.
QtObject {
    // "auto", "portrait" or "landscape".
    property string mode: "auto"
    // The dashboard Image's status and natural size.
    property int status: Image.Null
    property real sourceWidth: 0
    property real sourceHeight: 0
    // The screen the content is laid out on (the unrotated window).
    property real viewWidth: 0
    property real viewHeight: 0

    // The shape of the last image that loaded; unknown until one has.
    property bool imageKnown: false
    property bool imageWide: false

    readonly property bool rotated: mode === "landscape"
            || (mode !== "portrait" && imageKnown && imageWide !== (viewWidth > viewHeight))
    readonly property int rotation: rotated ? 90 : 0

    function latch() {
        if (status !== Image.Ready || sourceWidth <= 0 || sourceHeight <= 0) return
        imageWide = sourceWidth > sourceHeight
        imageKnown = true
    }

    onStatusChanged: latch()
    onSourceWidthChanged: latch()
    onSourceHeightChanged: latch()
}
