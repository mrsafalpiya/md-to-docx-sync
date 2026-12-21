---
name: md-to-docx-sync
description: >-
  Author, edit, validate, and convert Markdown documents for Microsoft Word using
  the md-to-docx-sync CLI and DOCX templates. Use when the user invokes
  /md-to-docx-sync, writes or reviews Markdown targeting md-to-docx-sync, runs
  md-to-docx-sync to generate a .docx file, configures figures/captions/tables,
  cross-references, citations, or Word bibliography blocks, or troubleshoots
  md-to-docx-sync conversion errors and warnings.
---

# md-to-docx-sync

`md-to-docx-sync` is a cross-platform CLI tool (.NET 10, compiled as a self-contained binary) that converts a Markdown document into a Microsoft Word (`.docx`) file by injecting content into an existing `.docx` template. It preserves template cover pages, headers/footers, custom styles, Table of Contents, Table of Figures/Tables, and native Word bibliography fields.

## CLI Usage

```sh
md-to-docx-sync <input.md> <template.docx> <output.docx>
```

- All three positional arguments are required.
- Relative image paths in `<input.md>` are resolved relative to the directory containing `<input.md>`.
- If running from the repository source instead of an installed binary:
  ```sh
  dotnet run -- <input.md> <template.docx> <output.docx>
  ```
- **When opening `<output.docx>` in Word**: Remind the user to click **Yes** on Word's *"update fields"* prompt. The tool enables `UpdateFieldsOnOpen` and marks all `TOC` fields dirty so Table of Contents, Table of Figures/Tables, `SEQ` caption numbers, citations, and bibliography refresh automatically.

## Document Structure & Template Contract

The converter injects Markdown into the `.docx` template using paragraph-level section breaks (`<w:sectPr>`):

- **Section breaks required**:
  - **1+ section breaks** (cover → main content) when there is no front matter.
  - **2+ section breaks** (cover → front matter → main content) when the Markdown contains `# Acknowledgements` or `# Abstract`. (If the template has 2+ breaks and no front matter is present, main content still goes after the 2nd break.)
- **Automatic section relocation** (first matching top-level `#` heading of each name, case-insensitive, ignoring trailing `{#id}`):
  - `# Acknowledgements` and `# Abstract` → extracted to **front matter** (section 2), always ordered `Acknowledgements` then `Abstract`, with an automatic page break between them if both exist. Styled with `Heading (Non-Numbered)` for the H1 and `Normal` for direct body paragraphs.
  - `# Appendix` → extracted and inserted **after the template's References / Bibliography section** (anchoring after the last `BIBLIOGRAPHY` field, or fallback `Heading1` titled `References`, or body end with warning), preceded by a hard page break.
- **Heading-aware Word styles**: Active heading level (`1`–`4`, default `1`) controls styles automatically:
  - Headings: `Heading1`–`Heading4` (`#####`/`######` clamp to `Heading4`).
  - Body paragraphs: `Body1`–`Body4` (`Normal` inside front matter).
  - Lists: `LP1`–`LP4` (base indent read from the template's `LP` style).
  - Code blocks (standard & `fmt`): `Code1`–`Code4`.
  - Captions: `Caption` (centered, with Word `SEQ` fields).
  - Tables: `Normal` inside cells + automatic `Normal` spacer paragraph after every table.
  - Links: `Hyperlink` run style.

## Authoring Rules (Critical Differences from Standard Markdown)

Follow these rules whenever writing or editing Markdown for `md-to-docx-sync`:

1. **Never write standalone images** (`![](img.png)`): They are **skipped** with a `[WARNING]`. Always wrap images in `^^^` figure containers.
2. **Wrap tables in `^^^`** whenever they need numbered captions or custom widths. Standalone tables render at 100% width with no caption and emit a `[WARNING]`.
3. **Table headers are not auto-bolded**: Explicitly write `**Header**` if bold header text is desired.
4. **Max heading depth is 4 (`#`–`####`)** and **max list depth is 4 levels (`0`–`3`)**. Deeper levels clamp.
5. **List item limitations**:
   - Nested lists inherit the top-level list's type (bulleted vs. numbered).
   - Inside a list item, only paragraphs and nested lists are processed; code blocks/tables nested inside list items are skipped, and multiple paragraphs inside one list item render as separate items.
6. **Use fenced code blocks only** (`` ``` `` or `~~~`). 4-space indented code blocks and raw HTML blocks (`<div>`, etc.) are not rendered.
7. **Horizontal rules (`---`) produce no output**: Safe as source dividers, never rely on them for visible lines.
8. **Top-level blockquotes (`>`) render as plain paragraphs** (no quote styling). Inside grid table cells, they render with a `> ` prefix.
9. **Underline nesting**: Always wrap emphasis inside `<u>...</u>` — write `<u>**bold underline**</u>`, **never** `**<u>bold underline</u>**` (nested `<u>` emits literal tags).
10. **Captions are plain text**: Do not put Markdown formatting or SmartyPants punctuation inside `^^^` captions (`**`/`_` are not styled and SmartyPants tokens are dropped).
11. **Avoid `[@key]` inside code spans or standard code blocks**: Raw citation pre-processing runs before Markdown parsing and turns `[@key]` into literal `«key»` even inside code.
12. **Heading punctuation & auto-IDs**: Markdig's `AutoIdentifiers` generates IDs for headings without explicit `{#id}`. If a heading contains characters outside `^[A-Za-z][A-Za-z0-9:_-]*$` (for example, a period like `## Proposal vs. Developed Features`, or starts with a digit), **add an explicit valid ID** such as `## Proposal vs. Developed Features {#proposal-vs-developed}` or validation will fail.

## Supported Syntax Cheat Sheet

### Figures, Images & Width (`^^^` and `|>`)

Supported image formats: **PNG, JPEG, GIF, BMP, TIFF**.

```markdown
^^^
![](./diagram.png)
^^^ Architecture overview {#fig-arch} |> 320
```

- Image caption appears **below** the centered, 1 pt black-bordered image as `Figure N: ...` (`SEQ Figure \* ARABIC`).
- `|> 320` sets image width in **pixels at 96 DPI** (aspect ratio preserved). Omit `|>` for original pixel dimensions.
- Put `{#target-id}` **before** `|>`.

### Tables (Pipe & Grid), Alignment, Spans & Width

```markdown
^^^
| **Key** | **Value** | **Count** |
| :--- | :---: | ---: |
| Merged two cols || 10 |
^^^ Configuration summary {#tbl-config} |> 70
```

- Table caption appears **above** the centered, black-bordered table as `Table N: ...` (`SEQ Table \* ARABIC`).
- `|> 70` sets table width as **percentage of page width (`1`–`100`, default `100`)**.
- Supports column alignment (`:---`, `:---:`, `---:`), pipe-table `colspan` (`||`), and Markdig **grid tables** with `colspan`, `rowspan` (`VerticalMerge`), and multi-block cell content (multiple paragraphs, `• `/`1. ` lists, `> ` quotes).

### Links & Cross-References

- **External links**: Any absolute URI (`https://...`, `mailto:...`) becomes a clickable Word hyperlink. Relative links (`./other.md`) render as plain text only.
- **Internal cross-references**: `[Link text](#target-id)` links to a Word bookmark defined via trailing ` {#target-id}` (preceded by whitespace, plain trailing text) on:
  - Headings (`## Install {#install}` — including Front Matter & Appendix H1s)
  - Figure/table captions (`^^^ Caption {#fig-1} |> 300`)
  - Ordered and unordered list items (`1. Step {#step-1}`, `- Item {#item-1}`)
- **Strict validation**: IDs must match `^[A-Za-z][A-Za-z0-9:_-]*$` (case-insensitive matching). Missing targets, duplicate IDs, invalid characters, or malformed markers fail conversion with `[ERROR]`.

### Inline Formatting & SmartyPants

- `**bold**`, `_italic_` / `*italic*`, `**_bold italic_**`, `~~strikethrough~~`, `<u>underline</u>`, `` `literal` `` (disables SmartyPants; uses paragraph font).
- SmartyPants automatically converts `"..."`, `'...'`, `...`, `--`, `---` to curly quotes, ellipsis, en-dash, em-dash outside code spans and standard code blocks.

### Formatted Code Blocks (`fmt`)

Use lowercase `fmt` (case-sensitive) to render a `Code1`–`Code4` paragraph with inline Markdown formatting:

````markdown
```fmt
**bold**, _italic_, <u>underline</u>, ~~strike~~
```

```fmt:bold,underline
Only **bold** and <u>underline</u> apply; _italic_ and ~~strike~~ stay literal.
```
````

- Valid options (case-insensitive, comma-separated): `bold`, `italic`, `underline`, `strikethrough`.
- Disabled syntax keeps its raw delimiter characters literally. Leading indentation is preserved. SmartyPants, links, and citations remain active.

### Page Breaks & Empty Paragraphs

```markdown
:::pagebreak
:::

&nbsp;
```

- `:::pagebreak` (case-insensitive) inserts a hard Word page break; any inner content is ignored.
- `&nbsp;` on its own paragraph inserts a non-collapsed blank line.

### Inline Citations & Bibliography (`[@key]` and ```` ```references ````)

```markdown
Prior work established this pattern [@smith2006; @chen2020].
```

- Emits native Word `CITATION` fields (grouped with `\m` when semicolon-separated) and trims any trailing space before the citation. Key characters: `[a-zA-Z0-9_:-]+`.
- Define sources in one or more YAML fenced blocks tagged `references` (case-insensitive):
  - Produces no visible body output; writes sources to Word's bibliography `CustomXmlPart` (merges into existing template bibliography, or creates one defaulting to APA 6th Edition).
  - **Automatically deletes the preceding heading** (e.g., `## References`) when at least one valid entry is parsed, so it won't duplicate the template's References section.
  - Multiple `references` blocks merge; identical duplicates are ignored; conflicting keys keep the first definition and log a `[WARNING]`.
- For the full list of all **17 Word source types**, **8 person roles**, **23 simple YAML fields**, and YAML templates, read [references/bibliography-types.md](references/bibliography-types.md).

## Running & Troubleshooting Workflow

When generating or validating a `.docx` file:

1. Run `md-to-docx-sync <input.md> <template.docx> <output.docx>` (or `dotnet run -- ...`).
2. Inspect output for `[ERROR]` and `[WARNING]` lines:
   - **`Invalid target ID '...' at heading`**: A heading's auto-generated ID contains disallowed characters (e.g., `.` or leading digit). Append an explicit `{#valid-id}` to that heading.
   - **`Unresolved cross-reference target` / `Duplicate target ID` / `Malformed target marker`**: Fix the `{#id}` placement (must be plain trailing text preceded by space, and before `|>` in captions) or matching `[text](#id)`.
   - **`Image is used without figure block` / `Table is used without figure block`**: Wrap the image or table in `^^^ ... ^^^ Caption`.
   - **`template must contain at least two section breaks`**: Either add a second section break to the template for front matter, or remove/rename `# Acknowledgements` / `# Abstract`.
   - **`Could not resolve style name 'Heading (Non-Numbered)'`**: Ensure the template defines a style named or ID'd `Heading (Non-Numbered)` for front matter headings.
   - **`Image file not found` / `Unsupported image format`**: Check path relative to `<input.md>` and confirm format is PNG, JPEG, GIF, BMP, or TIFF.
3. Re-run until there are zero `[ERROR]` lines and all unintended `[WARNING]` lines are resolved.
