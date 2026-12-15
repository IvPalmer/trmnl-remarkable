import QtQuick 2.5
import QtTest 1.2
import "../../app/ui"

// A dashboard image requests cleanup after Ready/Error and settling. A
// watchdog cleanup must not consume the final cleanup of a late Ready.
// The refresh used to fire on a fixed 140 ms timer while the asynchronous Image
// was still loading on the tablet, so the new picture was painted over the old
// one with the partial waveform and the old one stayed as a ghost.
//
// From the repository root:
//   QT_QPA_PLATFORM=offscreen qmltestrunner -input tests/qml
TestCase {
    id: tc
    name: "DashboardRefresh"
    when: windowShown
    visible: true
    width: 400; height: 400

    // Short delays so the real Timers can be waited for.
    readonly property int settle: 20
    readonly property int fallback: 150

    Component { id: gateComponent; DashboardRefresh {} }
    Component { id: spyComponent; SignalSpy {} }
    Component {
        id: imageComponent
        Image { width: 200; height: 200; asynchronous: true; cache: false }
    }

    function make(status) {
        return createTemporaryObject(gateComponent, tc,
                {status: status, settleDelay: tc.settle, fallbackDelay: tc.fallback})
    }
    function spy(gate) {
        return createTemporaryObject(spyComponent, tc, {target: gate, signalName: "refresh"})
    }

    function test_waits_while_the_image_loads() {
        var gate = make(Image.Ready)
        var s = spy(gate)
        gate.status = Image.Loading   // the new source was set
        gate.arm()
        wait(tc.settle * 4)
        compare(s.count, 0, "no refresh while the new image is still loading")
        gate.status = Image.Ready
        s.wait(1000)
        compare(s.count, 1)
        wait(tc.settle * 4)
        compare(s.count, 1, "exactly one refresh per image")
    }

    function test_an_image_that_fails_still_gets_one_refresh() {
        var gate = make(Image.Loading)
        var s = spy(gate)
        gate.arm()
        gate.status = Image.Error
        s.wait(1000)
        compare(s.count, 1)
    }

    function test_an_unchanged_image_refreshes_after_the_settle_delay() {
        // The backend re-sends the image already shown (server said 304): the
        // source does not change and the Image stays Ready.
        var gate = make(Image.Ready)
        var s = spy(gate)
        gate.arm()
        s.wait(1000)
        compare(s.count, 1)
    }

    function test_a_late_ready_gets_a_refresh_after_the_watchdog() {
        var gate = make(Image.Loading)
        var s = spy(gate)
        gate.arm()
        wait(tc.fallback / 2)
        compare(s.count, 0)
        s.wait(1000)
        compare(s.count, 1)
        compare(gate.armed, true)
        gate.status = Image.Ready
        tryCompare(s, "count", 2, 1000)
        wait(tc.fallback * 2)
        compare(s.count, 2, "watchdog is one-shot; Ready cleans the final image")
    }

    function test_watchdog_is_one_shot_without_a_final_image() {
        var gate = make(Image.Loading)
        var s = spy(gate)
        gate.arm()
        s.wait(1000)
        wait(tc.fallback * 2)
        compare(s.count, 1)
        compare(gate.armed, true, "still waiting for a final Ready or Error")
        gate.status = Image.Error
        tryCompare(s, "count", 2, 1000)
    }

    function test_loading_during_settle_cancels_the_stale_refresh() {
        var gate = make(Image.Ready)
        var s = spy(gate)
        gate.arm()
        gate.status = Image.Loading
        wait(tc.settle * 4)
        compare(s.count, 0)
        gate.status = Image.Ready
        tryCompare(s, "count", 1, 1000)
    }

    function test_rearming_before_the_image_draws_gives_one_refresh() {
        // Two images arrive back to back: one refresh, after the second draws.
        var gate = make(Image.Loading)
        var s = spy(gate)
        gate.arm()
        gate.arm()
        wait(tc.settle * 2)
        gate.status = Image.Ready
        s.wait(1000)
        wait(tc.settle * 4)
        compare(s.count, 1)
    }

    function test_follows_a_real_asynchronous_image() {
        var img = createTemporaryObject(imageComponent, tc)
        var gate = createTemporaryObject(gateComponent, tc,
                {settleDelay: tc.settle, fallbackDelay: 5000})
        gate.status = Qt.binding(function() { return img.status })
        var s = spy(gate)
        var readyAt = -1
        img.statusChanged.connect(function() {
            if (img.status === Image.Ready && readyAt < 0) readyAt = s.count
        })
        img.source = Qt.resolvedUrl("../../app/icon.png")
        gate.arm()
        compare(img.status, Image.Loading, "asynchronous: the image is not ready yet")
        tryCompare(img, "status", Image.Ready, 5000)
        s.wait(1000)
        compare(readyAt, 0, "the refresh came after the image was ready")
        compare(s.count, 1)
    }
}
