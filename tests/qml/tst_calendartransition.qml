import QtQuick 2.5
import QtTest 1.2
import "../../app/ui"

TestCase {
    id: tc
    name: "CalendarTransition"
    when: windowShown
    width: 600; height: 800
    visible: true
    property int refreshes: 0
    DisplayOrientation {
        id: orientation
        status: picture.status
        sourceWidth: picture.sourceSize.width
        sourceHeight: picture.sourceSize.height
        viewWidth: tc.width; viewHeight: tc.height
    }
    Item {
        id: page
        anchors.centerIn: parent
        width: orientation.rotated ? tc.height : tc.width
        height: orientation.rotated ? tc.width : tc.height
        rotation: orientation.rotation
        Rectangle { anchors.fill: parent; color: "white" }
        Image { id: picture; anchors.fill: parent; asynchronous: true; cache: false }
    }
    DashboardRefresh {
        id: gate
        status: picture.status
        onRefresh: {
            compare(picture.status, Image.Ready)
            compare(orientation.rotation, 90)
            tc.refreshes++
        }
    }
    function test_square_dashboard_to_landscape_calendar_and_back() {
        picture.source = Qt.resolvedUrl("../../app/icon.png")
        tryCompare(picture, "status", Image.Ready)
        compare(orientation.rotation, 0)
        wait(50)
        var before = grabImage(tc)
        if (Qt.application.arguments.indexOf("-v2") >= 0)
            before.save("/tmp/remarkable-876-before.png")
        picture.source = Qt.resolvedUrl("fixtures/calendar.svg")
        gate.arm()
        tryCompare(picture, "status", Image.Ready)
        tryCompare(tc, "refreshes", 1)
        compare(picture.sourceSize.width, 2160)
        compare(picture.sourceSize.height, 1620)
        wait(50)
        var calendar = grabImage(tc)
        verify(!calendar.equals(before))
        if (Qt.application.arguments.indexOf("-v2") >= 0)
            calendar.save("/tmp/remarkable-876-calendar.png")
        picture.source = Qt.resolvedUrl("../../app/icon.png")
        tryCompare(picture, "status", Image.Ready)
        compare(orientation.rotation, 0)
    }
}
