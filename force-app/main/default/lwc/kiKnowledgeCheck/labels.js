/**
 * Texts of the Check for Existing Knowledge Articles action.
 */
export default {
    title: "Check for existing knowledge articles",
    intro: "Each Knowledge element of this import is compared with the {object} articles, published and draft. An element the articles already hold becomes Duplicate; one whose articles miss part of it becomes Missing Info in Knowledge. The review is saved on each element and summarised in the Quality Review.",
    count: "{count} element(s) to check. Only elements with status New or Need update are checked.",
    none: "There is no Knowledge element to check: only elements with status New or Need update are checked.",
    start: "Start the check",
    stop: "Stop",
    cancel: "Cancel",
    close: "Close",
    checking: "Checking {n} of {total}: {name}",
    verdictDuplicate: "Duplicate",
    verdictMissing: "Missing info",
    verdictNew: "Not found",
    failed: "Failed",
    done: "Done: {checked} checked, {duplicates} duplicate(s), {missing} with missing info, {notFound} not found. See the Quality Review.",
    stopped: "Stopped. The elements already checked are saved: {checked} checked, {duplicates} duplicate(s), {missing} with missing info."
};
