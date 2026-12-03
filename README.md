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

## Git hygiene

The root [`.gitignore`](.gitignore) keeps build output out of the tree: only
plain files directly inside a package directory are tracked. Every
subdirectory (`src/`, `pkg/`, VCS clones made by makepkg) is ignored except
`keys/`, and so are built packages, downloaded archives and logs. To track a
file that matches an ignore rule anyway (e.g. a local `.patch` or archive),
use `git add -f`.
