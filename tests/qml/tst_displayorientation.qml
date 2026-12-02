import QtQuick 2.5
import QtTest 1.2
import "../../app/ui"

// "auto" orientation turns the dashboard by the shape of its image, once the
// image has loaded. It used to leave every image upright, so a landscape
// dashboard on the upright tablet was drawn small, with wide white bands.
// "portrait" and "landscape" keep their fixed rotation.
//
// From the repository root:
//   QT_QPA_PLATFORM=offscreen qmltestrunner -input tests/qml
TestCase {
    id: tc
    name: "DisplayOrientation"
    when: windowShown
    visible: true
    width: 400; height: 400

    readonly property int settle: 20

    Component { id: orientationComponent; DisplayOrientation {} }
    Component { id: gateComponent; DashboardRefresh {} }
    Component { id: spyComponent; SignalSpy {} }
    Component {
        id: imageComponent
        Image { width: 200; height: 200; asynchronous: true; cache: false }
    }

    // The upright tablet: a Paper Pro window is 1620 × 2160.
    function make(props) {
        var p = {viewWidth: 1620, viewHeight: 2160}
        for (var k in props) p[k] = props[k]
        return createTemporaryObject(orientationComponent, tc, p)
    }
    function load(o, w, h) {
        o.status = Image.Loading
        o.sourceWidth = w
        o.sourceHeight = h
        o.status = Image.Ready
    }

    function test_auto_turns_a_wide_image_like_landscape() {
        var o = make({mode: "auto"})
        load(o, 2160, 1620)
        compare(o.rotated, true)
        compare(o.rotation, 90)
    }

    function test_auto_leaves_a_tall_or_square_image_upright() {
        var o = make({mode: "auto"})
        load(o, 1620, 2160)
        compare(o.rotation, 0)
        load(o, 1000, 1000)
        compare(o.rotation, 0, "a square image is not wider than tall")
    }

    function test_auto_is_upright_until_an_image_has_loaded() {
        var o = make({mode: "auto"})
        compare(o.rotation, 0)
        o.status = Image.Loading
        o.sourceWidth = 2160
        o.sourceHeight = 1620
        compare(o.rotation, 0, "not decided while loading")
    }

    function test_auto_keeps_the_last_shape_while_the_next_image_loads() {
        var o = make({mode: "auto"})
        load(o, 2160, 1620)
        compare(o.rotation, 90)
        // The next image is portrait: nothing moves until it is Ready, even if
        // the size reads 0 or the new size before then.
        o.status = Image.Loading
        o.sourceWidth = 0
        o.sourceHeight = 0
        compare(o.rotation, 90)
        o.sourceWidth = 1620
        o.sourceHeight = 2160
        compare(o.rotation, 90)
        o.status = Image.Ready
        compare(o.rotation, 0)
    }

    function test_auto_keeps_the_last_shape_when_an_image_fails() {
        var o = make({mode: "auto"})
        load(o, 2160, 1620)
        o.status = Image.Loading
        o.sourceWidth = 0
        o.sourceHeight = 0
        o.status = Image.Error
        compare(o.rotation, 90)
    }

    function test_auto_on_a_landscape_window_turns_only_a_mismatched_image() {
        var o = make({mode: "auto", viewWidth: 2160, viewHeight: 1620})
        load(o, 2160, 1620)
        compare(o.rotation, 0, "a wide image already fits a wide window")
        load(o, 1620, 2160)
        compare(o.rotation, 90)
    }

    function test_explicit_settings_ignore_the_image() {
        var p = make({mode: "portrait"})
        load(p, 2160, 1620)
        compare(p.rotation, 0)
        var l = make({mode: "landscape"})
        compare(l.rotation, 90, "landscape turns before any image")
        load(l, 1620, 2160)
        compare(l.rotation, 90)
    }

    function test_switching_to_auto_uses_the_image_already_shown() {
        var o = make({mode: "portrait"})
        load(o, 2160, 1620)
        compare(o.rotation, 0)
        o.mode = "auto"
        compare(o.rotation, 90)
    }

    // The wiring in TRMNL.qml: a real asynchronous Image drives both the
    // orientation and the refresh gate. A wide image turns the display on Ready,
    // and the one full refresh comes after that, never before.
    function test_a_wide_image_turns_before_its_single_refresh() {
        var img = createTemporaryObject(imageComponent, tc)
        var o = make({mode: "auto"})
        o.status = Qt.binding(function() { return img.status })
        o.sourceWidth = Qt.binding(function() { return img.sourceSize.width })
        o.sourceHeight = Qt.binding(function() { return img.sourceSize.height })
        var gate = createTemporaryObject(gateComponent, tc,
                {settleDelay: tc.settle, fallbackDelay: 5000})
        gate.status = Qt.binding(function() { return img.status })
        var s = createTemporaryObject(spyComponent, tc, {target: gate, signalName: "refresh"})
        var rotationAtRefresh = []
        gate.refresh.connect(function() { rotationAtRefresh.push(o.rotation) })
        var rotationChanges = 0
        o.rotationChanged.connect(function() { ++rotationChanges })

        img.source = Qt.resolvedUrl("fixtures/wide.png")
        gate.arm()
        compare(img.status, Image.Loading)
        compare(o.rotation, 0, "not turned while the image loads")
        tryCompare(img, "status", Image.Ready, 5000)
        compare(o.rotation, 90, "turned as soon as the image is Ready")
        s.wait(1000)
        wait(tc.settle * 4)
        compare(s.count, 1, "exactly one full refresh")
        compare(rotationAtRefresh, [90], "the refresh came after the turn")
        compare(rotationChanges, 1, "no flip-flop while loading")

        // The next image is tall: it turns back, again with one refresh after.
        img.source = Qt.resolvedUrl("fixtures/tall.png")
        gate.arm()
        compare(o.rotation, 90, "still turned while the tall image loads")
        tryCompare(img, "status", Image.Ready, 5000)
        compare(o.rotation, 0)
        s.wait(1000)
        wait(tc.settle * 4)
        compare(s.count, 2)
        compare(rotationAtRefresh, [90, 0])
        compare(rotationChanges, 2)
    }
}
