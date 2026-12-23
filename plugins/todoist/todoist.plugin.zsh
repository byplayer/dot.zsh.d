# todoist plugin

# select a task from `todoist list [args...]` with fzf and close it
function _todoist_select_close() {
    local task
    task=$(todoist --color list "$@" | fzf) || return
    print -r -- "close ${task}"
    # the first column is the task id
    todoist close "${${=task}[1]}"
}

function todoist-close() {
    _todoist_select_close
}

function todoist-today-close() {
    _todoist_select_close --filter '(overdue | today)'
}
