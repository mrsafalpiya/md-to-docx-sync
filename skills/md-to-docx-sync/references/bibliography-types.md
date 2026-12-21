# Word Bibliography Source Types & YAML Schema

Define bibliography sources inside one or more fenced YAML blocks with the `references` language tag (case-insensitive):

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
```
````

## Rules

- **Required fields**: `key` (must match `[@key]`, characters `[a-zA-Z0-9_:-]+`, compared case-insensitively) and `type`. All other fields are optional.
- **Unrecognized `type`**: Defaults to `Misc`.
- **Unrecognized field names**: Silently ignored.
- **Person format**: `Last, First` separated by `;` for multiple people (e.g., `Humble, Jez; Farley, David`). Organizations/single names can omit the comma (e.g., `Microsoft Corporation`).
- **Numbers**: `year`, `day`, `yearAccessed`, `dayAccessed`, etc. can be YAML integers or strings.
- **Preceding heading**: The converter removes the last preceding heading above any `references` block with ≥1 valid entry so it does not duplicate the template's References heading.
- **Duplicates**: Across multiple `references` blocks, identical duplicates are skipped; conflicting definitions keep the first and log a `[WARNING]`. Keys already present in the template's bibliography `CustomXmlPart` are preserved.

## Supported Person Roles (8)

| YAML Field | Used By |
| --- | --- |
| `author` | `Book`, `BookSection`, `JournalArticle`, `ArticleInAPeriodical`, `ConferenceProceedings`, `Report`, `WebSite`, `DocumentFromWebSite`, `ElectronicSource`, `Misc` |
| `editor` | `BookSection` |
| `artist` | `Art` |
| `composer` | `SoundRecording` |
| `director` | `Film` |
| `writer` | `Performance` |
| `interviewee` | `Interview` |
| `inventor` | `Patent` |

## Supported Simple Fields (23)

`title`, `year`, `month`, `day`, `yearAccessed`, `monthAccessed`, `dayAccessed`, `city`, `publisher`, `edition`, `pages`, `volume`, `issue`, `url`, `bookTitle`, `journalName`, `periodicalTitle`, `nameOfWebPage`, `institution`, `productionCompany`, `countryRegion`, `patentNumber`, `reporter`.

## All 17 Source Types

| YAML `type` | Word Source Type | Typical Fields |
| --- | --- | --- |
| `Book` | Book | `author`, `title`, `year`, `city`, `publisher`, `edition` |
| `BookSection` | Book Section | `author`, `title`, `bookTitle`, `year`, `pages`, `city`, `publisher`, `editor` |
| `JournalArticle` | Journal Article | `author`, `title`, `journalName`, `year`, `pages`, `volume`, `issue` |
| `ArticleInAPeriodical` | Article in a Periodical | `author`, `title`, `periodicalTitle`, `year`, `month`, `day`, `pages` |
| `ConferenceProceedings` | Conference Proceedings | `author`, `title`, `year`, `city`, `publisher` |
| `Report` | Report | `author`, `title`, `year`, `publisher`, `city` |
| `WebSite` | Web site | `author`, `nameOfWebPage`, `yearAccessed`, `monthAccessed`, `dayAccessed`, `url` |
| `DocumentFromWebSite` | Document From Web site | `author`, `nameOfWebPage`, `year`, `month`, `day`, `yearAccessed`, `monthAccessed`, `dayAccessed`, `url` |
| `ElectronicSource` | Electronic Source | `author`, `title`, `city`, `publisher`, `year` |
| `Art` | Art | `artist`, `title`, `institution`, `year` |
| `SoundRecording` | Sound Recording | `composer`, `title`, `productionCompany`, `year` |
| `Performance` | Performance | `writer`, `title`, `productionCompany`, `city`, `year` |
| `Film` | Film | `director`, `title`, `productionCompany`, `countryRegion`, `year` |
| `Interview` | Interview | `interviewee`, `title`, `year`, `month`, `day` |
| `Patent` | Patent | `inventor`, `title`, `year`, `countryRegion`, `patentNumber` |
| `Case` | Case | `title`, `reporter`, `year` |
| `Misc` | Miscellaneous | `author`, `title`, `year`, `city`, `publisher` |

## YAML Templates

```yaml
- key: book1
  type: Book
  author: Last, First; Last2, First2
  title: Book Title
  year: 2024
  city: Boston
  publisher: Publisher Name
  edition: 2nd

- key: chapter1
  type: BookSection
  author: Last, First
  title: Chapter Title
  bookTitle: Book Title
  year: 2024
  pages: 50-62
  city: Boston
  publisher: Publisher Name
  editor: Editor, Name

- key: journal1
  type: JournalArticle
  author: Last, First
  title: Article Title
  journalName: Journal Name
  year: 2024
  pages: 10-25
  volume: 12
  issue: 3

- key: periodical1
  type: ArticleInAPeriodical
  author: Last, First
  title: Article Title
  periodicalTitle: Magazine Name
  year: 2024
  month: January
  day: 15
  pages: 50-62

- key: conf1
  type: ConferenceProceedings
  author: Last, First
  title: Paper Title
  year: 2024
  city: Chicago
  publisher: ACM

- key: report1
  type: Report
  author: Last, First
  title: Technical Report Title
  year: 2024
  publisher: Organization Name
  city: Chicago

- key: web1
  type: WebSite
  author: Last, First
  nameOfWebPage: Page Title
  yearAccessed: 2026
  monthAccessed: March
  dayAccessed: 1
  url: https://example.com

- key: webdoc1
  type: DocumentFromWebSite
  author: Microsoft Corporation
  nameOfWebPage: Open XML SDK Documentation
  year: 2023
  month: November
  day: 1
  yearAccessed: 2026
  monthAccessed: March
  dayAccessed: 1
  url: https://learn.microsoft.com/en-us/office/open-xml/open-xml-sdk

- key: esource1
  type: ElectronicSource
  author: Last, First
  title: Source Title
  city: Chicago
  publisher: Publisher Name
  year: 2024

- key: art1
  type: Art
  artist: Last, First
  title: Artwork Title
  institution: Gallery Name
  year: 2024

- key: audio1
  type: SoundRecording
  composer: Last, First
  title: Recording Title
  productionCompany: Studio Name
  year: 2024

- key: perf1
  type: Performance
  writer: Last, First
  title: Performance Title
  productionCompany: Company Name
  city: Chicago
  year: 2024

- key: film1
  type: Film
  director: Last, First
  title: Film Title
  productionCompany: Studio Name
  countryRegion: United States of America
  year: 2024

- key: interview1
  type: Interview
  interviewee: Last, First
  title: Interview Title
  year: 2024
  month: January
  day: 15

- key: patent1
  type: Patent
  inventor: Last, First
  title: Patent Title
  year: 2024
  countryRegion: United States of America
  patentNumber: 123 456

- key: case1
  type: Case
  title: Case Title
  reporter: Supreme Court Reporter
  year: 2024

- key: misc1
  type: Misc
  author: Last, First
  title: Title
  year: 2024
  city: Chicago
  publisher: Publisher Name
```
