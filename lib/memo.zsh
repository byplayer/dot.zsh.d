export MEMO_BASE_DIR=~/docs/memos
export MEMO_EDITOR=code

function make_memo() {
    if [ -z "$1" ]; then
        echo "usage: make_memo memo_title"
        return 1
    fi

    local today=$(date +%Y%m%d)
    local dir=${MEMO_BASE_DIR}/docs/${today[1,4]}
    mkdir -p "$dir" || return

    local memo=${dir}/${today}_$1.md
    echo "create and open ${memo}"
    ${MEMO_EDITOR} "$memo"
}
