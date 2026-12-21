# md-to-docx-sync

Converts a Markdown document into a DOCX file, using a DOCX template.

```sh
md-to-docx-sync <input.md> <template.docx> <output.docx>
```

See [markdown-guideline.md](markdown-guideline.md) for the supported Markdown syntax.

## Requirements

- [.NET 10 SDK](https://dotnet.microsoft.com/download), needed only to build. The installed binary is self-contained and doesn't need .NET.
  - mise: `mise use -g dotnet@10`
  - Windows: `winget install Microsoft.DotNet.SDK.10`
  - macOS: `brew install --cask dotnet-sdk`

## Build and install

The scripts publish a self-contained single-file binary for the current OS and CPU into `dist/<rid>/` and then install it.

**Linux / macOS** (installs to `~/.local/bin`):

```sh
scripts/install.sh                       # build + install
scripts/install.sh --prefix /usr/local   # install to /usr/local/bin (may need sudo)
scripts/install.sh --build-only          # build only
scripts/install.sh --uninstall
```

**Windows** (installs to `%LOCALAPPDATA%\Programs\md-to-docx-sync` and adds it to your user PATH):

```powershell
scripts\install.cmd                 # or: .\scripts\install.ps1
scripts\install.cmd -InstallDir C:\Tools
scripts\install.cmd -BuildOnly
scripts\install.cmd -Uninstall
```

## Development

```sh
dotnet build
dotnet run -- sample/input.md sample/template.docx sample/output.docx
```
