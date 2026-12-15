import QtQuick 2.5
import QtTest 1.2
import "../../app/ui/PanelRefresh.js" as PanelRefresh

TestCase {
    name: "PanelRefresh"
    property int calls: 0
    Component {
        id: nativeController
        Item {
            property int refreshMode: 0
            signal requestFullRefresh()
            onRequestFullRefresh: calls++
        }
    }
    function init() { calls = 0 }
    function controller() {
        return {refreshMode: 0, requestFullRefresh: function() { calls++ }}
    }
    function test_qml_signal_on_sibling_controller() {
        var nativeItem = createTemporaryObject(nativeController, this)
        verify(nativeItem)
        verify(PanelRefresh.request({children: [nativeItem]}))
        compare(calls, 1)
    }
    function test_qml_signal_on_ancestor_controller() {
        var nativeItem = createTemporaryObject(nativeController, this)
        verify(nativeItem)
        verify(PanelRefresh.request({parent: nativeItem}))
        compare(calls, 1)
    }
    function test_sibling_controller() {
        verify(PanelRefresh.request({children: [{}, controller()]}))
        compare(calls, 1)
    }
    function test_controller_is_an_ancestor() {
        verify(PanelRefresh.request({parent: controller()}))
        compare(calls, 1)
    }
    function test_absent_controller_selects_fallback() {
        verify(!PanelRefresh.request({children: [{}]}))
        compare(calls, 0)
    }
    function test_incompatible_controller_selects_fallback() {
        verify(!PanelRefresh.request({refreshMode: 0, requestFullRefresh: 42}))
        compare(calls, 0)
    }
    function test_native_failure_selects_fallback() {
        verify(!PanelRefresh.request({refreshMode: 0,
            requestFullRefresh: function() { throw new Error("incompatible native API") }}))
        compare(calls, 0)
    }
}
