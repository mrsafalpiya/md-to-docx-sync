# Markdown Guidelines & MS Word Feature Reference

This guide documents all Markdown syntax supported by `md-to-docx-sync`, focusing on:

1. **Differences from standard CommonMark / GFM Markdown** (behaviors, limitations, and unsupported constructs).
2. **Custom syntax additions** (Markdig extensions and converter-specific operators).
3. **MS Word-specific features** (template section placement, Word styles, native `SEQ`/`TOC`/`CITATION` fields, bookmarks, hyperlinks, and bibliography storage).

The converter parses Markdown with **Markdig** (`UseAdvancedExtensions`, `UseCustomContainers`, and `UseSmartyPants`) plus custom pre-processing for inline citations and OpenXML generation for Microsoft Word.

## Table of Contents

- [1. Differences from Standard Markdown](#1-differences-from-standard-markdown)
- [2. MS Word Document Structure & Template Integration](#2-ms-word-document-structure--template-integration)
- [3. Inline Formatting & Typography](#3-inline-formatting--typography)
- [4. Figures, Images, Tables & Width Control](#4-figures-images-tables--width-control)
- [5. Links, Cross-References & Bookmarks](#5-links-cross-references--bookmarks)
- [6. Lists](#6-lists)
- [7. Code Blocks & Formatted Code Blocks (`fmt`)](#7-code-blocks--formatted-code-blocks-fmt)
- [8. Layout & Spacing Controls](#8-layout--spacing-controls)
- [9. References, Inline Citations & Word Bibliography](#9-references-inline-citations--word-bibliography)
- [10. Quick Reference](#10-quick-reference)

---

## 1. Differences from Standard Markdown

If you are coming from standard CommonMark or GitHub Flavored Markdown (GFM), keep these key differences in mind:

| Standard Markdown Feature | Behavior in `md-to-docx-sync` |
| --- | --- |
| Standalone image (`![](img.png)`) | **Skipped** in the output with a `[WARNING]`. Images must be wrapped in a `^^^` figure container. |
| Standalone table (without `^^^`) | Renders at 100% width with **no caption or numbering**, and emits a `[WARNING]`. Wrap tables in `^^^` for numbered captions and custom widths. |
| Table header rows | Rendered like normal rows (no automatic bolding, shading, or repeating header row). Use `**Header**` explicitly for bold headers. |
| Headings `#####` and `######` | **Clamped to level 4** (`Heading4`). Only levels 1–4 exist. |
| List nesting deeper than 4 levels | **Clamped to level 3** (0-indexed: levels `0`–`3`). |
| Mixing bulleted and numbered nested lists | The top-level list determines the Word numbering definition; nested levels inherit the top-level list's bullet or number type. |
| Non-text blocks / multiple paragraphs in list items | Only paragraphs and nested lists are rendered inside list items (nested code blocks/tables are skipped); multiple paragraphs in one item become separate list items. |
| Horizontal rules (`---`, `***`, `___`) | **Omitted** (produce no visible output in the DOCX). |
| Indented code blocks (4-space indent) | **Not rendered.** Always use fenced code blocks (`` ``` `` or `~~~`). |
| HTML blocks (raw `<div>`, `<p>`, etc.) | **Not rendered.** Only inline `<u>...</u>` tags are interpreted for formatting. |
| Top-level blockquotes (`> quote`) | Rendered as regular body paragraphs (no quote indentation/styling). Inside grid table cells, lines are prefixed with `> `. |
| Relative / non-absolute links (`[doc](./other.md)`) | Rendered as **plain text** (not a hyperlink). Only `#target-id` anchors and absolute URIs (e.g., `https://...`, `mailto:...`) become clickable hyperlinks. |
| Inline code (`` `code` ``) | Emits literal text without SmartyPants, rendered in the surrounding paragraph's font/style (no monospace shading). Note: `[@key]` syntax is pre-processed into literal `«key»` even inside code spans and standard code blocks. |
| Smart typography (`"`, `'`, `--`, `---`, `...`) | **Always active** outside code spans and regular code blocks. |
| Special top-level H1 titles (`Acknowledgements`, `Abstract`, `Appendix`) | The **first** matching H1 section of each name is automatically **extracted and relocated** into dedicated template sections (front matter or after References). |
| Heading directly before a ```` ```references ```` block | Automatically **removed** so it does not duplicate the template's built-in References heading. |

---

## 2. MS Word Document Structure & Template Integration

`md-to-docx-sync` injects content into an existing `.docx` template rather than generating a blank file. Several top-level sections and Word features are handled specifically for MS Word documents.

### Template Section Breaks & Content Placement

The converter locates paragraph-level section breaks (`<w:sectPr>`) in the template body to decide where content goes:

- **Main content only** (no `# Acknowledgements` or `# Abstract`): The template must contain **at least one** section break (cover → main content). If the template has two or more section breaks, main content is still placed after the **second** section break.
- **With front matter** (`# Acknowledgements` and/or `# Abstract` present): The template must contain **at least two** section breaks:
  1. After section break 1 → **Front matter** (`Acknowledgements`, `Abstract`).
  2. After section break 2 → **Main content** (all remaining Markdown sections).

### Front Matter Sections (`# Acknowledgements` and `# Abstract`)

The first top-level H1 (`#`) section whose heading text is `Acknowledgements` or `Abstract` (case-insensitive, ignoring any trailing `{#id}`) is automatically extracted from wherever it appears in the Markdown and moved to the template's front-matter section:

```markdown
# Acknowledgements {#ack}

I would like to thank my advisor and peers for their support.

# Abstract {#abstract}

This report presents the architecture and evaluation of the system.
```

- **Ordering**: `Acknowledgements` is always rendered first, followed by `Abstract`. If both are present, a hard page break is inserted between them automatically.
- **Styling**:
  - The H1 heading uses the template style **`Heading (Non-Numbered)`** (matched case-insensitively by style ID or style name in `styles.xml`).
  - Body paragraphs inside these sections use the **`Normal`** style instead of `Body1`–`Body4`.
  - Other blocks inside them (lists, tables, figures, etc.) are processed normally.
- **Cross-references**: Both headings can carry `{#id}` markers and be linked to with `[text](#id)`.

### Appendix Relocation (`# Appendix`)

The first top-level H1 (`#`) section whose heading text is `Appendix` (case-insensitive, ignoring any trailing `{#id}`) is automatically extracted from the main body and relocated **after the template's References / Bibliography section**, preceded by a hard page break:

```markdown
# Appendix {#appendix}

## Additional Data

Supporting tables, screenshots, and code listings go here.
```

How the insertion anchor is found in the template:

1. The last paragraph containing a Word `BIBLIOGRAPHY` field (simple or complex field).
2. Otherwise, the last `Heading1` paragraph whose text is `References` (case-insensitive).
3. Otherwise, the end of the document body (with a `[WARNING]`).

All subsections (`##`, `###`, `####`), tables, figures, lists, code blocks, and cross-references inside `# Appendix` work the same as in the main body.

### Heading-Aware Word Styles

As the converter walks through your document, it tracks the active heading level (`1`–`4`, defaulting to `1` before the first heading) and applies matching template styles automatically:

| Element | Word Style ID / Name | Notes |
| --- | --- | --- |
| Headings (`#`–`####`) | `Heading1`–`Heading4` | Levels 5–6 clamp to `Heading4` |
| Body paragraphs | `Body1`–`Body4` | Follows active heading level |
| List items | `LP1`–`LP4` | Follows active heading level; list indentation is derived from the `LP` style's left indent |
| Code blocks (standard & `fmt`) | `Code1`–`Code4` | Follows active heading level |
| Front matter H1 (`Acknowledgements` / `Abstract`) | `Heading (Non-Numbered)` | Resolved by style name or ID from template |
| Front matter paragraphs | `Normal` | Used for paragraphs inside `Acknowledgements` / `Abstract` |
| Figure & Table captions | `Caption` | Centered paragraph with Word `SEQ` field |
| Table cell text & post-table spacer | `Normal` | Cell alignment follows Markdown column alignment |
| Internal & external hyperlinks | `Hyperlink` (run style) | Applied to runs inside clickable links |

### Automatic Field & TOC Updates

When writing the output `.docx`, `md-to-docx-sync` automatically configures Word to refresh dynamic fields on open:

- Sets `<w:updateFields w:val="true"/>` in `word/settings.xml` (`UpdateFieldsOnOpen`) so `SEQ` numbers, `CITATION` fields, and `BIBLIOGRAPHY` fields update.
- Marks every existing `TOC` field in the template (Table of Contents, Table of Figures, Table of Tables—both complex fields and `<w:fldSimple>`) as `Dirty = true` so Word regenerates them reliably.

> When Microsoft Word opens the generated file and asks *"This document contains fields that may refer to other files. Do you want to update the fields in this document?"*, choose **Yes**.

---

## 3. Inline Formatting & Typography

### Basic Inline Formatting

Standard CommonMark and GFM inline formatting works in paragraphs, headings, list items, table cells, and `fmt` code blocks:

```markdown
**bold text**
_italic text_ or *italic text*
**_bold and italic_**
~~strikethrough text~~
`inline literal text`
```

- **Strikethrough (`~~`)**: Provided by Markdig's GFM extension. Requires exactly two tildes on each side.
- **Inline code (`` ` ``)**: Emits literal text without SmartyPants conversion and does not create `CITATION` fields, though note that `[@key]` patterns are pre-processed into literal `«key»` before Markdown parsing. Inline code currently uses the surrounding paragraph's font/style rather than a separate monospace run style.
- **Line breaks**: Hard/soft line breaks inside a paragraph insert an OpenXML line break (`<w:br/>`) within the same paragraph.

### Underline (`<u>`)

Standard Markdown has no underline syntax. Use inline `<u>` HTML tags (case-insensitive):

```markdown
<u>underlined text</u>
```

When combining underline with bold, italic, or strikethrough, **wrap the emphasis markers inside `<u>...</u>`**:

```markdown
<u>**bold and underlined**</u>
<u>_italic and underlined_</u>
<u>~~struck through and underlined~~</u>
```

> **Important:** Placing `<u>` *inside* emphasis markers (such as `**<u>text</u>**`) will output the literal `<u>` and `</u>` tags instead of underlining. Always put `<u>...</u>` on the outside.

### Smart Typography (SmartyPants)

ASCII punctuation is automatically converted into typographic Unicode characters everywhere outside inline code spans and standard fenced code blocks:

| You write | Output | Character |
| --- | --- | --- |
| `"text"` | “text” | Curly double quotes |
| `'text'` | ‘text’ | Curly single quotes |
| `...` | … | Horizontal ellipsis |
| `--` | – | En-dash |
| `---` | — | Em-dash |

To output literal `--`, `---`, `...`, or straight quotes, wrap the text in inline code (`` `--` ``) or a standard fenced code block.

---

## 4. Figures, Images, Tables & Width Control

### Figure Container (`^^^`)

Figures use Markdig's Figures extension (`^^^` opening and closing delimiters) combined with custom caption, width, and cross-reference handling. Wrapping an image or table in `^^^` attaches an **auto-numbered MS Word `SEQ` caption** so Word's Table of Figures and Table of Tables pick it up automatically.

#### Image with caption

```markdown
^^^
![](./path/to/image.png)
^^^ Architecture overview
```

- Renders the image **centered** with a **1 pt solid black border** (`#000000`).
- Places a centered `Caption`-styled paragraph **below** the image: `Figure <SEQ Figure \* ARABIC>: Architecture overview`.
- Figure numbers auto-increment across the document.
- Relative image paths are resolved relative to the input `.md` file's directory.
- **Supported image formats**: `PNG`, `JPEG` (`.jpg`, `.jpeg`), `GIF`, `BMP`, and `TIFF` (`.tif`, `.tiff`). Dimensions are read directly from the image file header.

#### Table with caption

```markdown
^^^
| Header 1 | Header 2 |
| -------- | -------- |
| Cell 1   | Cell 2   |
^^^ Summary of results
```

- Places a centered `Caption`-styled paragraph **above** the table: `Table <SEQ Table \* ARABIC>: Summary of results`.
- Table numbers auto-increment independently of figure numbers.
- Renders the table **centered** with single black borders (`#000000`) on all edges and cells, using `Normal` paragraph style inside cells. Header rows are not automatically bolded, shaded, or marked as repeating headers—use `**Header**` if you want bold header text.
- Automatically appends a `Normal` spacer paragraph after every table to keep visual separation from following content.

#### Important figure rules & warnings

- **Standalone images** (not wrapped in `^^^`) are **skipped** from the output and log `[WARNING] Image is used without figure block (^^^) at line N.`
- **Standalone tables** (not wrapped in `^^^`) still render at 100% width with no caption or numbering, and log `[WARNING] Table is used without figure block (^^^) at line N.`
- **Missing captions**: A `^^^` block without caption text still renders the image or table without a caption and logs a `[WARNING]`.
- **Plain-text captions**: Captions are extracted as plain text only—inline formatting (`**bold**`, `_italic_`, `<u>`) is not styled in captions, and SmartyPants tokens inside captions are dropped.

### Width Operator (`|>`)

Append `|> <number>` to the end of a figure caption to control image or table width. This is a custom syntax specific to `md-to-docx-sync`.

#### Image width (pixels at 96 DPI)

```markdown
^^^
![](./diagram.png)
^^^ Deployment diagram |> 300
```

- The value (`300`) is in **pixels**, converted to inches at **96 DPI**.
- Height is calculated automatically to preserve the original aspect ratio.
- If omitted, the image is inserted at its original pixel dimensions (at 96 DPI).

#### Table width (percentage of page width)

```markdown
^^^
| Col A | Col B |
| ----- | ----- |
| 1     | 2     |
^^^ Metrics table |> 60
```

- The value (`60`) is a **percentage of page width** (`1`–`100`, clamped to that range).
- If omitted, the table defaults to **100%** width.

#### Width syntax rules

- Format: `Caption text |> <positive-integer>`
- Caption text before `|>` must be non-empty.
- When combining with a cross-reference target ID, put `{#target-id}` **before** `|>`:

```markdown
^^^ Deployment diagram {#fig-deploy} |> 320
```

### Advanced Table Features

Because Markdig's `UseAdvancedExtensions()` enables both **Pipe Tables** and **Grid Tables**, the converter supports advanced table layouts in MS Word:

#### Column alignment

Standard Markdown alignment markers set Word paragraph justification (`Left`, `Center`, `Right`) for all cells in that column:

```markdown
^^^
| Left | Center | Right |
| :--- | :----: | ----: |
| A    | B      | 100   |
^^^ Aligned columns |> 80
```

#### Column spans (`colspan` / `GridSpan`)

In Markdig pipe tables, consecutive trailing pipes merge cells horizontally:

```markdown
^^^
| Category | Metric A | Metric B |
| -------- | -------- | -------- |
| Merged header spanning two columns || Value |
| Row 2    | 10       | 20       |
^^^ Pipe table with column span
```

#### Row spans (`rowspan` / `VerticalMerge`) & multi-block cells (Grid Tables)

Markdig grid tables support both horizontal spans (`colspan`) and vertical merges (`rowspan`), as well as multiple paragraphs, lists, and blockquotes inside a single cell:

```markdown
^^^
+------------+----------------------+
| Group      | Details              |
+============+======================+
| Backend    | - API gateway        |
|            | - Auth service       |
|            +----------------------+
|            | > Runs on .NET 10    |
+------------+----------------------+
^^^ Grid table with row span and rich cell content
```

Inside table cells:
- Multiple paragraphs are separated by line breaks.
- Unordered list items are rendered with `• ` prefixes; ordered list items with `1. `, `2. `, etc.
- Blockquotes are rendered with `> ` prefixes.
- Inline formatting, links, and citations work inside table cells.

---

## 5. Links, Cross-References & Bookmarks

### External Hyperlinks

Any standard Markdown link whose URL is a valid **absolute URI** (such as `https://...`, `http://...`, `mailto:...`) is converted into a clickable MS Word external hyperlink styled with the `Hyperlink` run style:

```markdown
See the [Open XML SDK documentation](https://learn.microsoft.com/en-us/office/open-xml/open-xml-sdk)
or email [support](mailto:support@example.com).
```

> **Note:** Relative or non-absolute links (e.g., `[other file](./notes.md)`) are not converted into Word hyperlinks; only their link text is rendered as plain text.

### Internal Cross-References & Bookmarks

Create internal links within the document using standard Markdown anchor links:

```markdown
See [Installation](#install), [Configuration table](#tbl-config), and [Smoke check](#check-smoke).
```

Targets are defined with a trailing `{#target-id}` marker, which creates an MS Word bookmark (`BookmarkStart` / `BookmarkEnd`) on that element and links to it with an internal anchor hyperlink (`Hyperlink` run style).

#### Supported target types

1. **Headings** (including `# Acknowledgements`, `# Abstract`, and `# Appendix`):

   ```markdown
   ## Installation {#install}
   ```

2. **Figure captions** (place `{#id}` before `|>`):

   ```markdown
   ^^^
   ![](./image.png)
   ^^^ Deployment diagram {#fig-deploy} |> 320
   ```

3. **Table captions** (place `{#id}` before `|>`):

   ```markdown
   ^^^
   | Key | Value |
   | --- | ----- |
   | A   | B     |
   ^^^ Configuration table {#tbl-config} |> 60
   ```

4. **Ordered and unordered list items**:

   ```markdown
   1. Install dependencies {#step-install}
   - Run smoke checks {#check-smoke}
   ```

#### Target ID rules & strict validation

Cross-reference validation is **strict**—conversion aborts with `[ERROR]` if any validation check fails:

- **Allowed ID pattern**: `^[A-Za-z][A-Za-z0-9:_-]*$` (must start with a letter; may contain letters, digits, `:`, `_`, `-`).
- **Case-insensitive matching**: `#Install` and `#install` refer to the same target.
- **Uniqueness**: Duplicate target IDs fail conversion.
- **Resolution**: Every `[text](#id)` link must point to a defined target ID.
- **Placement**: Target markers must be plain trailing text preceded by whitespace (e.g., `## Title {#id}`, not `## **Title {#id}**` and not `## Title{#id}`).
- **Auto-generated heading IDs note**: Because Markdig's `AutoIdentifiers` extension is enabled, headings without an explicit `{#id}` automatically receive an ID derived from their text. If a heading contains punctuation that produces a character outside the allowed pattern (for example, a period such as `## Proposal vs. Developed Features`), give the heading an explicit valid ID (e.g., `## Proposal vs. Developed Features {#proposal-vs-developed}`).

---

## 6. Lists

Standard unordered (`-`, `*`, `+`) and ordered (`1.`) lists are converted into native Word multi-level lists (`NumberingDefinitionsPart` with `HybridMultilevel` definitions so pressing `Tab` in Word behaves naturally).

### Nesting & Styling

- **Maximum depth**: **4 levels** (`0`–`3`). Deeper nesting is clamped to level `3`.
- **Paragraph style**: Uses `LP1`–`LP4` depending on the current heading level. Base indentation is read from the active `LP` style in your template (+ 0.5 in per nesting level, with a 0.25 in hanging indent).
- **Marker cycling**:
  - Bulleted lists cycle through: solid bullet (`●`), hollow circle (`○`), square (`■`).
  - Numbered lists cycle through: decimal (`1.`), lowercase letter (`a.`), lowercase Roman (`i.`).

```markdown
- Level 0 (●)
  - Level 1 (○)
    - Level 2 (■)
      - Level 3 (●, maximum depth)
```

> **Note on mixed nested lists & list item children:**
> - The numbering style (bulleted vs. numbered) is created once at the top level (`level 0`). Nesting an ordered list inside a bulleted list (or vice versa) keeps the top-level list's bullet or numbering style.
> - Inside a list item, only paragraphs and nested lists are processed. Nested code blocks or tables inside list items are skipped, and multiple paragraphs within a single list item render as separate bullet/numbered items.

---

## 7. Code Blocks & Formatted Code Blocks (`fmt`)

### Standard Fenced Code Blocks

Use triple backticks (`` ``` ``) or tildes (`~~~`):

````markdown
```csharp
Console.WriteLine("Hello, world!");
```
````

- Rendered as a single paragraph using the `Code1`–`Code4` style (matching the active heading level), with lines separated by line breaks (`<w:br/>`).
- Content is emitted verbatim—no inline formatting, no SmartyPants, and no `CITATION` fields. *(Note: because citation pre-processing runs on the raw Markdown before parsing, literal `[@key]` sequences inside standard code blocks are rewritten to `«key»`.)*
- Language tags (such as `csharp`, `json`, `bash`) are accepted and ignored (no syntax highlighting is applied), except for the special tags `references` and `fmt` / `fmt:...`.
- Indented code blocks (4 spaces without fences) are **not supported**.

### Formatted Code Blocks (`fmt`)

To apply inline Markdown formatting inside a `Code1`–`Code4`-styled block, use lowercase `fmt` as the language identifier.

#### Enable all formatting (`fmt`)

Enables **bold**, **italic**, **underline**, and **strikethrough**:

````markdown
```fmt
This is **bold**, _italic_, <u>underlined</u>, and ~~struck through~~.
  Indented line with <u>**bold underline**</u>.
```
````

#### Enable specific formatting types (`fmt:<options>`)

Append a colon and a comma-separated list of options to enable only specific formatting types:

````markdown
```fmt:bold,italic
This is **bold** and _italic_, while ~~this~~ and <u>this</u> stay literal.
```
````

````markdown
```fmt:underline
Only <u>underline</u> is applied; **bold** and _italic_ appear with their markers.
```
````

| Option | Effect |
| --- | --- |
| `bold` | Enables bold (`**text**` / `__text__`) |
| `italic` | Enables italic (`_text_` / `*text*`) |
| `underline` | Enables underline (`<u>text</u>`) |
| `strikethrough` | Enables strikethrough (`~~text~~`) |

#### Important notes for `fmt` blocks

- **Disabled syntax stays literal**: When an option is disabled, its raw delimiters are preserved in the output (e.g., `**text**`, `~~text~~`, `<u>text</u>`), making it easy to show syntax examples without losing characters.
- **Leading whitespace is preserved**: Indentation at the start of each line is extracted before inline parsing so indented lines are never misread as Markdown code blocks.
- **Line-by-line inline parsing**: Each line is parsed independently as inline content; block constructs (headings, lists) are not created inside `fmt` blocks.
- **Pipeline features remain active**: Smart typography (SmartyPants), links, and inline citations (`[@key]`) are still processed on `fmt` lines.
- **Case sensitivity**: The `fmt` identifier itself is case-sensitive (must be lowercase `fmt`), whereas option names (`bold`, `italic`, `underline`, `strikethrough`) are case-insensitive.
- **Unknown options**: Unrecognized option names emit a `[WARNING]` and are ignored.

---

## 8. Layout & Spacing Controls

### Hard Page Break (`:::pagebreak`)

Use a Markdig custom container with `pagebreak` (case-insensitive) to insert a Word page break:

```markdown
:::pagebreak
:::
```

- Inserts a `Body1`–`Body4` paragraph containing a hard page break (`<w:br w:type="page"/>`).
- Any content placed inside the `:::pagebreak` container is ignored; only the page break is emitted.

### Empty Paragraph (`&nbsp;`)

To insert a non-collapsed blank paragraph for extra vertical spacing:

```markdown
&nbsp;
```

### Horizontal Rules (`---`)

Thematic breaks (`---`, `***`, `___`) are recognized and intentionally produce **no visible output** in the DOCX. Use them freely as source-level section dividers in your Markdown file.

---

## 9. References, Inline Citations & Word Bibliography

`md-to-docx-sync` integrates directly with Microsoft Word's native **References / Bibliography** system (`CustomXmlPart` using the Office Open XML bibliography schema).

### Inline Citations (`[@key]`)

Cite sources inline with `[@key]`, or combine multiple sources with semicolons:

```markdown
This follows established REST design principles [@fielding2000].
Multiple sources support this approach [@humble2010; @fowler2018].
```

- Allowed key characters: `[a-zA-Z0-9_:-]+`.
- Emits native Word `CITATION` fields (`CITATION key \l 1033`, with `\m firstKey` to merge grouped citations).
- Placeholder text `[key]` is displayed until Word updates fields on open.
- Trailing spaces immediately before a citation are trimmed automatically because Word's citation field rendering supplies spacing.
- Because citation pre-processing runs on raw Markdown before Markdig parses code spans or fenced code blocks, writing `[@key]` inside inline code or a standard code block outputs literal `«key»` instead of `[@key]`.

### Defining Sources (`references` block)

Define bibliography entries in one or more fenced YAML blocks using `references` (case-insensitive) as the language identifier:

````markdown
## References

```references
- key: smith2006
  type: Book
  author: Smith, John D; Doe, Jane
  title: How to Write Bibliographies
  year: 2006
  city: Chicago
  publisher: Adventure Works Press
  edition: 2nd

- key: chen2020
  type: JournalArticle
  author: Chen, Jacky
  title: Modern Citation Systems
  journalName: Adventure Works Monthly
  year: 2020
  pages: 50-62
  volume: III
  issue: 12
```
````

#### How `references` blocks are processed

- **No visible body output**: Sources are written into the DOCX's bibliography `CustomXmlPart` and rendered by your template's `BIBLIOGRAPHY` field.
- **Preceding heading removed**: When a `references` block contains at least one valid entry, the converter automatically removes the last preceding heading (such as `## References`) so it does not duplicate the template's own References heading.
- **Multiple blocks & duplicates**: Multiple `references` blocks in the same Markdown file are merged. Matching keys are compared case-insensitively:
  - Identical definitions are skipped silently.
  - Conflicting definitions keep the first one and log a `[WARNING]`.
- **Template merging**:
  - If the template already has a bibliography `CustomXmlPart`, new sources are merged into it (skipping keys already present in the template).
  - Otherwise, a new bibliography `CustomXmlPart` is created defaulting to **APA 6th Edition** (you can switch citation styles anytime inside Word).

### Supported Source Types

All 17 MS Word bibliography source types are supported via the `type` field. Unrecognized values default to `Misc`.

| YAML `type` | Word Source Type |
| --- | --- |
| `Book` | Book |
| `BookSection` | Book Section |
| `JournalArticle` | Journal Article |
| `ArticleInAPeriodical` | Article in a Periodical |
| `ConferenceProceedings` | Conference Proceedings |
| `Report` | Report |
| `WebSite` | Web site |
| `DocumentFromWebSite` | Document From Web site |
| `ElectronicSource` | Electronic Source |
| `Art` | Art |
| `SoundRecording` | Sound Recording |
| `Performance` | Performance |
| `Film` | Film |
| `Interview` | Interview |
| `Patent` | Patent |
| `Case` | Case |
| `Misc` | Miscellaneous |

### Person Fields & Roles

Person fields use `Last, First` format, with multiple people separated by semicolons (`Last1, First1; Last2, First2`). Corporate or single-name entries can omit the comma (e.g., `Microsoft Corporation`).

| YAML field | Used by |
| --- | --- |
| `author` | `Book`, `BookSection`, `JournalArticle`, `ArticleInAPeriodical`, `ConferenceProceedings`, `Report`, `WebSite`, `DocumentFromWebSite`, `ElectronicSource`, `Misc` |
| `editor` | `BookSection` |
| `artist` | `Art` |
| `composer` | `SoundRecording` |
| `director` | `Film` |
| `writer` | `Performance` |
| `interviewee` | `Interview` |
| `inventor` | `Patent` |

### All Supported Simple Fields

Every field except `key` and `type` is optional. Numbers such as `year` or `day` can be written as YAML numbers or strings.

`title`, `year`, `month`, `day`, `yearAccessed`, `monthAccessed`, `dayAccessed`, `city`, `publisher`, `edition`, `pages`, `volume`, `issue`, `url`, `bookTitle`, `journalName`, `periodicalTitle`, `nameOfWebPage`, `institution`, `productionCompany`, `countryRegion`, `patentNumber`, `reporter`.

*(Unrecognized field names are ignored.)*

### YAML Examples per Source Type

#### Book

```yaml
- key: example
  type: Book
  author: Last, First; Last2, First2
  title: Book Title
  year: 2006
  city: Chicago
  publisher: Publisher Name
  edition: 2nd
```

#### Book Section

```yaml
- key: example
  type: BookSection
  author: Last, First
  title: Chapter Title
  bookTitle: Book Title
  year: 2006
  pages: 50-62
  city: Chicago
  publisher: Publisher Name
  editor: Last, First
```

#### Journal Article

```yaml
- key: example
  type: JournalArticle
  author: Last, First
  title: Article Title
  journalName: Journal Name
  year: 2006
  pages: 50-62
  volume: III
  issue: 12
```

#### Article in a Periodical

```yaml
- key: example
  type: ArticleInAPeriodical
  author: Last, First
  title: Article Title
  periodicalTitle: Periodical Name
  year: 2006
  month: January
  day: 1
  pages: 50-62
```

#### Conference Proceedings

```yaml
- key: example
  type: ConferenceProceedings
  author: Last, First
  title: Paper Title
  year: 2006
  city: Chicago
  publisher: Publisher Name
```

#### Report

```yaml
- key: example
  type: Report
  author: Last, First
  title: Report Title
  year: 2006
  publisher: Publisher Name
  city: Chicago
```

#### Web site

```yaml
- key: example
  type: WebSite
  author: Last, First
  nameOfWebPage: Page Title
  yearAccessed: 2024
  monthAccessed: January
  dayAccessed: 15
  url: https://www.example.com
```

#### Document From Web site

```yaml
- key: example
  type: DocumentFromWebSite
  author: Last, First
  nameOfWebPage: Page Title
  year: 2006
  month: January
  day: 1
  yearAccessed: 2024
  monthAccessed: January
  dayAccessed: 15
  url: https://www.example.com
```

#### Electronic Source

```yaml
- key: example
  type: ElectronicSource
  author: Last, First
  title: Source Title
  city: Chicago
  publisher: Publisher Name
  year: 2006
```

#### Art

```yaml
- key: example
  type: Art
  artist: Last, First
  title: Artwork Title
  institution: Gallery Name
  year: 2006
```

#### Sound Recording

```yaml
- key: example
  type: SoundRecording
  composer: Last, First
  title: Recording Title
  productionCompany: Company Name
  year: 2006
```

#### Performance

```yaml
- key: example
  type: Performance
  writer: Last, First
  title: Performance Title
  productionCompany: Company Name
  city: Chicago
  year: 2006
```

#### Film

```yaml
- key: example
  type: Film
  director: Last, First
  title: Film Title
  productionCompany: Company Name
  countryRegion: United States of America
  year: 2006
```

#### Interview

```yaml
- key: example
  type: Interview
  interviewee: Last, First
  title: Interview Title
  year: 2006
  month: January
  day: 1
```

#### Patent

```yaml
- key: example
  type: Patent
  inventor: Last, First
  title: Patent Title
  year: 2006
  countryRegion: United States of America
  patentNumber: 123 456
```

#### Case

```yaml
- key: example
  type: Case
  title: Case Title
  reporter: Supreme Court Reporter
  year: 2006
```

#### Miscellaneous

```yaml
- key: example
  type: Misc
  author: Last, First
  title: Title
  year: 2006
  city: Chicago
  publisher: Publisher Name
```

---

## 10. Quick Reference

| Feature | Syntax | Notes |
| --- | --- | --- |
| Front matter sections | `# Acknowledgements`, `# Abstract` | Extracted to template section 2 (`Heading (Non-Numbered)` + `Normal`); requires ≥2 section breaks |
| Appendix relocation | `# Appendix` | Extracted and inserted after template References with a preceding page break |
| Headings | `#` to `####` | Maps to `Heading1`–`Heading4`; levels 5–6 clamp to 4; updates active `Body`/`LP`/`Code` style level |
| Lists | `-` / `1.` | Up to 4 levels (`0`–`3`), `LP1`–`LP4` style, Word multi-level numbering |
| Underline | `<u>text</u>` | Wrap emphasis inside `<u>`: `<u>**bold**</u>` |
| Strikethrough | `~~text~~` | GFM double tilde |
| Smart typography | `"..."`, `'...'`, `--`, `---`, `...` | Automatic curly quotes, en/em dashes, ellipsis |
| Figure with image | `^^^` + `![](path)` + `^^^ Caption` | Centered, 1 pt black border, `Figure N:` `SEQ` caption below; PNG/JPEG/GIF/BMP/TIFF |
| Figure with table | `^^^` + table + `^^^ Caption` | Centered, black borders, `Table N:` `SEQ` caption above, post-table spacer |
| Image width | `^^^ Caption \|> 300` | Pixels at 96 DPI; preserves aspect ratio |
| Table width | `^^^ Caption \|> 60` | Percentage of page width (`1`–`100`, default `100`) |
| Advanced tables | Pipe & Grid tables | Column alignment (`:---:`), `colspan`, `rowspan`, multi-block cells |
| Target bookmark | `Text {#target-id}` | Headings, captions (before `\|>`), list items; `^[A-Za-z][A-Za-z0-9:_-]*$` |
| Internal cross-reference | `[Text](#target-id)` | Clickable Word bookmark link; strictly validated |
| External hyperlink | `[Text](https://...)` | Clickable Word external hyperlink for absolute URIs |
| Standard code block | `` ```lang `` | `Code1`–`Code4`, literal text, no syntax highlighting |
| Formatted code block | `` ```fmt `` / `` ```fmt:bold,italic `` | `Code1`–`Code4` with selective inline formatting; disabled syntax stays literal |
| Page break | `:::pagebreak` ... `:::` | Inserts hard Word page break |
| Empty paragraph | `&nbsp;` | Non-collapsed blank line |
| Horizontal rule | `---` | Ignored (no visible DOCX output) |
| Inline citation | `[@key]` / `[@key1; @key2]` | Native Word `CITATION` field (grouped with `\m`) |
| Bibliography sources | `` ```references `` | YAML entries written to Word bibliography `CustomXmlPart`; removes preceding heading |
