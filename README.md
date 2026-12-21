# md-to-docx-sync

A cross-platform CLI tool that converts a Markdown document into a Microsoft Word (`.docx`) file using an existing `.docx` template.

Rather than building a blank document from scratch, `md-to-docx-sync` injects your parsed Markdown directly into your Word template—preserving its cover page, headers/footers, custom styles, Table of Contents, Table of Figures/Tables, and native Word bibliography.

## Features

- **Template-driven document assembly**: Automatically places front matter (`# Acknowledgements`, `# Abstract`), main content, and `# Appendix` (relocated after the template's References section) into the right sections of the template.
- **Heading-aware Word styles**: Maps headings (`Heading1`–`Heading4`) and applies matching body (`Body1`–`Body4`), list (`LP1`–`LP4`), and code (`Code1`–`Code4`) styles automatically.
- **Auto-numbered figures and tables**: Uses `^^^` figure containers to emit native Word `SEQ` caption fields (`Figure N:` / `Table N:`), 1 pt image borders, and custom width control via `|>`.
- **Rich tables**: Supports Markdig pipe and grid tables with column alignment, column spans (`colspan`), row spans (`rowspan`), and multi-block cell content.
- **Cross-references and hyperlinks**: Supports validated internal bookmarks (`{#id}` and `[text](#id)`) across headings, captions, and list items, plus clickable external hyperlinks.
- **Native MS Word bibliography**: Parses YAML ```` ```references ```` blocks into Word's bibliography `CustomXmlPart` and converts inline `[@key]` / `[@key1; @key2]` citations into native Word `CITATION` fields.
- **Extended Markdown syntax**: Supports underline (`<u>`), strikethrough (`~~`), selectively formatted code blocks (`fmt`), SmartyPants typography, hard page breaks (`:::pagebreak`), and explicit empty paragraphs (`&nbsp;`).
- **Automatic field refresh**: Enables `UpdateFieldsOnOpen` and marks `TOC` fields dirty so Word prompts to refresh the Table of Contents, figure/table numbers, and citations on open.

## Usage

```sh
md-to-docx-sync <input.md> <template.docx> <output.docx>
```

When opening the generated `.docx` in Microsoft Word, accept the prompt to **update fields** so the Table of Contents, Table of Figures/Tables, caption numbers, citations, and bibliography refresh properly.

See [docs/markdown-guideline.md](docs/markdown-guideline.md) for the complete guide to supported syntax, differences from standard Markdown, and MS Word-specific features.

## Template Expectations

Your `.docx` template controls the visual layout and should provide:

- **Section breaks**: At least **one** section break separating the cover/front section from the main content. If your Markdown contains a top-level `# Acknowledgements` or `# Abstract` section, the template must contain at least **two** section breaks (cover → front matter → main content).
- **Styles**: `Heading1`–`Heading4`, `Body1`–`Body4`, `LP1`–`LP4`, `Code1`–`Code4`, `Caption`, `Normal`, `Hyperlink`, and `Heading (Non-Numbered)` (used for front matter headings).
- **Optional Word fields**: Pre-placed Table of Contents, Table of Figures (`Figure`), Table of Tables (`Table`), and a `References` / `BIBLIOGRAPHY` section (used as the insertion anchor for `# Appendix`).

See [sample/template.docx](sample/template.docx) and [sample/input.md](sample/input.md) for a working example.

## Requirements

- [.NET 10 SDK](https://dotnet.microsoft.com/download) — needed only to build. The installed binary is self-contained and does not require .NET at runtime.
  - mise: `mise use -g dotnet@10`
  - Windows: `winget install Microsoft.DotNet.SDK.10`
  - macOS: `brew install --cask dotnet-sdk`

## Build and Install

The install scripts publish a self-contained single-file binary for the current OS and CPU into `dist/<rid>/` and install it.

**Linux / macOS** (installs to `~/.local/bin`):

```sh
scripts/install.sh                       # build + install
scripts/install.sh --prefix /usr/local   # install to /usr/local/bin (may need sudo)
scripts/install.sh --build-only          # build only
scripts/install.sh --uninstall
```

**Windows** (installs to `%LOCALAPPDATA%\Programs\md-to-docx-sync` and adds it to your user `PATH`):

```powershell
scripts\install.cmd                      # or: .\scripts\install.ps1
scripts\install.cmd -InstallDir C:\Tools
scripts\install.cmd -BuildOnly
scripts\install.cmd -Uninstall
```

## AI Agent Skill

Install the `/md-to-docx-sync` skill for coding agents (Claude Code, Cursor, Codex, OpenCode, etc.) using the [skills.sh](https://skills.sh/) CLI:

```sh
npx skills add mrsafalpiya/md-to-docx-sync
```

The skill lives in [skills/md-to-docx-sync/SKILL.md](skills/md-to-docx-sync/SKILL.md) and teaches agents the CLI workflow, template contract, custom Markdown syntax, and troubleshooting checks.

## Development

```sh
dotnet build
dotnet run -- sample/input.md sample/template.docx sample/output.docx
```
