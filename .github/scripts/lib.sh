# Shared helpers for the update workflows. Source it, don't run it.
# Expects: cwd = repo root, GH_TOKEN set, BASE_BRANCH = branch PRs target.

# Upstream-form version a PKGBUILD is at: _srcver if defined, else pkgver.
current_version() {
    local v
    v=$(sed -n 's/^_srcver=//p' "$1/PKGBUILD")
    [[ -n $v ]] || v=$(sed -n 's/^pkgver=//p' "$1/PKGBUILD")
    v=${v//\"/}
    printf '%s\n' "${v//\'/}"
}

# pkgver-pkgrel of the pkgbase in a .SRCINFO, read from stdin.
srcinfo_version() {
    awk -F' = ' '/^\tpkgver = / && !v { v = $2 } /^\tpkgrel = / && !r { r = $2 }
                 END { if (v) print v "-" r }'
}

# A closed-unmerged PR with this exact title means "I don't want this version".
pr_declined() {
    local title=$1
    gh pr list --state closed --head "bump/$2" --json title,mergedAt \
        --jq ".[] | select(.mergedAt == null and .title == \"$title\") | .title" | grep -q .
}

# Commit the tracked changes on the working tree to bump/<name> and open or
# update its PR.
#   open_pr <name> <dir> <old> <new> <trigger> [upstream-url]
open_pr() {
    local name=$1 dir=$2 old=$3 new=$4 trigger=$5 upstream=${6:-}
    local branch="bump/$name" title="$name: $old -> $new" body existing

    git switch -q -C "$branch"
    git add -u
    if git diff --cached --quiet; then
        echo ":: $name: nothing changed"
        git switch -q "$BASE_BRANCH"
        return 0
    fi
    git -c user.name='github-actions[bot]' \
        -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
        commit -q -m "$title"
    git push -q -f origin "$branch"

    [[ -n $upstream ]] || upstream=$(awk -F' = ' '/^\turl = / { print $2; exit }' "$dir/.SRCINFO")
    body=$(cat <<BODY
Update \`$dir\`: \`$old\` → \`$new\`

- Upstream: $upstream
- Trigger: $trigger ([run]($GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID))

Version, \`pkgrel\`, checksums and \`.SRCINFO\` were updated automatically.
Closing this PR without merging skips \`$new\` in future scheduled checks.

### Review
- [ ] Upstream changes / release notes read
- [ ] PKGBUILD diff and any new sources look right
- [ ] Builds and runs (\`makepkg -si\`)
BODY
)
    existing=$(gh pr list --state open --head "$branch" --json number --jq '.[0].number // empty')
    if [[ -n $existing ]]; then
        gh pr edit "$existing" --title "$title" --body "$body" >/dev/null
        echo ":: $name: updated PR #$existing"
    else
        gh pr create --base "$BASE_BRANCH" --head "$branch" --title "$title" --body "$body"
    fi
    git switch -q "$BASE_BRANCH"
}
