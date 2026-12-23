# shellcheck shell=bash
# Functions shared by the scripts in plugins/git/bin.

# Print the repository name of the origin remote, or exit with an error.
# Handles scp-like (git@host:user/repo.git), ssh:// and https:// URLs.
origin_repo_name() {
    local url name
    url=$(git remote get-url origin 2>/dev/null || echo "")
    if [[ -z "$url" ]]; then
        echo "Error: Could not get origin remote URL" >&2
        return 1
    fi

    name="${url%/}"
    name="${name%.git}"
    name="${name##*[/:]}"
    if [[ -z "$name" || "$name" == "." || "$name" == ".." ]]; then
        echo "Error: Could not parse repository name from remote URL: $url" >&2
        return 1
    fi
    printf '%s\n' "$name"
}

# Print $1 quoted as a single shell word.
shell_quote() {
    printf "'%s'\n" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"
}
