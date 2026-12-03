#!/usr/bin/env bash
# Bump a package to a new upstream version.
#
#   .github/scripts/bump.sh <pkgdir> <version>
#
# Sets the version, resets pkgrel to 1, refreshes checksums (updpkgsums) and
# regenerates .SRCINFO. If the PKGBUILD defines `_srcver=` (upstream version
# that pkgver is derived from, e.g. dwproton's 11.0-17), that is set instead
# of pkgver. Downloads go to a temporary SRCDEST, never into the repo.
# Must not run as root (makepkg refuses).
set -euo pipefail

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

(( $# == 2 )) || die "usage: ${0##*/} <pkgdir> <version>"
dir=$1 ver=$2

[[ -f $dir/PKGBUILD ]] || die "no PKGBUILD in '$dir'"
[[ $ver =~ ^[A-Za-z0-9._+~-]+$ ]] || die "invalid version '$ver'"
[[ -e $dir/update.sh ]] && die "'$dir' has its own update.sh; run that instead"

cd "$dir"

if grep -q '^_srcver=' PKGBUILD; then
    var=_srcver
else
    var=pkgver
    [[ $ver == *-* ]] && die "pkgver can't contain '-': '$ver'"
fi
grep -q "^${var}=" PKGBUILD || die "no top-level '${var}=' line in $dir/PKGBUILD"

sed -i -e "s/^${var}=.*/${var}=${ver}/" -e 's/^pkgrel=.*/pkgrel=1/' PKGBUILD

SRCDEST=$(mktemp -d)
export SRCDEST
trap 'rm -rf "$SRCDEST"' EXIT

echo ":: ${dir}: ${var}=${ver}, updating checksums..."
updpkgsums
echo ":: ${dir}: regenerating .SRCINFO..."
makepkg --printsrcinfo > .SRCINFO
