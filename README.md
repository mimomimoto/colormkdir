<div align="center">
  <img width="300" alt="colormkdir logo" src="https://user-images.githubusercontent.com/99246880/224245097-6d4617a3-6987-43ad-81af-6b4696e7c9fc.png" />
</div>

# colormkdir

[![build](https://github.com/mimomimoto/colormkdir/actions/workflows/build.yml/badge.svg)](https://github.com/mimomimoto/colormkdir/actions/workflows/build.yml)

`colormkdir` is a macOS command-line tool that makes folders with a colored Finder icon, or recolors existing ones.

![colored folders](docs/colors.png)

- **No dependencies** — a single native Swift binary (no Python, no pip packages).
- **Always matches your macOS** — icons are generated on the fly from the system folder icon of the macOS you are running.
- **Any color** — use a built-in name, your own named colors, or any hex code.

## Installation

Requires macOS 12 or later.

### Homebrew

```sh
brew install mimomimoto/tap/colormkdir
```

### From source

```sh
git clone https://github.com/mimomimoto/colormkdir.git
cd colormkdir
swift build -c release
cp .build/release/colormkdir /usr/local/bin/   # or anywhere on your PATH
```

## Usage

```sh
colormkdir -m red Projects            # make a red folder
colormkdir -m b src docs tests        # make several blue folders
colormkdir -p -m '#00c7be' a/b/c      # make intermediate dirs too; any hex color works
colormkdir -c green Projects          # recolor an existing folder
colormkdir -r Projects                # reset to the default folder icon
colormkdir -l                         # list available colors
colormkdir -h                         # help
```

| Option | Description |
| --- | --- |
| `-m <color> <dir>...` | Make directories with a colored icon. Fails if a directory already exists. |
| `-p`, `--parents` | With `-m`, create intermediate directories and accept existing directories. |
| `-c <color> <dir>...` | Change the color of existing directories. |
| `-r <dir>...` | Reset directories to the default icon. |
| `-l` | List available colors. |
| `--version` | Show version. |

## Colors

Built-in colors follow the macOS system palette:

| Name | Short | Code |
| --- | --- | --- |
| red | `r` | `#ff3b30` |
| orange | `o` | `#ff9500` |
| yellow | `y` | `#ffcc00` |
| green | `g` | `#34c759` |
| blue | `b` | `#007aff` |
| purple | `p` | `#af52de` |
| pink | | `#ff2d55` |
| gray / grey | | `#8e8e93` |

To add your own colors or override the built-in ones, create
`~/.config/colormkdir/colors.json` (or `$XDG_CONFIG_HOME/colormkdir/colors.json`):

```json
{
  "work": "#5856d6",
  "r": "#e53935"
}
```

Changes take effect immediately.

## Upgrading from 0.0.1

- Python, `pyobjc`, `pillow` and `glob2` are no longer needed. You can uninstall them.
- `colormkdir -u` is no longer needed; icons are generated on demand.
- The color list moved from the install directory's `color_list.json` to `~/.config/colormkdir/colors.json`, and the format is unchanged. Copy your custom entries there.
- The built-in colors now use the macOS system palette.

## License

[MIT](LICENSE)
