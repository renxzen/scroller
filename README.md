# scroller

A lightweight, single-binary CLI that renders every image in a directory as a
scrollable HTML gallery and opens it in your default browser. No local server
required.

Built as a Rust port of a Python original.

## Demo

https://github.com/user-attachments/assets/69c1857f-5e1e-4661-bae7-a1c90ae8c35f

## Features

- **Zero server, self-contained viewer**: Template, styles, and JavaScript are
  embedded directly into the binary at build time.
- **Natural sorting**: Orders filenames naturally and case-insensitively
  (`img2` before `img10`).
- **Customizable layout**: Adjustable image width (`30%`–`100%`) and gap
  (`0`–`150px`), optional sticky header, scroll snap mode, and dark/light theme.
- **Persistent preferences**: Viewer settings are saved in browser
  `localStorage`.
- **Image details & actions**: Lazy-loaded images with file size, dimensions,
  and aspect ratio, plus one-click *Copy Name*, *Copy Path*, and *Open Original*
  buttons.
- **Keyboard-first navigation**: Vim-style and arrow key bindings, fullscreen
  preview, progress bar, and an in-viewer shortcuts modal (`?`).
- **Automatic cleanup**: Writes a temporary hidden `.scroller_view.html` file
  and removes it ~45 seconds later via a detached background process.
- **Linux file manager integration**: Built-in support for launching from the
  Nautilus right-click menu.

## Installation

### Prerequisites

- A recent Rust toolchain with Cargo (Rust 1.85+ for the 2024 edition).
- **Linux** (`xdg-open`) or **macOS** (`open`) to open the generated page in
  your default browser.

### Install with Cargo

Install directly from GitHub:

```bash
cargo install --git https://github.com/renxzen/scroller
```

Cargo installs the binary to `~/.cargo/bin/scroller`. Make sure `~/.cargo/bin`
is on your `PATH`.

To update later:

```bash
cargo install --git https://github.com/renxzen/scroller --force
```

To uninstall:

```bash
cargo uninstall scroller
```

### Install from a local clone

```bash
git clone https://github.com/renxzen/scroller
cd scroller
cargo install --path .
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
- **Empty directories**: Exits with an error if no supported images are found.
- **Temporary file**: Writes `.scroller_view.html` into the image directory,
  opens it in your browser, and deletes it ~45 seconds later via a detached
  child process (`scroller --cleanup-after <path>`). Because the page
  references images by relative filename, manually reloading after the file is
  deleted will not work.

## Keyboard Shortcuts

| Action                            | Keys                                 |
| --------------------------------- | ------------------------------------ |
| Next image                        | `Space`, `Down`, `J`                 |
| Previous image                    | `Up`, `K`                            |
| First / last image                | `Home` / `End`                       |
| Scroll slightly                   | `W` (up), `S` (down)                 |
| Narrower / wider images           | `Left`, `H`, `A` / `Right`, `L`, `D` |
| Reset width to 100%               | `0`                                  |
| Fullscreen current image          | `F`                                  |
| Toggle scroll snap                | `N`                                  |
| Toggle dark/light theme           | `T`                                  |
| Toggle shortcuts modal            | `?` or `/`                           |
| Close shortcuts / exit fullscreen | `Esc`                                |

## Nautilus Integration (Linux)

`scroller` can be launched from the Nautilus (GNOME Files) right-click menu. It
reads `NAUTILUS_SCRIPT_SELECTED_FILE_PATHS`: if the first selected path is a
directory, that directory is opened; otherwise it falls back to the current
working directory.

1. Install `scroller` using any method in [Installation](#installation) so the
   binary is available at `~/.cargo/bin/scroller`.
2. Create the script. Nautilus does not load your shell profile, so reference
   the binary by its absolute path:

   ```bash
   mkdir -p ~/.local/share/nautilus/scripts
   cat > ~/.local/share/nautilus/scripts/scroller <<'EOF'
   #!/usr/bin/env bash
   exec "$HOME/.cargo/bin/scroller"
   EOF
   chmod +x ~/.local/share/nautilus/scripts/scroller
   ```

3. Right-click a folder (or the empty space inside a folder) in Nautilus and
   select **Scripts > scroller**. If the entry does not appear, restart Nautilus
   with `nautilus -q`.

## Development

Uses [just](https://github.com/casey/just) as a task runner (or run the
equivalent `cargo` commands directly):

```bash
just run      # cargo run -- <args>
just build    # cargo build --release
just test     # cargo test
just check    # cargo fmt --check + cargo clippy --all-targets -- -D warnings
just install  # cargo install --path .
```

### Project layout

- `src/main.rs`: CLI logic, image discovery, template rendering, browser
  launch, and delayed cleanup.
- `web/scroller.html`: [Askama](https://github.com/askama-rs/askama) HTML
  template.
- `web/scroller.css`: Viewer styles (dark/light themes, layout, snap mode).
- `web/scroller.js`: Viewer interactivity, shortcuts, and `localStorage`
  persistence.
