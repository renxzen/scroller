# scroller (.NET / C# Edition)

A sleek, enterprise-grade CLI that renders every image in a directory as a
scrollable HTML gallery and opens it in your default browser. No local server
required.

Built as a **C# (.NET)** port of a Rust port of a Python original.

> Now with 100% more `namespace Scroller;` and Windows support too.

## Features

- **Single self-contained app**: `web/scroller.css` and `web/scroller.js` are
  embedded directly into the assembly as `EmbeddedResource`s.
- **Natural sorting**: Case-insensitive natural filename ordering (`img2.png`
  before `img10.png`).
- **Safe HTML & JSON output**: Uses `WebUtility.HtmlEncode` and
  `System.Text.Json.JsonSerializer`.
- **Customizable layout**: Adjustable image width (`30%`–`100%`) and gap
  (`0`–`150px`), optional sticky header, scroll snap mode, and dark/light theme.
- **Persistent preferences**: Viewer settings are saved in browser
  `localStorage`.
- **Image details & actions**: Lazy-loaded images with file size (`B`/`KB`/`MB`),
  dimensions, and aspect ratio, plus *Copy Name*, *Copy Path*, and *Open
  Original* buttons.
- **Keyboard-first navigation**: Vim-style and arrow key bindings, fullscreen
  preview, progress bar, and an in-viewer shortcuts modal (`?`).
- **Cross-platform browser launch**: Supports **Linux** (`xdg-open`), **macOS**
  (`open`), and **Windows** (`cmd /c start`).
- **Automatic cleanup**: Writes `.scroller_view.html` and deletes it ~45
  seconds later via a detached `--cleanup-after <path>` process.
- **Linux file manager integration**: Supports launching from Nautilus via
  `NAUTILUS_SCRIPT_SELECTED_FILE_PATHS`.

## Prerequisites

- [.NET SDK 11.0+](https://dotnet.microsoft.com/download)
  - macOS: `brew install dotnet`

## Usage

```bash
cd ~/Pictures/some-folder
dotnet run --project /path/to/scroller
```

Or publish a standalone binary:

```bash
dotnet publish -c Release -o dist
./dist/scroller
```

## Development

```bash
just run      # dotnet run -- <args>
just build    # dotnet build -c Release
just publish  # dotnet publish -c Release -o dist
just check    # dotnet build --no-incremental (TreatWarningsAsErrors enabled)
```

### Project layout

- `Scroller.csproj`: .NET project file embedding `web/scroller.css` and
  `web/scroller.js`.
- `src/Program.cs`: CLI logic, natural sorting, HTML rendering, browser launch,
  and delayed cleanup.
- `web/scroller.css`: Viewer styles (dark/light themes, layout, snap mode).
- `web/scroller.js`: Viewer interactivity, shortcuts, and `localStorage`
  persistence.
