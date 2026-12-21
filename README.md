# scroller (COBOL Enterprise Edition)

A battle-tested, mainframe-ready CLI that renders every image in a directory as a
scrollable HTML gallery and opens it in your default browser. No local server
required.

Built as a **COBOL** port of a Rust port of a Python original.

> Because why settle for a borrow checker when you can have `DATA DIVISION.`?

## Features

- **Mainframe reliability**: Written in free-format GnuCOBOL (`src/scroller.cob`)
  with zero warnings under `cobc -Wall`.
- **Natural sorting in pure COBOL**: Shell sort with case-insensitive natural
  comparison (`img2.png` before `img10.png`) implemented directly in the
  `PROCEDURE DIVISION`.
- **HTML & JSON escaping in pure COBOL**: Safe rendering of filenames and paths
  containing `&`, `<`, `>`, `"`, `'`, and `\`.
- **Customizable layout**: Adjustable image width (`30%`–`100%`) and gap
  (`0`–`150px`), optional sticky header, scroll snap mode, and dark/light theme.
- **Persistent preferences**: Viewer settings are saved in browser
  `localStorage`.
- **Image details & actions**: Lazy-loaded images with file size (`B`/`KB`/`MB`),
  dimensions, and aspect ratio, plus *Copy Name*, *Copy Path*, and *Open
  Original* buttons.
- **Keyboard-first navigation**: Vim-style and arrow key bindings, fullscreen
  preview, progress bar, and an in-viewer shortcuts modal (`?`).
- **Automatic cleanup**: Writes a temporary hidden `.scroller_view.html` file
  and removes it ~45 seconds later via a detached background process
  (`CBL_OC_NANOSLEEP` + `CBL_DELETE_FILE`).
- **Linux file manager integration**: Built-in support for launching from the
  Nautilus right-click menu via `NAUTILUS_SCRIPT_SELECTED_FILE_PATHS`.

## Installation

### Prerequisites

- [GnuCOBOL](https://gnucobol.sourceforge.io/) (`cobc` 3.x):
  - macOS: `brew install gnucobol`
  - Debian/Ubuntu: `sudo apt install gnucobol`
  - Fedora: `sudo dnf install gnucobol`
- **Linux** (`xdg-open`) or **macOS** (`open`) to open the generated page in
  your default browser.

### Build from source

```bash
git clone https://github.com/renxzen/scroller
cd scroller
make build
```

Run `./scroller` from inside the repository or keep `web/` next to the binary
(or one directory above it).

### Install

```bash
make install   # installs to ~/.local/bin/scroller
```

## Usage

Run `scroller` inside a directory containing images:

```bash
cd ~/Pictures/some-folder
scroller
```

- **Supported formats**: `.png`, `.jpg`, `.jpeg`, `.webp`, `.gif`, `.svg`,
  `.bmp`, `.tiff`, `.ico` (case-insensitive).
- **Non-recursive**: Only scans the target directory itself, not subdirectories.
- **Empty directories**: Exits with code `1` if no supported images are found.
- **Temporary file**: Writes `.scroller_view.html` into the image directory,
  opens it in your browser, and deletes it ~45 seconds later via a detached
  child process (`scroller --cleanup-after <path>`).

## Development

Uses `make` or [just](https://github.com/casey/just):

```bash
make build    # cobc -x -O2 -free -Wall -o scroller src/scroller.cob
make test     # runs smoke test with temporary images
make check    # cobc -fsyntax-only -free -Wall src/scroller.cob
make install  # installs binary to ~/.local/bin/scroller
```

### Project layout

- `src/scroller.cob`: Full CLI implementation in GnuCOBOL (discovery, natural
  sort, escaping, HTML rendering, browser launch, and delayed cleanup).
- `web/scroller.css`: Viewer styles (dark/light themes, layout, snap mode).
- `web/scroller.js`: Viewer interactivity, shortcuts, and `localStorage`
  persistence.
- `Makefile` / `justfile`: Build, syntax check, and smoke test targets.
