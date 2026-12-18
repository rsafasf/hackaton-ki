/**
 * Texts of the Recalculate Contexts action.
 */
export default {
    title: "Recalculate contexts",
    intro: "Each element of this import is tagged again with the context values whose definitions apply to it, using the current values and definitions of the Knowledge Import Contexts tab. The contexts set by the import or by hand are replaced.",
    types: "Context types with active values: {types}.",
    count: "{count} element(s) to recalculate. Processed and Cancelled elements are left as they are.",
    none: "There is no element to recalculate: Processed and Cancelled elements are left as they are.",
    noValues: "No context value is active: add them in the Knowledge Import Contexts tab first.",
    start: "Recalculate",
    stop: "Stop",
    cancel: "Cancel",
    close: "Close",
    working: "Recalculating {n} of {total}: {name}",
    changed: "Changed",
    unchanged: "Unchanged",
    failed: "Failed",
    change: "{type}: {before} → {after}",
    done: "Done: {done} element(s) recalculated, {changed} changed, {failed} failed.",
    stopped: "Stopped. The elements already done are saved: {done} recalculated, {changed} changed, {failed} failed."
};
