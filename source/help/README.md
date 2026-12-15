# D6 Studio's help: the topics

These files are the source of `D6Studio.hlp`, D6 Studio's WinHelp file, compiled with Microsoft Help
Workshop (`HCRTF.EXE`, in Delphi 6's `Help\Tools`). It follows the look of Delphi 6's own help
(`d7.hlp`) and describes the whole IDE - D6 Studio's own features and the dialogs and views it shares with
Delphi 6 - in its own words. It is complete in itself: it copies no text of Delphi 6's help and links to
none of it (a `[[delphi:...]]` link is an error). Delphi 6's own help files serve the language; D6 Studio
opens them from the installed Delphi 6. Setup installs D6Studio.hlp into Delphi 6's `Help` folder.

- `contents.txt` - the books of *Help Topics*, in the syntax of a WinHelp contents file: `1 Book`,
  `2 Title=topic_id` (a book's level, then its entries one level deeper). Every topic but popups appears
  here; the order of the entries is the browse sequence (`<<` and `>>`).
- `ide-f1.txt` - the keys where F1 is the IDE's own command, not a topic: the code editor, whose F1 looks
  the word at the cursor up in Delphi 6's help of the language.
- `no-f1.txt` - the forms and frames that have no help of their own, each with the reason. Every other form
  of the IDE and every page of the Options dialog must have an F1 key (a topic's `@f1`): the build fails
  without one.
- `*.txt` - the topics, any number per file, in the markup below.
- `markdown.ps1` - topics as one Markdown file: the AI Assistant's guide (`AiHelp.md`, its `/help`), made from its
  topics at every build of its package.
- `build.ps1` - checks the topics (links, F1 keys, contents) and compiles them with the installed Delphi 6's
  `HCRTF.EXE` into `bin\Help` beside `source\`; `-Check <file>.txt` checks one file of topics alone.

When a feature is added or changed, its topics change with it: the topic of what changed, a new topic (and
its line in `contents.txt`) for a new feature, the F1 key of a new dialog, page or view.

## A topic

```
@topic env_preferences
@title Preferences
@where Tools|Environment Options
@keywords Preferences page; Environment Options dialog box, Preferences page
@see env_options; desktops
@link env_options Environment options
@f1 TEnvOptionsFrame.tsPreferences

Use the Preferences page of the Environment Options dialog box to ...
```

| Header | Meaning |
|---|---|
| `@topic id` | starts a topic; its context string (letters, digits, `_`, `.`) |
| `@title` | the title in the non-scrolling region, and in the index's and *Find*'s lists |
| `@where` | the subtitle after the title in parentheses, as Delphi 6's help gives the menu path or the dialog: *Preferences (Tools\|Environment Options)* |
| `@keywords` | index entries, separated by `;`. Delphi 6's forms: `Xxx dialog box`, `Xxx window`, `Xxx command`, `Xxx page`, `subject, aspect` |
| `@see` | topic ids for *See also* (separated by `;`): WinHelp's *Topics Found* list |
| `@link` | a further link under the title: `target text`, or for a `url:` target, `target\|text`; any link target, below |
| `@f1` | the F1 keys this topic answers, separated by `;`: a form's or frame's class (`TFindInFilesDlg`, `TProjectManagerView`), or a frame's class and a tab sheet's name (`TEnvOptionsFrame.tsPreferences`) |
| `@popup` | a pop-up topic (no title, not in the contents) |

The body begins after the headers:

| Markup | Result |
|---|---|
| a paragraph | lines joined until an empty line |
| `# Heading` | a run-in heading, bold |
| `- item` | an item with a square bullet |
| `1. step` | a numbered step (the number as written) |
| `Note: text`, `Caution:`, `Tip:`, `Warning:` | the label in bold and the text with a hanging indent |
| `\| Option \| When checked \|` then `\|---\|---\|` | a table; the row before the `---` line is its header, ruled below; the first column is bold. A bar inside a cell is written `\\|` (`View\\|Browser`); links (`[[id\|text]]`) may stand in cells as they are |
| `\\|` | a vertical bar, anywhere |
| ```` ``` ```` | a block of code in Courier New |
| `**bold**`, `*italic*`, `` `code` `` | inline |
| `[[id]]`, `[[id\|text]]` | a jump to a topic (its title when no text) |
| `[[popup:id\|text]]` | a pop-up topic |
| `[[url:address\|text]]` | a web page |

The text is Windows-1252: characters beyond it (Greek, CJK, emoji) cannot be shown by WinHelp.

## Style

Write as Delphi 6's help does: a topic opens with what the thing is for and how to reach it ("Choose
View|Project Windows|File Explorer to display the File Explorer."), menu paths as `View|Project Windows|File Explorer` (the vertical
bar, no spaces), dialog boxes as "the Xxx dialog box", options in tables with their exact captions,
procedures as "To do something:" followed by numbered steps. Present tense, second person, no marketing.
