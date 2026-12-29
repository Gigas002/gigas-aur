#!/usr/bin/env bash
# Check every non -git package in aur/ and private/ for a new upstream
# version and open a PR per update.
#
#   - package with update.sh:       run it, PR whatever it changed
#   - package with .nvchecker.toml: nvchecker -> bump.sh -> PR
#   - neither:                      listed as not checked
#
# Env: GH_TOKEN, BASE_BRANCH, NVCHECKER_GITHUB_TOKEN (optional, rate limits),
#      SUMMARY_FILE (optional, markdown report).
set -uo pipefail

cd "$(git rev-parse --show-toplevel)"
scripts=.github/scripts
# shellcheck source=lib.sh
source "$scripts/lib.sh"

summary=${SUMMARY_FILE:-/dev/null}
updates=() failures=() skipped=() unchecked=()

# nvchecker only takes tokens from a keyfile, not from the environment. Without
# one, GitHub allows 60 requests/hour per IP and later packages fail.
nvchecker_args=(--logger json)
if [[ -n ${NVCHECKER_GITHUB_TOKEN:-} ]]; then
    keyfile=$(mktemp)
    trap 'rm -f "$keyfile"' EXIT
    printf '[keys]\n"github.com" = "%s"\n' "$NVCHECKER_GITHUB_TOKEN" > "$keyfile"
    nvchecker_args+=(--keyfile "$keyfile")
fi

# Upstream version in vercmp-comparable form: "12.0-rc2" -> "12.0rc2" (sorts
# below 12.0), any other '-' -> '_' ("11.0-18" -> "11.0_18").
cmp_version() { sed -E 's/-(rc|alpha|beta|pre)/\1/gI; s/-/_/g' <<< "$1"; }

reset_tree() { git reset -q --hard; git switch -q "$BASE_BRANCH" 2>/dev/null || true; }

check_script() {
    local name=$1 dir=$2 old new
    old=$(git show "HEAD:$dir/.SRCINFO" | srcinfo_version)
    if ! (cd "$dir" && ./update.sh); then
        failures+=("$name: update.sh failed"); reset_tree; return
    fi
    [[ -n $(git status --porcelain --untracked-files=no) ]] || return 0
    new=$(srcinfo_version < "$dir/.SRCINFO")
    if [[ $old == "$new" ]]; then
        new="$new (sources changed)"
    fi
    if pr_declined "$name: $old -> $new" "$name"; then
        skipped+=("$name $new (PR was closed)"); reset_tree; return
    fi
    if open_pr "$name" "$dir" "$old" "$new" "scheduled check (update.sh)"; then
        updates+=("$name: $old -> $new")
    else
        failures+=("$name: opening PR failed"); reset_tree
    fi
}

check_nvchecker() {
    local name=$1 dir=$2 cur new url out log
    log=$(nvchecker -c "$dir/.nvchecker.toml" "${nvchecker_args[@]}" 2>&1)
    out=$(jq -cR --arg n "$name" 'fromjson? | select(.name == $n and .version != null)' <<< "$log" | tail -1)
    new=$(jq -r '.version // empty' <<< "$out")
    url=$(jq -r '.url // empty' <<< "$out")
    if [[ -z $new ]]; then
        printf '%s\n' "$log"
        failures+=("$name: nvchecker found no version"); return
    fi
    cur=$(current_version "$dir")
    [[ $new != "$cur" ]] || return 0
    if (( $(vercmp "$(cmp_version "$new")" "$(cmp_version "$cur")") <= 0 )); then
        skipped+=("$name: upstream $new is not newer than $cur"); return
    fi
    if pr_declined "$name: $cur -> $new" "$name"; then
        skipped+=("$name $new (PR was closed)"); return
    fi
    if ! "$scripts/bump.sh" "$dir" "$new"; then
        failures+=("$name: bump to $new failed"); reset_tree; return
    fi
    if open_pr "$name" "$dir" "$cur" "$new" "scheduled check" "$url"; then
        updates+=("$name: $cur -> $new")
    else
        failures+=("$name: opening PR failed"); reset_tree
    fi
}

for dir in aur/*/ private/*/; do
    dir=${dir%/} name=${dir##*/}
    [[ $name == *-git ]] && continue
    echo "::group::$dir"
    if [[ -x $dir/update.sh ]]; then
        check_script "$name" "$dir"
    elif [[ -f $dir/.nvchecker.toml ]]; then
        check_nvchecker "$name" "$dir"
    else
        unchecked+=("$name")
    fi
    echo "::endgroup::"
done

{
    echo "## Update check"
    section() { local t=$1; shift; (( $# )) || return 0; echo; echo "### $t"; printf -- '- %s\n' "$@"; }
    section "PRs opened / updated" "${updates[@]}"
    section "Failed" "${failures[@]}"
    section "Skipped" "${skipped[@]}"
    section "Not checked (no update.sh or .nvchecker.toml)" "${unchecked[@]}"
    (( ${#updates[@]} + ${#failures[@]} )) || { echo; echo "Everything is up to date."; }
} | tee -a "$summary"

(( ${#failures[@]} == 0 ))
