import QtQuick 2.5
import QtTest 1.2
import "../../app/ui"

// Today receives its network result after the opening panel refresh. A final
// result needs a new full refresh, after the delegates have had time to draw.
TestCase {
    id: tc
    name: "TodayViewRefresh"
    when: windowShown
    visible: true
    width: 2160; height: 1620

    TodayView { id: view; anchors.fill: parent }
    SignalSpy { id: refresh; target: view; signalName: "panelRefreshRequested" }

    function state(refreshing, status) {
        return {configured: true, refreshing: refreshing, sections: [{
            id: "widgets", rev: 2, status: status || "ok", as_of: "08:00",
            error: status === "error" ? "offline" : "",
            screen: {cols: 2, rows: 1, banners: [], cells: [{
                widget: "demo.balance", view: "stat", x: 0, y: 0, w: 2, h: 1,
                title: "Balance", stat: {value: "42", label: "Available"}
            }]}
        }]}
    }

    function init() {
        view.visible = false
        view.apply({sections: []})
        view.visible = true
        refresh.clear()
    }

    function test_slow_fetch_refreshes_after_the_final_content_draws() {
        view.apply(state(true))
        wait(220) // the refresh on opening Today has already come and gone
        compare(refresh.count, 0, "no extra flash for an in-flight request")
        view.apply(state(false))
        compare(refresh.count, 0, "not before layout and paint")
        waitForRendering(view)
        refresh.wait(1000)
        compare(refresh.count, 1)
        compare(view.screen.cells[0].stat.value, "42")
        wait(220)
        compare(refresh.count, 1)
    }

    function test_cached_error_and_configuration_error_also_refresh() {
        view.apply(state(false, "error"))
        refresh.wait(1000)
        compare(refresh.count, 1)
        view.apply({configured: false, problem: "today.json: proxy is required"})
        refresh.wait(1000)
        compare(refresh.count, 2)
    }

    function test_background_result_does_not_flash_the_dashboard() {
        view.visible = false
        view.apply(state(false))
        wait(220)
        compare(refresh.count, 0)
    }

    function test_leaving_cancels_a_pending_refresh() {
        view.apply(state(false))
        view.visible = false
        wait(220)
        compare(refresh.count, 0)
    }

    function test_back_to_back_results_coalesce() {
        view.apply(state(false))
        view.apply(state(false, "error"))
        refresh.wait(1000)
        wait(220)
        compare(refresh.count, 1)
    }
}
