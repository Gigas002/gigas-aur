# gigas-aur

My own PKGBUILDs. Nothing gets onto my system from the AUR directly; every
package I use is built from a PKGBUILD in this repo that I've read and approved.

## Layout

| Folder     | What's in it |
|------------|--------------|
| `aur/`     | Packages from the AUR: the ones I publish there (my own projects, Sweet themes) and third-party ones I build from here instead. |
| `private/` | Packages for my own use only: patched or trimmed forks of upstream/AUR packages, custom kernels, etc. Not published anywhere else. |
| `legacy/`  | Packages I no longer use or maintain. Kept for reference, not built. |
| `examples/`| Config examples, e.g. [`paru.conf`](examples/paru.conf) for using this repo instead of the AUR. |

Each package lives in its own directory: `<folder>/<pkgname>/PKGBUILD`, plus
`.SRCINFO` and any local files the PKGBUILD needs (scripts, `.desktop` files,
configs, `keys/pgp/*.asc`).

## Building

```sh
cd aur/<pkgname>
makepkg -si
makepkg --printsrcinfo > .SRCINFO   # after any PKGBUILD change
```

Importing a package from the AUR:

```sh
git clone https://aur.archlinux.org/<pkgname>.git /tmp/<pkgname>
# read the PKGBUILD and every file it ships or downloads, then:
mkdir private/<pkgname>
cp /tmp/<pkgname>/{PKGBUILD,.SRCINFO} private/<pkgname>/   # plus any local files
```

## Using with paru

paru can use this repo as a PKGBUILD repository in place of the AUR. See
[`examples/paru.conf`](examples/paru.conf): it adds `aur/` and `private/` as
two PKGBUILD repos and sets `Mode = rp` so the AUR itself is never queried.

```sh
paru -Sy --pkgbuilds  # refresh PKGBUILD repos
paru -S <pkgname>      # install from them
paru                  # full upgrade: official repos + PKGBUILD repos
```

## Automatic updates

Two GitHub Actions workflows keep non `-git` packages current. Both open one
PR per package, on branch `bump/<pkgname>`, with the new version, `pkgrel=1`,
updated checksums and a regenerated `.SRCINFO`. Nothing is merged automatically.

- **Check for updates** (`check-updates.yml`): runs daily over `aur/` and
  `private/`. How a package is checked:
  - it has an `update.sh`: that script is run and whatever it changes becomes
    the PR (`steam-frozen`, `linux-cachyos-bcachefs`);
  - it has a `.nvchecker.toml`: [nvchecker](https://github.com/lilydjwg/nvchecker)
    finds the latest upstream version;
  - neither: listed as "not checked" in the run summary.

  Closing a PR without merging it skips that version in later checks.
- **Bump package** (`bump.yml`): run it by hand from the Actions tab: pick
  the folder, type the package name and the new version.

The same bump works locally: `.github/scripts/bump.sh aur/<pkgname> <version>`.

If the PKGBUILD has a `_srcver=` line (the upstream version that `pkgver` is
derived from), the bump sets that instead of `pkgver`.

The repo setting *Settings → Actions → General → Allow GitHub Actions to
create and approve pull requests* must be on for the workflows to open PRs.

## Git hygiene

The root [`.gitignore`](.gitignore) keeps build output out of the tree: only
plain files directly inside a package directory are tracked. Every
subdirectory (`src/`, `pkg/`, VCS clones made by makepkg) is ignored except
`keys/`, and so are built packages, downloaded archives and logs. To track a
file that matches an ignore rule anyway (e.g. a local `.patch` or archive),
use `git add -f`.
