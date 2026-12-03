## What

<!-- What changes and why. One package per PR where possible. -->

## Packages

<!-- e.g. `aur/samrewritten`: 1.6.5 → 1.6.6 (or "new", "removed", "moved to legacy/") -->

-

## Checklist

- [ ] Read the full PKGBUILD diff, plus any new or changed local files (scripts, patches, `.install`, configs)
- [ ] New sources come from upstream (or a trusted mirror) and are pinned by checksum; `SKIP` only for VCS sources
- [ ] `pkgrel` reset to 1 on a version bump, or incremented on a packaging-only change
- [ ] `.SRCINFO` regenerated (`makepkg --printsrcinfo > .SRCINFO`)
- [ ] Builds cleanly: `makepkg -sf` (or `extra-x86_64-build` in a clean chroot)
- [ ] Installed and smoke-tested
