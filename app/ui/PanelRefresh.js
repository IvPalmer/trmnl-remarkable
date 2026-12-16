.pragma library

// AppLoad owns the framebuffer above the loaded app. Search the ancestor
// itself as well as its children; older layouts place the app beneath it.
// A missing or incompatible controller must leave the visual fallback usable.
function request(parent) {
    var cursor = parent
    for (var depth = 0; cursor && depth < 8; ++depth) {
        var candidates = [cursor]
        var children = cursor.children || []
        for (var i = 0; i < children.length; ++i) candidates.push(children[i])
        for (var j = 0; j < candidates.length; ++j) {
            var candidate = candidates[j]
            if (candidate && typeof candidate.requestFullRefresh === "function"
                    && candidate.refreshMode !== undefined) {
                try {
                    console.log("TRMNL panel: native candidate depth=" + depth
                                + " mode=" + candidate.refreshMode
                                + " active=" + candidate.active + " visible=" + candidate.visible)
                    candidate.requestFullRefresh()
                    // This is a QML signal, not a completion acknowledgment.
                    console.log("TRMNL panel: native signal emitted; completion unacknowledged")
                    return true
                } catch (error) {
                    console.warn("TRMNL panel: native signal failed; using visual cleanup")
                    return false
                }
            }
        }
        cursor = cursor.parent
    }
    console.warn("TRMNL panel: native controller absent; using visual cleanup")
    return false
}
