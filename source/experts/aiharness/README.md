# AI Harness

An AI assistant for the Delphi 6 IDE, built as an Open Tools API expert (a design-time package).
It works with the code open in the IDE: it reads and searches it, edits it in the editor, compiles
it, and changes forms in the designer. It opens, makes, builds and runs projects, and debugs their
programs with the IDE's debugger. It uses only Delphi 6's standard ToolsAPI, so it loads in
D6 Studio and in Delphi 6's own IDE; the same sources also build for RAD Studio's IDE, 32-bit and 64-bit ("In RAD
Studio's IDE" below).

The model backend is abstract (`TAiBackend`). The backends:
- **Claude**, through Anthropic's Messages API;
- **OpenAI**, through its Responses API;
- the servers that speak OpenAI's API, on one base class (`TAiOpenAICompatible`): **OpenRouter**,
  **Ollama** and **LM Studio** (local), and any **OpenAI-compatible endpoint**.

## Installing

1. Build and install the package in Delphi 6's IDE or in D6 Studio: open `AiHarness.dpk` (File | Open)
   and choose **Install** in the package editor. The package requires `rtl`, `vcl` and `designide`, and
   names its images' resource script, `AiIcons.rc`; if the IDE reports `AiIcons.res` missing, run
   `brcc32 AiIcons.rc` in the package's folder first.
2. D6 Studio's Setup does this already: it installs `AiHarness.bpl` into Delphi 6's `Projects\Bpl` and lists
   it in `D6Studio.ini`, where D6 Studio loads it.
3. **View | AI Assistant** opens the assistant's window. It docks like the IDE's other tool windows. In D6
   Studio a button at the end of the tool bar, after a separator, opens it too (not in Delphi 6's IDE, which
   saves its tool bars' buttons and would show it blank at its next start).
4. **Settings...** in the window. Its groups lie in two columns - *Model*, *Connection* and *Providers* on the
   left, *Limits*, *Tools* and *Sub-agents* on the right -, so that the dialog fits a screen 768 pixels high. **Provider** chooses
   the backend (so does the box at the right end of the window's tool bar); each provider keeps its own values:
   - **Model**: chosen from the provider's list, or typed (a custom endpoint has no list).
   - **Effort**: the provider's levels. `default` sends none: the model's own.
   - **Show reasoning**: Claude: `summarized` (default), `updates` or `omitted`. OpenAI:
     `auto` (default), `concise`, `detailed` or `omitted` (its reasoning summaries).
   - **Sub-agents, Use the model**: the model of the provider's sub-agents (`run_agents`), a cheaper one for their
     side work; *The chat's model* (default) gives them the chat's. Their tokens are priced at their own model's
     prices, in the chat's cost and its cost limit; the status line's hint says what they spent. Summaries of a long
     chat stay with the chat's model, which has to read the whole conversation.
   - **Inline completion**: **Complete code in the editor as you type** (off by default), its
     **Model** - *The chat's model* (default) or a faster one of the provider's - and **Fill in the middle** (a code
     model's endpoint; OpenAI-compatible providers) - see "Inline completion" below. In every IDE but RAD Studio before
     12, whose editor lets an expert draw nothing in it.
   - **Output limit**: 64000 tokens for Claude and OpenAI, 32000 for the others.
   - **Tool rounds per message**: 60, for all providers.
   - **Summarize at**: the prompt's size that sets a summary off. 0 means never; the minimum is the
     provider's (see "Long chats are summarized" below).
   - **Cost limit per chat (US$)**: the rough cost at which a chat stops before its next request; 0, the
     default, means no limit. For all providers; one whose prices are unknown has none.
   - **Compile after the assistant changed code**: on by default (see "A turn that changed
     code ends with a compile" below).
   - **Play a sound when the assistant needs you**: off by default; the sound that comes with the taskbar's signal
     (see "When it needs you" below).
   - **Tools**: **Search the web** (the provider's own search, where its API has one) and **Read web pages**
     (`fetch_url`), both on by default; **Ask before reading a page**, off; **Allowed sites**, the sites both may
     look at - host names separated by spaces, a site's subdomains included -, empty for any (see "The web" below);
     **Git executable**, the `git.exe` of the Git tools, empty to find it on the PATH, else in Git for Windows'
     folder (the harness's own setting: it reads nothing of the Git expert's). For all providers; a chat takes them
     at its start (New Chat).
   - **Base URL**: the server's address. Left as it is, it is the provider's own. Point it at a proxy,
     another port, or Ollama's cloud (`https://ollama.com/v1`).
   - **Protocol**: the custom endpoint's choice, Chat Completions (default) or Responses. The other
     providers show theirs.
   - **API key**.
   - **Providers**: which list of providers and models applies, and **Edit the list...** (see
     "Providers and models" below).

   | Provider | Default model (of the list) | Base URL | Key | Protocol |
   |---|---|---|---|---|
   | Claude | `claude-opus-5-5` | `https://api.anthropic.com` | `ANTHROPIC_API_KEY` | Messages API |
   | OpenAI | `gpt-6.3-astra` | `https://api.openai.com/v1` | `OPENAI_API_KEY` | Responses |
   | OpenRouter | `openai/gpt-6.3-astra` | `https://openrouter.ai/api/v1` | `OPENROUTER_API_KEY` | Chat Completions |
   | Ollama | `qwen3-coder:30b` | `http://localhost:11434/v1` | none (`OLLAMA_API_KEY` for Ollama's cloud) | Chat Completions |
   | LM Studio | `qwen/qwen3-coder-30b` | `http://localhost:1234/v1` | none (`LM_API_TOKEN` if the server requires one) | Chat Completions |
   | OpenAI-compatible endpoint | typed | typed | optional | Chat Completions or Responses |

   The key is kept encrypted for your Windows account (DPAPI). It is stored under the IDE's
   registry key, in `HKEY_CURRENT_USER\Software\Borland\Delphi\6.0\AI Harness` - D6 Studio shares Delphi 6's,
   so the setting is the same in both IDEs.

   Without a saved key, the provider's environment variable (the table's) is used.

   **Through a proxy.** The assistant reaches the provider through the first proxy of these: the
   environment variables git and curl use - `HTTPS_PROXY` (`HTTP_PROXY` for an `http://` Base URL),
   else `ALL_PROXY`, as `http://[user:password@]host:port`, with `NO_PROXY` listing the servers reached
   without it -; Windows' proxy settings (automatic detection, a setup script or a manual proxy); the
   proxy set with `netsh winhttp set proxy`. This machine itself (`localhost`, `127.x`, `::1`: Ollama,
   LM Studio) is always reached directly. A proxy that asks for a login gets the variable's user name
   and password, or the Windows logon; without them the error says which variable to give them in.
   WinHTTP cannot use a SOCKS proxy (`AiHttp`).

   **Local servers need a large context.** The assistant's instructions and tools alone take some
   10,000 tokens, and Ollama gives a model 4,096 by default (more with much video memory). What does
   not fit is lost. Give the model at least 32,768 tokens, 65,536 for long tasks:
   - Ollama: its setting *Context length*, or the environment variable `OLLAMA_CONTEXT_LENGTH`;
     restart Ollama afterwards;
   - LM Studio: the context length you load the model with.

   After the first answer the assistant learns the context the server gave the model, and says
   so in the transcript when it is too small.

## Providers and models

The models each provider offers - its list, its default model, each model's context window and
prices - are not in the code. They are a list in JSON, the provider catalog: `providers.json` beside
the sources (`AiCatalog`), which the package links (the resource `AIPROVIDERS` of `AiIcons.rc`).

**You can keep a list of your own.** **Edit the list...** in Settings saves the settings as OK
does, writes `%LOCALAPPDATA%\D7AiHarness\providers.json` from the list the assistant came with when
it is not there yet, and opens it in the IDE's editor.
- While that file is there, it is the list, in place of the one the assistant came with: a provider
  it does not name has no models.
- A change applies when the file is saved. The provider menu and Settings show it at once, and a
  chat takes it at its next message.
- When the file is not valid JSON, a box says where (line and column) and the providers stay as they
  were. An entry that cannot be used is left out and named in the same box.
- Delete the file to go back to the list the assistant came with. Settings says which list applies.
- **A newer version of the assistant brings the changes of its list into your file** and keeps yours
  (`MergeProviderCatalog`): `providers.base.json` beside it holds the list the file was made from or
  last brought up to date with. When the assistant's list differs from it, what changed between the
  two - providers and models added or removed, a default, a price or a window - goes into your file,
  except where you changed the same thing yourself: a value you changed stays, a model you changed
  stays when the new list drops it, and a provider or model you removed is not added again. It
  happens once, when the providers are made; a box and the Settings note's hint say what changed. A
  file made before the base was kept gets only the new models of the providers it lists.

An entry with a built-in provider's id (`Claude`, `OpenAI`, `OpenRouter`, `Ollama`, `LMStudio`,
`OpenAICompatible`) gives that provider its models. It may also change the provider's name, Base
URL, key variable, whether it needs a key and - for those that speak OpenAI's API - its protocol:
point Claude at a proxy, or OpenAI at another server. An entry with another id **defines a provider**:
an OpenAI-compatible service, served by the custom endpoint's backend with its own address, key
variable, protocol and models. It appears in the provider menu before *OpenAI-compatible endpoint*,
and its settings are kept under its id, like the others'.

An entry is left out when:
- its id is not a letter followed by letters, digits, `-` or `_` (at most 32 characters);
- its `baseUrl` is not an `http://` or `https://` address, or a provider it defines has none;
- its `protocol` is neither `Chat Completions` nor `Responses`;
- its `keyVariable` is not a plain name.

The format (`"format": 1`; a list of another format is not read):

```json
{
  "format": 1,
  "providers": [
    {
      "id": "Claude",
      "defaultModel": "claude-opus-5-5",
      "models": [
        { "id": "claude-opus-5-5", "window": 1000000, "input": 4, "cacheRead": 0.20, "cacheWrite": 5, "output": 20 }
      ]
    },
    {
      "id": "MyCloud",
      "name": "My Cloud",
      "baseUrl": "https://api.mycloud.example/v1",
      "protocol": "Chat Completions",
      "keyVariable": "MYCLOUD_API_KEY",
      "keyRequired": true,
      "defaultModel": "big-coder",
      "models": [ { "id": "big-coder", "window": 262144 } ]
    }
  ]
}
```

- `models` replaces the provider's list.
- `window` is the context window in tokens.
- The prices are US dollars per million tokens: `input`, `cacheRead`, `cacheWrite`, `output`. A
  missing price is unknown, and then the assistant shows no cost unless the provider reports one
  (OpenRouter).
- Without `defaultModel`, the first model is the default.
- A member left out keeps the provider's own value. For a provider of its own: `name` is the id,
  `protocol` is `Chat Completions`, and `keyRequired` is `true`.
- Members the list does not know are not read; the file the assistant writes begins with a
  `_comment`.

## Using it

- **The window looks like the IDE's own views** (in D6 Studio: its floating and docked panels).
  Its tool bar - New Chat, Chats, Changes, Settings, each with its caption beside its icon - sits on the view's grey
  ground and shows images of its own (IntelliJ's, as D6 Studio's; the IDE's icons are not used). One flat 1 px frame runs from the
  tool bar round the conversation and the composer below it; the two have no frames of their own and lie on either
  side of a grey strip between two lines, which moves them.
- **The composer** (2026-12-09): the input box, without a frame of its own, and over its bottom right corner - the bar
  `ActionBar` in `InputPanel` beside the memo, on top of it, no panel of its own; the text runs under it and shows through
  it: `AiUI.AiSeeThroughBar` paints the memo's ground and picture (`WM_CTLCOLOREDIT`, `WM_PRINTCLIENT`) as the bar's
  ground, again after whatever may draw in the memo - **Attach** (a file
  dialog: pictures go with the next message, other files are named with `@`, as dropped ones), **Stop** (always there,
  enabled while the assistant works) and **Send**, on its ground, their icons faded until the pointer is over them (the
  `AiUI.AiFadeBarImages`: the faded images - the kit's `KitBitmapImages` at an opacity, again on a theme change -, the whole ones as the hot ones). **The status line** is the window's own in
  every IDE, D6 Studio's too (the kit's `TKitStatusLine`, drawn as D6 Studio's view status line, in the IDE's colours): the chat's figures at its left, and at
  its right as links (`TKitStatusLine.AddLink`: the actions `aMode`, `aModel`, `aEffort`; `DropMenu`) the mode of the next messages (**Agent** / **Ask**), the model they go to (the
  providers) and the effort they go with (**high** ..., the level alone: the levels of the provider, as Settings' *Effort*; hidden
  for a provider without levels), separated by grey dots, each dropping its menu under it; the bar is as high as its buttons and as far from the panel's edges as the memo (`PlaceInputButtons`: a form laid out for a small UI font lowers it; its anchors keep it in the corner, and it is placed again whenever its own size changes - D6 Studio evens its buttons' cells after the window is made, and an auto-sized bar keeps its left edge). The dialogs' boxes keep Windows' themed frame, as D6 Studio's own dialogs do, so the focused one shows. The conversation and the
  input box are in JetBrains Mono 9 by default, which Setup installs (Settings' *Conversation font*) - one font name for all their text, headings larger, the small lines smaller
  -, the rest in the IDE's font; with *(Default)* the code editor's (its Editor Options; a change there shows at once,
  also in the text already in the transcript - in Delphi 6 and RAD Studio within a second).
- **The transcript is a view of blocks** (`AiBlocks`' `TAiBlockView`, painted by
  itself with GDI, so it is the same in Delphi 6's IDE, D6 Studio and RAD Studio's): your messages in shaded cards; the
  answer's Markdown - headings, **bold**, `inline code`, lists whose lines hang after their mark -; a code block in a box
  with its language and **Copy** / **Insert at Cursor** (the code into the code editor, in place of its selection, else
  at its cursor; an edit the IDE can undo); the reasoning folded into one line, *Thought for 8 s*, that opens on it; the
  calls that read, one after the other, folded into one line - *Read 3 files, searched twice, ran 1 tool* - that opens
  on each call, its outcome and the places its result lists, and each call on the start of its result (30 lines); a
  change (a call that asks first) as a line of its own, opened on its lines - removed on red, added on green, two lines
  around them - with its counts (`+3 −1`); notes in grey italics; errors beside a red bar. A message's actions show while
  the pointer is over it: **Copy**, and on your messages **Edit** (Edit and Resend from it) and **Retry** (the same,
  sent again at once). Text is selected with the mouse across blocks and copied (Ctrl+C, Ctrl+A, the menu). While the
  assistant works a strip at the transcript's foot shows a spinner, what it does (*Thinking*, *Writing*, *Running
  read_file*, *Waiting for your approval*), the seconds and *Esc to stop*. After a turn that stopped short a
  **Continue** button follows it; after an answer in Ask mode **Go Ahead**. A new chat shows D6 Studio's repository as a link after its title (a click opens it in the browser), the provider and
  model of its first message, what to do - sub-agents mentioned - and seven commands to begin with (`/explain`, `/fix`, `/review`,
  `/document`, `/tests`, `/fix-errors`, `/agents` as *Review the project with sub-agents*).
- **Two colour schemes and the marks** (2026-12-09): the window - the transcript, the task list, the attachments, the
  input box, the find bar; not the tool bar at the top nor the status line, which keep the IDE's colours (`AiSetScheme`'s `Exclude`) - is painted in a dark or a light scheme
  (`AiUI.ColourScheme`, through `AiSetScheme` on the kit's schemes). The dark one: a terminal's ground (`#0C0C0C`, text
  `#CCCCCC`), an orange (`#D77757`) for the accent, the selection, the find's marks and the
  buttons you answer with, a green, a red and a blue-violet for a success, an error and a question, strong diff grounds.
  The light one (2026-12-10) is the colours the window had in the IDE's colours before the schemes, fixed: Windows'
  default light system colours (the selection `#0078D7`) and the roles the kit makes of them - the accent and a question
  `#0060AC`, an error `#BF0000`, a success `#157C15`, a diff's lines `#FFE0E0` and `#DBEDDB` -, the user's message framed
  and inline code on its shaded ground; the marks stay.
  Settings' *Colour scheme* (the setting `Colours`: `Light`, the default, or `Dark`; it does not follow the IDE's
  theme) chooses it; a change applies at once. The bars' icons are drawn for it (dark ones on the dark
  ground), the menus' stay the IDE's, and so do the menus and the dialogs. The transcript, the task list and the
  attachments show the terminal's marks (`TAiBlockView.Markers`): a dot begins each answer - only its first part, an
  answer's later text and tables keep its column (`AnswerMarker`) - and each tool's line, in its state's colour,
  blinking while it runs; a grey corner begins an open line's result; `>` your messages. In D6 Studio the dock's caption
  stays the IDE's. The transcript's scroll bar is `AiBlocks`' `TAiScrollBar`, drawn in its colours: Windows draws an ordinary window's scroll bars in its own light theme whatever the window's colours, so the view draws a slim thumb in a column at its right edge, wider under the pointer, dragged or paged with the mouse (no `WS_VSCROLL`). Settings'
  *Conversation font* - a name and a size, each *(Default)* or a font of its own, as D6 Studio's Options (`AiUI`'s
  `AiFillFontChoice`; the settings `FontName`, `FontSize`: '' the code editor's name, 0 size 9, none JetBrains Mono 9 (`ConversationFontName`; a font not installed: it too) -
  `AiHost.ReadConversationFont`) - gives the transcript, the task
  list, the attachments and the input box their font (the scheme's `CodeFontName` / `CodeFontSize`, the kit's
  `KitViewCodeFont`); Windows Terminal's is Cascadia Mono 12.
- **The model link** of the status line shows the model of the next message (the links show no hint); its menu lists the providers, each with the model of its settings, the
  one in use checked, then *Settings...*. The next message goes to the one you choose, with the whole conversation; the
  transcript says which provider and model answer from there on, and what is missing (an API key). The choice is saved,
  as Settings' Provider. It cannot be used while the assistant works; a provider chosen in Settings meanwhile is taken
  at the next message.
- Type a message. **Enter** sends it, as the composer's **Send**; **Ctrl+Enter** or **Shift+Enter** starts a new line.
- **Up and Down in the box** bring back the messages you sent, newest first, as a command prompt does: **Up** on the
  box's first line (an empty box too) shows the message before the one shown, **Down** on its last line the one after,
  and after the newest the text you had typed comes back; an edit ends the walk. It holds your last 100 messages, each
  once, for every chat and session (`%LOCALAPPDATA%\D7AiHarness\history.json`, `AiHistory`).
- **Messages while it works.** While the assistant works, **Send** stays beside **Stop**: a message sent then shows in
  the transcript at once and reaches the assistant at its next step - with the results of the tools it is running, or
  as the next message when it ends its turn first, in the same turn (`TAiSession.SendWhileBusy`). So you can steer it
  ("not that unit, the other one") without stopping it. If the turn stops, fails or pauses before it reads the
  message, the message goes back into the message box. While a change or a question waits for your answer, the box
  holds your own answer (Deny's reason, Other), and Send waits.
- **Slash commands.** A message that begins with `/name` sends the command's prompt, with what follows the
  name as its arguments. Typing `/` lists the commands under the box (Up / Down, Enter takes one, Esc closes
  the list). Built in: `/explain`, `/fix`, `/review`, `/document`, `/tests` (the selection, else the routine at
  the cursor), `/fix-errors` (compile the active project and fix its errors), `/agents` (the work after it split among
  sub-agents with `run_agents`; without it, a review of the active project's units, shared out among them) and `/commit`
  (the work committed in the project's Git repository: the changes read, grouped into commits of related changes, each
  staged and committed with a message in the repository's style - every step asked first, nothing pushed) and `/init`
  (the project's `AGENTS.md` written from what the assistant reads of it, or improved) and `/exception` (why the
  program stopped in the debugger: the exception, or the state at a breakpoint, read with `debug_state` and
  `debug_evaluate`, and a fix proposed - nothing changed, stepped or ended unasked) and `/help` - alone, the
  assistant's guide shown in the transcript, nothing sent; with a question, the question sent with the guide, which
  the assistant answers from (`$HELP` in a command's prompt stands for the guide). **The guide** is D6 Studio's help
  topics of the assistant (`ai_assistant`, `ai_settings`, `ai_approve`, `ai_changes`, `ai_providers` of
  `source\help`) as Markdown, `AiHelp.md`: `..\..\help\markdown.ps1` makes it again at every build of the package
  (`build-experts.ps1`) and the package links it (`AIHELP` of `AiIcons.rc`, `AiCommands.HelpGuide`) - the same text
  in every IDE and setup, never written by hand. Commands of your own are
  Markdown files whose name is the command's: the project's in `.d7ai\commands\` of its folder and of every
  folder above it, yours in `%LOCALAPPDATA%\D7AiHarness\Commands\`. A later one of a name takes the place of
  an earlier: built in, yours, the outermost folder's ... the project's own folder's. A file may begin with a
  front matter between two lines `---` whose `description:` the list shows (else its first line);
  `` in the prompt is replaced by the arguments, which otherwise follow it. The prompt goes with
  the message in a `<command>` block (`AiCommands`).
- **Files named with @.** `@Unit1.pas` sends the file with the message, read as `read_file` reads it (its
  first 2000 lines, 256 KB for all the files of a message), so that the model needs no tool for it. Typing `@`
  lists the active project's files and those open in the editor, those whose name begins with what is typed
  first; a file of another name is named by its path (relative: against the project's folder), punctuation
  after the name is no part of it. A path with white space goes in double quotes, `@"My Notes\todo.txt"` -
  the list and a file dropped on the box write it so (`MentionWord`). The transcript says which files went with
  the message.
- **Files in the transcript are links.** Underlined in the accent colour, the hand over them; a click (no text
  selected by it) shows the file in the code editor at the line it gives (`ShowFileAt`; a file the editor does not
  show, a form, opened as the IDE opens it). They are:
  - a tool call's file: the name its line shows, the path of its input `path` - found as the answer's names are,
    else resolved as the tool resolves it (a file the call makes) - at its `line` (read_file's `offset`);
  - the places a tool's result begins its lines with, `Name(12): ...` / `Name(12,5) ...` (search hits, references,
    diagnostics, compiler messages; `AiMarkdown.LineStartPlace`): one line under the outcome, each file and line
    once, the first ten that are there and `... and N more`;
  - the files the answer names that are there (`AiMarkdown.NextTextPlace`): a word ending in a source or text
    file's extension (`.pas`, `.dpr`, `.dpk`, `.inc`, `.dfm`, `.md`, `.txt` ...), with `(12)`, `(12,5)`, `:12` or
    `:12:5` after it; not a URL's path or a network path. A path is taken against the active project's folder, a
    name alone is looked for among the active project's files and the open ones. The answer is linked a line at a
    time as it streams in, a name coming in pieces.
  A reopened chat's transcript gets its links too. `AiBlocks`' `TAiLayout.AddLink` / `TAiBlockView.OnLinkClick`; the agent's
  `aeToolStarted` / `aeToolFinished` events carry the call's input and the whole result (`TAiEvent.Data`).
- **Ask mode** (the composer's mode, *Ask*, or the transcript's menu; the status line says `Ask mode`): only the tools that read run - a
  call of another goes back to the model unrun, and each message tells it so - and the assistant explains,
  answers and plans. **Go Ahead** leaves Ask mode and sends "Go ahead: carry out what you proposed." A saved
  chat keeps its mode.
- **From the IDE's menus.** The code editor's local menu has an **AI Assistant** submenu in every edit window:
  *Explain*, *Fix*, *Review*, *Document* and *Write Tests* send the built-in commands, *Ask About the
  Selection* shows the window, and *Ask About the Exception* sends `/exception` while the debugger holds the program
  stopped - the Run menu has it too at its end, as **Ask AI Assistant About the Exception**. The Messages view's local menu has **Fix with AI Assistant**, as a new chat has *Fix the
  project's compile errors* among its suggestions: the command `/fix-errors`.
- Each message carries the IDE's state at that moment: the active project, the file in the code
  editor with the cursor's line and column, and the selected text. So "this", "here" and "the
  selection" mean what you see.
- **The assistant knows the settings.** It reads the project's options (folders, search path,
  conditional defines, compiler switches, warnings, packages, version information, run
  parameters), the IDE's (Delphi's folder, library path, package output folders) and the code
  editor's (block indent, tabs, right margin) with `get_settings`. It changes a project option with
  `set_project_option`, shown to you first like its other changes.
- **The project's instructions.** Before each message the harness reads your own
  `%LOCALAPPDATA%\D7AiHarness\AGENTS.md` (for every project), then looks for `AGENTS.md` (the name
  many assistants share) and `CLAUDE.md` (Claude Code's) in the active project's folder and in every
  folder above it, and puts what they say at the end of the system prompt, yours and the outermost folder's
  first; the model follows them, the file nearer the project winning where two disagree. The harness
  reads them itself, so every provider and model gets them, without a tool call. At most 64 KB of
  them go in (the rest is cut with a note, for `read_file`). The system prompt changes only when the
  files or the active project do, so the prompt cache keeps it otherwise. The transcript says which
  files the assistant follows, at the first message and whenever they change.
- The answer's Markdown is formatted as it streams in (the blocks above). **A table** is drawn as one - its columns as
  wide as their text, narrowed to fit, the cells' text wrapped, the header shaded and ruled off, each cell's bold and
  code as the answer's -, its cells selected, copied and found as other text (`AiMarkdown`'s `OnTableRow` and
  `TableCells`, `AiBlocks`' `TAiViewBlock.MakeTable` / `AddCell`); `/help`'s guide shows its tables so. Select and copy the text with the mouse,
  Ctrl+C or the transcript's menu (Copy, Select All, New Chat, Continue ...).
- At the bottom, the transcript follows the answer as it streams in. Scrolled up, it stays where
  you are, without flicker. When text arrives below your place, a **New lines** box appears over
  the transcript's foot. Click it (or scroll to the bottom, or press Ctrl+End) and the transcript
  goes to the end and follows the answer again. Docking, floating or resizing the view keeps
  your place: at the bottom it keeps following, scrolled up the same line stays at the top.
- The assistant works with its tools (below). The transcript shows each tool call as a line - its state (a spinner
  while it runs, a green check, a red cross), the tool, what it works on and its outcome (`read_file Unit1.pas · lines
  1-120 of 300`) -, the calls that read folded into one line, a change opened on its lines.
- **Each change the assistant made shows its lines in the transcript** once it is made: what the approval showed,
  with two lines around them (at most 400), kept with the chat (`TAiBlock.Diff`, made by `AiChats.ChangeDiffText` - a
  reopened chat shows them too) and never sent to a model.
- **Every change is shown before it is made**, and so is every build and every run of the program - **in the
  transcript**, in the row of the call (`TAiChatWindow.ApproveInline`): the row opens on what will change, as one list of
  lines - the lines that stay in grey, the ones that go on a red ground (`-`), the ones that come on a green ground
  (`+`) -, or for an action (a build, a run, a step of the debugger, closing the projects) on what it does and on what,
  with its notes; the work strip says *Waiting for your approval*. Then you choose, in the row:
  - **Allow**;
  - **Allow All** of its kind, for the rest of the chat: edits (text, forms, options, saves), file
    changes (new projects and modules, removing, deleting, renaming, closing), builds and runs, or
    debugger steps. The button names the kind, and the transcript says what is allowed from then on;
  - **Deny** - the text in the input box, if there is any, goes to the assistant as the reason, and the box is emptied.
    **Stop** or **Esc** denies it too;
  - **Edit Text...** (for an edit, an insert or a new file): the approval dialog, which shows the text the assistant
    proposes in a box where you can change it; Allow then makes the change with your text, and the assistant is told
    what was applied. **Show Changes** goes back to the lines.

  The answer is waited for as a modal dialog waits for its own (a message loop in the main thread, the worker waiting
  in its `Synchronize`). The dialog alone asks where the transcript does not show the call (a session the window
  does not show, the window hidden).
  Reading and searching never ask, nor do opening a project, the debugger's state, breakpoints,
  pausing the program and an evaluation that calls no code in it.
- **Questions** (`ask_user`): when it cannot go on well without your choice - between approaches, names, what to do
  first -, the assistant asks in the row of its call: the question, a button per answer (the one it recommends first) - side by side when they fit on one line, else one under the other -
  and **Other**, which takes what you wrote in the message box as your answer (the box is emptied; with an empty box it
  only puts the cursor there). The work strip says *Waiting for your answer*; **Stop** or **Esc** ends the turn instead.
  It waits as an approval does (`TAiChatWindow.WaitForAnswer`, which both use; the tool's `TAiToolContext.Ask` reaches
  the window through the chat's approver, `TAiApprover.Ask`). Sub-agents have no such tool: nobody would answer them.
- **Sub-agents** (`run_agents`, `AiAgents`): the assistant can hand one to four independent tasks - searching or
  reviewing several parts of the project, changes to separate files - to sub-agents that work at the same time. Each is
  a session of its own (`TAiSession`) with a new backend of the chat's provider - on the model Settings give sub-agents,
  else the chat's (`TAiBackend.NewAgentBackend`) -, the
  chat's system prompt and settings (Ask mode, what Allow All allowed, the tool-round limit, the compile after its
  changes, the cost limit) and every tool but
  `run_agents`; its task is the only message it gets, and only its last answer comes back, as the call's result, so its
  reading takes no room in the chat's context. The transcript shows each agent as a row under the call's, its calls
  under it; **its changes are asked about in its call's row** as the assistant's are (the window's approver told the
  agent's number, `TAiApprover.Agent`), recorded in the chat's checkpoints - Changes puts them back -, and its tokens
  count to the chat's: the status line's figures and cost as they come in, and the cost limit, which weighs the chat's
  and all its agents' requests together before each request of any of them (`TAiSession.ShareCost`); an agent on
  another model counts at that model's prices (`TAiSession.UsageForParent`, `TAiUsage.SideCost`). Stop stops them all. The call waits in the chat's worker thread while they work, so the main
  thread stays free for their events and questions.
- **Commands** (`run_command`, `AiCommandTools`): a command line - a build script, a generator, a console test runner,
  a command-line tool - run with the system folder's `cmd.exe` (never one the project or the PATH puts first) in the
  active project's folder or the one the call names, without a window and without input, for at most
  `timeout_seconds` (120 by default, 600 at most); Stop or the time limit ends it with every program it started (a job
  object). The result is its exit code and output, stdout and stderr together, a long output's start and end (as
  `run_program`'s, `ProcessOutcome`). Each command is asked about as a kind of its own, *commands*: Allow All of builds
  and runs does not cover it, and you may change the command line before allowing it. **Your rules** live in the
  harness's settings files: `%LOCALAPPDATA%\D7AiHarness\settings.json` and `.d7ai\settings.json` of the project's
  folder and of every folder above it, every file's lists counting (`AiRules`):

  ```json
  { "commands": { "allow": ["git status*", "powershell -NoProfile -File build.ps1*"], "deny": ["*del /s*", "format *"] } }
  ```

  A command a **deny** pattern matches is refused; one the **allow** patterns allow runs without asking; any other is
  asked about. A pattern matches the whole command line, whatever the case of its letters and the runs of white space;
  `*` stands for any text - in an allow pattern never for a redirection (`<`, `>`) or cmd's escape (`^`). A line of
  several commands (`&`, `&&`, `|`, `||`, a line break outside double quotes) is allowed when each of them is, or when an
  allow entry without `*` is the whole line; it is refused when the line or any of its commands is denied. **Always
  Allow in This Project** in the call's row allows the command and writes it into the project's
  `.d7ai\settings.json` (the file is made, readable JSON; without a project, your own file). The rules make the
  questions fewer; they are no sandbox: a command runs with your rights, and `git *` allows whatever git does with
  those arguments. Not in Ask mode; the review of the chat's changes lists a command as a change it cannot put back.
  **A project's settings file must be trusted.** It comes with the project - a repository you clone may bring one -,
  so its allow list, its hooks and its tools count only once you trust it as it is now: before a message the transcript shows
  what such a file would let the assistant do without asking, with **Trust This File** and **Not Now**; a file that
  changes is asked about again (its content's hash, the setting `TrustedSettings`). Its deny list counts at once. Your
  own file, and a project's file Always Allow made or you trusted, stay trusted.
- **Hooks** (`settings.json`'s `"hooks"`, `AiCommandTools.RunHooks`): commands the harness runs itself, with cmd.exe in
  the project's folder, each a string or `{"command": ..., "files": "*.pas"}`:

  ```json
  { "hooks": {
      "afterSave":    [ { "files": "*.pas", "command": "myformatter $FILE" } ],
      "beforeCommit": [ "powershell -NoProfile -File check.ps1" ],
      "afterTurn":    [ "run-tests.bat" ] } }
  ```

  `afterSave` runs for each file the assistant saved (`save_files`, and staging, which saves first) that its mask
  matches, `$FILE` its path; the files are read again afterwards, so a formatter's changes reach the editor.
  `beforeCommit` runs before `git_commit`: one that fails (an exit code other than 0, or the two minutes run out) stops
  the commit, and the assistant gets its output. `afterTurn` runs when a turn that changed something ends, after the
  compile's check: one that fails sends the model its output as a message of its own (`<hook_check>`) and the turn goes
  on - at most three checks in a turn. Hooks run without asking, as you wrote them; a project's only once you trusted
  its file.
- **Project tools** (`settings.json`'s `"tools"`, `AiCommandTools.TProjectTool`): tools of your own that the model gets
  beside the harness's, each a command line with parameters - a deployment, a generator, a test runner of the project:

  ```json
  { "tools": {
      "deploy": {
        "description": "Copies the release build to a test server.",
        "command": "deploy.cmd $TARGET $NOTE",
        "parameters": {
          "target": { "description": "The server", "values": ["test", "staging"] },
          "note":   { "description": "A line for the log", "optional": true } },
        "timeout_seconds": 300,
        "ask": true } } }
  ```

  `$NAME` in the command is the parameter's value in double quotes (an optional one not given: nothing); a value may
  hold no double quote, `%` or line break, and one with `values` must be one of them. The command runs as
  `run_command`'s do - cmd.exe, no window, no input, ended after `timeout_seconds` (120 by default) - in the folder
  that holds the file's `.d7ai` (your own file's: the active project's), and the deny lists apply to it. It runs
  without asking unless `ask` is true; `readOnly` true lets it run in Ask mode. The nearer file's tool of a name wins;
  one named as a tool of the harness's is left out, and the transcript says why, as for a file that is no JSON. The
  tools are taken before each message, a project's only once you trusted its file.
- **The web.** `web_search` is the provider's own search, run on its side: Claude's (`web_search_20260318` from Claude
  4.6 on, `web_search_20250305` before; at most ten searches a request) and OpenAI's Responses API's; the other
  providers have none, and the tool is left out for them (`TAiServerTool`, `TAiRemoteBackend.ServerToolJson`). A search
  shows in the transcript as the assistant's calls do - its words, then the pages found - and costs what the provider
  charges for it, US$ 0.01 a search, counted in the chat's cost and its cost limit. `fetch_url` reads a page itself
  (`AiWebTools`, through `AiHttp` and its proxy), for every provider: http and https only, never this machine or a
  private network - by its name or the addresses it resolves to, also after a redirection, each followed by hand -, at
  most 2 MB; a page becomes text (`AiHtml`: its title, headings as `#`, list items, links with their addresses, no
  scripts or styles, in the charset the page names), a text file stays as it is, a long one comes in parts (`offset`),
  anything else is refused. The page's text is marked as data from the web, not instructions. Both run in Ask mode and
  in sub-agents; Settings turns either off, limits them to the **Allowed sites**, and makes each page read ask first.
- **Memory.** `/init` has the assistant read the project and write its `AGENTS.md` - what it is, how it builds and
  tests, its folders, the conventions of its code, what not to touch -, or improve the one there. `remember` adds a
  note to the section *Notes* of the project's `AGENTS.md` (made when missing) or of your own (scope `user`), asked
  first like an edit and put back by Changes: when you say "remember that ...", or for a lasting fact the assistant had
  to find out. A file open in the editor gets the note in its buffer (it applies once saved), any other on disk, at
  once (`AiIde.SetFileText`, `AiCore.AddMemoryNote`).
- **Skills** (`use_skill`, `AiCommands.ListSkills`): instructions for a kind of work - how the project's data modules
  are written, the release checklist - in Markdown files like the commands': the project's in `.d7ai\skills\` of its
  folder and of every folder above it, yours in `%LOCALAPPDATA%\D7AiHarness\Skills\`, the nearer one of a name winning.
  The system prompt lists only their names and descriptions (the front matter's `description:`, else the first line,
  a heading's `#` left out); the assistant reads a skill with `use_skill` when a task matches it, so a large body of
  instructions costs nothing until it is needed.
- **The running program's picture** (`program_screenshot`, `AiDebugTools`): the window of the program the IDE debugs,
  else of the one `run_program` left running - its largest, or the one whose title holds `window_title` -, as a picture
  for a model that sees them, to check a change of the user interface at run time (`AiImages.WindowImage`: PrintWindow,
  so also a window off the screen or under others). A program stopped in the debugger cannot paint: the tool says so
  (its window does not answer within a second) rather than wait.
- **Input to the running program** (`program_input`, `AiDebugTools`, the same window as `program_screenshot` -
  `ProgramWindow`, `PutWindowPicture` - never a search of its own): a list of steps - `key` (`"Ctrl+S"`, `"Left"`,
  `"F5"`, a character: the names of `TextToShortCut` and a few more; a count, a time held with the key's repeats),
  `text`, `click` (left, right, middle, double; at a point of the window as `program_screenshot` pictures it, or on a
  windowed control by its caption or class), `drag`, `wheel`, `wait` -, then the window's picture (`picture` false:
  none). By default the input is **posted** to the program's windows (`TInputPlayer`): the keys to the window that has
  its thread's keyboard (`GetGUIThreadInfo`), the mouse to the deepest window under the point; Shift, Ctrl and Alt held
  in the key state of the program's thread by a thread joined with its input while the key is posted
  (`TKeyStateThread`, `AttachThreadInput`), so that `TranslateMessage` and the VCL's shift state and shortcuts see them;
  after each step the program's thread answers twice before the next. It works with the window off the screen or behind
  others and never touches the developer's mouse or keyboard; a program that polls `GetAsyncKeyState` or reads the
  pointer's place does not see it. With `real` true the window comes to the front and `SendInput` is used, a point
  only where the screen shows the window, every step only while it is still in front; the pointer and the window in
  front of before are put back. Asked first, of the debugger's kind (`akDebug`).
- **The IDE's commands** (`list_ide_commands`, `run_ide_command`, `AiIdeCommandTools`): every `TCustomAction` and
  every menu item that runs something (not a separator, not a submenu's heading without a handler) of `Screen.Forms`
  and `Screen.DataModules` - the IDE's own and what the design packages and experts made there (their menus, their
  package editors, their views) -, each named `Owner.Name` (`Owner.#index` without a name), its state updated
  (`Update`) before it is listed or run, and the module of its code: `FindHInstance` of its handler's address
  (`OnExecute`, else `OnClick`), else of its class (a standard action). The harness's own commands are left out (their
  code lies in its package). Running one asks first, of a kind of its own, *IDE commands* (`akIde`), so that Allow All
  of builds and runs does not cover an expert's command; a command that opens a dialog waits until the developer
  closes it.
- **The editor follows the changes**: `edit_file` and `insert_text` show the file in the Code editor at the change's
  first line (the kit's `ShowFileAt`), the form tools that change a form (`form_set_property`, `form_add_component`,
  `form_delete_component`, and Changes' `form_restore_component`) show its Form Designer first; the reading tools
  switch nothing, and `form_screenshot` shows again the editor that was shown. The system prompt asks for a form's
  controls through `form_add_component`, in the `.dfm`, not created in code, unless the developer asks for code or their
  number is known only at run time.
- **Git's changes** (`AiGitTools`, on the kit's `KitRunGit` alone - nothing of the Git expert): `git_stage` and
  `git_unstage` (paths, or all), `git_commit` (the message, which you may change before allowing it; nothing staged:
  refused), `git_branch` (list, create and switch, switch) and `git_stash` (list, push with a message, pop). Each change
  is asked about as a kind of its own, *Git changes*; listing reads and runs in Ask mode. Staging saves the files there
  with unsaved changes first; switching a branch and pushing or popping a stash are refused while files there hold
  unsaved changes, and the open files are read again afterwards. Nothing is pushed, pulled or fetched, and nothing is
  reset, rebased, merged or cleaned. The chat's Changes cannot put them back; the review lists them.
- **Edits go into the editor buffer.** The file opens if needed. You can undo an edit, and nothing
  is saved unless you allow `save_files`. When its work is done and compiles, the assistant saves the
  files it changed itself (you approve it) rather than leaving *File | Save All* to you: it leaves
  you only what its tools cannot do.
- **Changes...** (the tool bar, the transcript's menu) reviews the files the assistant changed in this
  chat: from its start, or from one of your messages on (**Show**). For the file chosen it shows its
  text before those changes against its text now, the lines that differ with three around them.
  **Revert File** puts it back as it was, **Revert All** every file shown: an existing file's editor
  buffer gets its old text (Edit | Undo takes it back), a file the assistant made is taken out of
  the project and deleted to the Recycle Bin, a file deleted since is made again in the encoding it
  had. The assistant is told with your next message - the chat keeps the note, so it is told after
  the chat is opened again too. A form's changes and project options are listed after the files and put back
  too - **Revert Change**, and Revert All before the files -: each such call keeps the call that undoes it (the
  old value, the component added deleted, a component deleted made again from its form text with its
  handlers). Changes that cannot be put back this way - a project made or closed, a unit renamed - are listed
  to be undone in the IDE.
- **A turn that changed code ends with a compile** (Settings' check box, on by default). When the model ends
  its turn after a change of code - text, forms, options, files of a project; not a save or closing projects -
  and no compile, build or run succeeded since, the harness runs `compile_project` itself, shown as the
  model's calls are. Its errors go to the model in a user message of their own (`<build_check>`), and the
  turn goes on; an answer without changes after it is not checked again, and after three checks the harness
  stops checking that turn. Not in Ask mode.
- **The cost limit**: before each request the chat's rough cost is weighed against Settings' *Cost limit per
  chat*; once reached, the turn stops and says so, and **Continue** lets the chat cost as much again.
- **Pictures.** A picture pasted into the input box (Ctrl+V, Shift+Insert, or *Paste* on the box's own menu - Undo,
  Cut, Copy, Paste, Delete, Select All, in place of the edit control's; its shortcuts come before the IDE's Edit
  commands, whose Paste stays disabled for a picture alone), a picture file dropped on it or chosen with **Attach**
  (PNG, JPEG, GIF, BMP) goes with the next message, for a model that sees pictures; another file dropped on
  the box is named with `@`. **The next message's attachments show as chips above the box** - each picture with its
  size (`Picture 640 x 480`), each file the message names with `@` with its size - and a chip's **x** takes it away:
  the picture, or the file's `@` name out of the text (`TAiChatWindow.UpdateChips`, the files found by
  `AiPrompt.ListMentions`, which the message's `<file>` blocks use too). Pictures larger than 1568 pixels on a side are made smaller (`AiImages`, PNG
  through GDI+). `form_screenshot` gives the model a picture of the designed form: in every IDE it shows the form's
  designer for a moment, takes the picture from the screen and shows again the editor that was shown - in a picture the
  VCL draws (`PaintTo`, only when the screen gives none) a hidden form's buttons and check boxes are missing, a combo
  box has no text and an edit the old 3D border.
- **Edit and Resend** (the transcript's menu) lists your messages; the one you choose goes back into the input
  box and a new chat goes on from before it - its pictures attached again; the files, forms and project
  options the assistant changed from it on are put back if you want, else the assistant is told that they stay.
  A message written after a turn that stopped in the middle (Stop, the pause after the tool rounds, the cost
  limit, an error) shares the message of the tool results before it: only your part of it goes, the results
  stay. **Fork Chat** goes on in a copy of the whole chat. The chat as it was stays in Chats.
- **Every chat is saved** after each answer, in `%LOCALAPPDATA%\D7AiHarness\Chats` (the
  conversation as the provider sent it, and the files' texts for Changes). **Chats** lists the saved
  ones - under *Pinned* the pinned ones, under the active project's name its chats, then the others under *Today*,
  *Yesterday*, *This week* and *Older* (by the day they were last saved, `AiChats.ChatAgeOf`), the newest first in
  each, 30 at most -: choose one and it goes on where it was - its
  transcript drawn again, the next message with the whole conversation, to the provider of the
  settings. **Pin This Chat** (checked while it is) keeps the one shown at the top of the list and of an empty chat's
  offer (the index's `pinned`). **Delete This Chat** deletes the one shown and starts a new one; **Delete Old
  Chats...** (`AiCleanChatsDlg`) the chats last saved more than a week to a year ago, and if you like those of projects
  that are no longer there, counted as you choose - never a pinned one nor the one shown (`ChatsToDelete`,
  `DeleteChats`: the list written once); **Open Chats Folder** shows the folder. The window's caption carries the
  chat's title (`UpdateCaption`).
- **A chat is named by its model** (`AiTitle`): it is listed under its first message until its first answer, then
  the chat's provider and model write a title of a few words in a request of their own - the user's messages and the
  last answer, no tools, the effort *low*, a small answer (`AiCore.SmallRequestSettings`, inline completion's too) -
  in a worker thread, saved into the chat's file and the list (`AiChats.RetitleChat`; the file's `titleBy`: `model`).
  The request does not count in the chat's cost. A chat whose title failed tries again after its next answer, an
  older chat after its first answer reopened. **Rename This Chat...** in Chats' menu gives the chat shown a title of
  your own (`titleBy`: `user`), which the model's never replace; **Regenerate Title** asks the model again, and its
  title then replaces yours. A scripted backend's chat (the self-test's) gets none.
- **The window follows the active project** (an `IOTAIDENotifier` of its own posts `WM_APP + 1` on a project opened,
  closed or made active; `FollowProject`): while the assistant is idle and the message box empty, a project it has
  not followed yet brings back its newest chat (`AiChats.LastChatOf`, by the chat's project) - the transcript says
  so -, else a new chat; with no project open, a new chat. So does the window's first show. **Follow the Active
  Project** in Chats' menu turns it off and on (the setting `FollowProject`, on by default; turned on, it follows the
  project open then). A chat begun with no project open becomes the chat of
  the project the assistant opened in it. Chats opens any chat whatever project is open, and the projects stay as
  they are. The self-test turns it off (`ChatFollowsProjects`).
- **An empty chat offers chats to go on with** (`PickChats`): with a project open its pinned chats and then its
  newest, three in all, above the suggestions for the selected code; with no project open the pinned chats and then
  the newest, five in all - one chosen opens its project too, then the chat - and three prompts of a new project (a
  VCL application, a console application, a package) in place of the suggestions.
- **Stop** (the composer's, beside Send while the assistant works), or **Esc** in the window (the input box, the transcript), ends the assistant's
  work. **Continue** sends the conversation again after an error, a stop, a declined answer, the
  tool-round limit or the cost limit. **New Chat** starts over.
- The status line counts the tokens of the chat (`1,800 in, 110 out, 2,400 cached`), how full the model's context
  window is after the last answer (`context 1%`: the last request's prompt and its answer) and, last, a rough cost. The
  cost comes from list prices that can change (Claude, OpenAI), or from what OpenRouter reports for each request; the
  local servers' models show none. In D6 Studio it is the status line at the foot of the view, as the Project
  Manager's; in Delphi 6's IDE and RAD Studio the window has a status line of its own. Its hint gives the numbers
  (`12,345 of 1,000,000 tokens`). At 80% the transcript says once what comes next.
- **Each turn's figures** stand in grey under its last answer: how long it took and the tokens it read and wrote - as
  the status line says them: in, out, cached (read from the prompt cache or written to it); its sub-agents' too -, and
  the model when it is another than the chat's first answer's (`3 s · 1.2k in, 198 out, 47.6k cached`). The cost is
  the status line's, for the whole chat. Each request reads the system prompt, the tools' definitions and the instruction files
  again, mostly from the cache: hence the cached figure. A saved chat keeps them with that answer (`TAiMessage.Turn`, the chat file's
  `turn`), so a reopened chat shows them too.
- **When it needs you** - a change or a question waits for your answer, or a turn ended - while the IDE is not the
  active window, the IDE's button on the taskbar flashes until you come back; with **Play a sound when the assistant
  needs you** in Settings, a sound comes with it (`TAiChatWindow.CallUser`).
- **Find** (Ctrl+F in the window, or the transcript's menu) shows a bar over the transcript: what you type is found in
  the whole conversation, any case - folded rows of tools and reasoning too -, every match marked, the current one
  selected and shown, its rows opened, with how many there are (`2 of 7`). **Enter** or **F3** goes to the next,
  **Shift+Enter** or **Shift+F3** to the one before, round the end; **Esc** closes the bar. The window takes these keys
  before the IDE's own Search commands (`TAiBlockView.Find`).
- **Long chats are summarized.** When a request's prompt reaches *Summarize at* tokens, the model
  first summarizes the conversation so far, then answers. The transcript shows
  `(Summarizing the conversation to fit the context window ...)` and then whether it worked. The
  requests after it start from the summary, so a chat can go on past the context window. With 0,
  or with a model that cannot summarize (Claude Haiku 4.5), start a New Chat when the window fills
  up. The summarizing is billed like a request: its tokens are in the counts and the cost. Who
  summarizes:
  - Claude: Anthropic's API, in the same request (default 150000 tokens, at least 50000);
  - OpenAI: OpenAI's server, in the same request (default 200000, below the 272,000 tokens from
    which OpenAI's prices double; at least 1000). Its summary is encrypted: the transcript cannot
    show it, and only OpenAI can continue from it. Switch to another provider after it, and that
    provider gets the whole conversation;
  - the other providers: the assistant itself, with a request of its own before the answer (default
    100000, at least 10000; with a model whose window is known, at most three quarters of it). The
    summary is readable, and every provider can continue from it.

## The tools

| Tool | What it does | Asks first |
|---|---|---|
| `update_todos` | The task list of a piece of work of several steps - each step pending, in progress or completed, the whole list at each call -, which the window shows above the composer under a line, folded to its title (how many are done) until the user opens it (`ShowTodos`; a reopened chat shows its last list); runs in Ask mode too | no |
| `ask_user` | Asks you a question with two to four answers to click (the one it recommends first) and Other for an answer of your own written in the message box; the answer is its result. Not a sub-agent's tool | no |
| `run_agents` | Hands one to four independent tasks to sub-agents that work at the same time (above, "Sub-agents"); the result is each one's report. Not a sub-agent's own tool | no (their changes ask) |
| `get_ide_state` | The project group, active project, open files (unsaved ones marked), the code editor's file, cursor and selection, the form shown | no |
| `list_project_files` | The files of a project, units with their forms | no |
| `read_file` | A text file with line numbers, in parts of up to 2000 lines; an open file from its editor buffer | no |
| `search_code` | Search in the project, the group, the open files, a folder, or the library (`scope: "library"`: every folder of the library and browsing paths, not the folders below them; Delphi's own only with `include_delphi`): plain text, or a regular expression line by line (`regex`) | no |
| `list_folder` | The files and subfolders of a folder | no |
| `list_packages` | The design packages the IDE has loaded (`IOTAPackageServices`) - name, description and file from its Known Packages - and the components each registers; with `package` all its components with their units and palette pages, with `filter` only the packages that match; then those installed but turned off (`AiLibraryTools`) | no |
| `find_component` | A registered component class to its unit (the class's RTTI - the VCL's class group first, as the IDE's active one may be CLX's or FireMonkey's, which is named too when it has a class of that name; else the unit the IDE's saved palette names), that unit's source or compiled unit, its package, palette page and ancestors | no |
| `find_unit` | A unit's file by its name: the project's units, its folder and search path, the library path, the browsing path (`AiIde.UnitFolders`), then Delphi's own Source; the source, else the `.dcu`; in RAD Studio a name without a unit scope tried with the project's scopes | no |
| `open_file` | Shows a file at a line in the code editor | no |
| `edit_file` | Replaces text that occurs once (or every occurrence) in the editor buffer | yes |
| `insert_text` | Inserts at a line, at the cursor, or in place of the selection | yes |
| `create_file` | A new file (system code page, CR LF), opened, optionally added to the project; not a project file (`.dpr`, `.dpk`) or a form (`.dfm`) - those come from `new_project` / `new_module`, which give them their `.res`, options and unit as the IDE does | yes |
| `save_files` | Saves files with unsaved changes; the project's afterSave hooks run for them | yes |
| `remember` | Adds a note to the *Notes* of the project's `AGENTS.md` or your own (above, "Memory") | yes |
| `use_skill` | A skill's instructions, by the name the system prompt lists (above, "Skills") | no |
| `compile_project` | Compiles with dcc32, unsaved changes included, into a scratch folder; returns the messages with file and line and lists them in the Messages view (group "AI Harness"). A project file that is not open is compiled from disk | no |
| `build_project` | Builds an open project with the IDE's own compiler into its own output folder, as Project \| Compile (make) or Project \| Build; when that fails, the messages of the scratch compile | yes |
| `run_program` | Builds, then runs the program: on its own (or waited for, with its exit code and console output, a long output's start and end), or under the IDE's debugger as Run \| Run, waiting until it stops | yes |
| `run_command` | Runs a command line with `cmd.exe` in the project's folder or another, for at most `timeout_seconds`; its exit code and output (above, "Commands") | yes, unless your rules allow it; refused when they deny it |
| the project's own | The tools of the settings files' `"tools"`, each a command line with parameters (above, "Project tools") | only with `"ask": true`; refused when the deny lists deny it |
| `web_search` | The provider's own search of the web (Claude, OpenAI's Responses API; above, "The web") | no |
| `fetch_url` | A web page as text, a text file as it is, in parts; not this machine or a private network | only when Settings ask |
| `debug_control` | The debugger's commands: continue, step over, trace into, run to a line, pause, reset; waits until the program stops again | yes, but pause |
| `debug_state` | Where the program stopped: the line and the source around it, the call stack, the threads, the IDE's exception notification | no |
| `debug_breakpoint` | Adds (with a condition or pass count), removes and lists source breakpoints | no |
| `debug_evaluate` | Evaluates an expression in the stopped program, as Evaluate/Modify (`,h` and the other formats) | only when it may call code |
| `program_screenshot` | A picture of the running program's window, for a model that sees pictures | no |
| `program_input` | Keys, typed text, clicks, drags and the wheel given to that window, with waits, then its picture; posted to its windows, or real input with the window in front (`real`) | yes (debugger) |
| `open_project` | Opens a project, package or project group as File \| Open Project; in a new group, or added to the open one | no |
| `close_project` | Closes the projects as File \| Close All; unsaved files: the IDE asks, or their changes are dropped | yes |
| `new_project` | A new application (with its main form), console application, library or package, made by the IDE's own wizard - the source, the `.dof`, the `.res` - and saved | yes |
| `new_module` | A new form, data module, frame or unit, made by the IDE's wizard, saved, added to the active project | yes |
| `add_project_resource` | Puts `{$R *.res}` into a project file that lacks it and saves the project; the IDE writes the `.res` (icon, version information) | yes |
| `remove_from_project` | Takes a file out of a project; it stays on disk | yes |
| `delete_file` | Deletes a file - a unit with its form - to the Recycle Bin (or for good); not a unit of an open project | yes |
| `rename_file` | Renames a unit as Save As does - its name, its form, the projects' uses clauses - and deletes the old files; any other file on disk | yes |
| `form_list_components` | A form's components as a tree, with positions and captions | no |
| `form_get_properties` | A component's published properties and values, nested objects too | no |
| `form_screenshot` | A picture of the designed form (its client area with its controls), for a model that sees pictures | no |
| `form_set_property` | Sets a property as the Object Inspector does (`Font.Style = [fsBold]`); an event's value is its handler, which the designer makes in the unit when it has none (`OnClick = Button1Click`), '' takes it away | yes |
| `form_add_component` | Adds a component of a registered class, with a parent, bounds and properties; a menu item into a menu or a menu item, an action into an action list, a field into a dataset (appended, named as the IDE names them); the class's unit into the form unit's interface uses clause when it is not there, as the IDE puts it at a save - `compile_project` compiles the editor's text before that | yes |
| `form_delete_component` | Deletes a component; Changes makes it again in its parent, a menu item or an action at its place there | yes |
| `get_settings` | A project's options (Project \| Options), the IDE's environment options (Delphi's folder, library and browsing paths, package output, compiling, the designer, code insight) and the code editor's (block indent, tabs, right margin, font); or the options named; or every option the IDE lists | no |
| `list_ide_commands` | The IDE's commands - every action and menu item of its forms and data modules, its own and those of the installed packages and experts - as lines id, menu path or caption, category, shortcut, state and the module whose code runs it; filtered by a text or a module | no |
| `run_ide_command` | One of them run by its id (`Owner.Name`), as a click on its menu item runs it; a disabled one is refused, the harness's own are left out | yes (IDE commands) |
| `set_project_option` | Sets one option of a project: a number (a switch 1 on, 0 off), True / False, or text | yes |
| `git_status` | The branch and the changed, staged and untracked files of the active project's Git repository | no |
| `git_diff` | A unified diff: the work tree's changes, the staged ones, a commit's, or the work tree against a revision; `stat` for the counts | no |
| `git_log` | The commits, newest first, of a file or folder or a revision range | no |
| `git_stage` / `git_unstage` | Stages paths, or every change, for the next commit - files with unsaved changes saved first -, or takes them out of the index | yes |
| `git_commit` | Commits what is staged with a message you may change first, after the project's beforeCommit hooks; nothing is pushed | yes |
| `git_branch` | Lists the branches, creates one and switches to it, or switches to another | yes, but list |
| `git_stash` | Lists the stashes, pushes the work tree's changes onto one, or pops the last | yes, but list |

**In D6 Studio** five more tools use D6 Studio's own services (`IKitStudioServices`, below); Delphi 6's IDE has none, and they
are left out there. A place is a file, a line and the name on it (`occurrence` when the line has it more than once).

**D6 Studio's Android programs** (`IKitStudioAndroid`, the kit's `KitStudio.inc`; D6 Studio's `SdOtaStudio` answers it):
an Android project - its platform Android, Project | Options | Application - is compiled by D6 Studio's own Android
compiler, not by dcc32. `compile_project` hands it to D6 Studio (`CheckAndroid`: the files as the IDE holds them, a
scratch package, its error with file and line), `build_project` builds it with the IDE into its package (`.apk`, the
project's output: `AiIde.ProjectOutputFile`), `run_program` runs it as the IDE's Run does (`RunAndroid`: built,
installed on the device adb reaches, started, with `debug` under the IDE's debugger, whose Open Tools API answers for
the Android session as for a Windows one; the active project only), `find_unit` and `search_code`'s `library` look in
its folders and D6 Studio's Android runtime (`AiIde.UnitFolders`), and the system prompt names the runtime's units and
what the compiler refuses. Two tools of their own: `read_android_guide` reads the developers' guide that Setup installs
beside the IDE (`AndroidGuide`: `ANDROID.md`) - its headings, or one section to the next heading of its level, which the
system prompt asks the model to read before it writes an Android program's code -, and `read_android_log` the log of the
device a Run goes to (`AndroidLog`: `adb logcat -d`, the Logcat view's routines, by default only the active project's
process). In another IDE, or a D6 Studio without it, none of this is there.

| Tool | What it does | Asks first |
|---|---|---|
| `find_declaration` | Where a name is declared, as Find Declaration does, with the declaration | no |
| `find_references` | Every place of a symbol in the group, the packages beside it and the open files, by code insight | no |
| `get_diagnostics` | Error Insight's errors - and, without errors, the inspections' warnings and the unused code's hints, as Editor Options turn them on - of a unit's, program's or package's text, without a compile | no |
| `rename_symbol` | D6 Studio's Rename: the rename planned and shown in the Refactorings view, where you apply it or not | no (you apply it there; not in Ask mode) |
| `run_tests` | The DUnit tests of a test project, or one class or test (by its name, or as the results name it, after its unit), run in the Test Explorer, each one's result - those that did not run too, with the Test Explorer's own summary | yes |
| `read_android_guide` | D6 Studio's guide to Android programs: its headings, or a section by its heading or a word of it | no |
| `read_android_log` | The Android device's log (logcat): its last lines (`max_lines`, 200 by default, at most 2000), the active project's process only unless `all` | no |

**Inline completion** (off until **Complete code in the editor as you type** is on in Settings), as Visual Studio
Code's inline suggestions, in D6 Studio's, Delphi 6's and RAD Studio's code editors alike: one engine decides
(`AiInlineEngine.TInlineEngine`), an editor bridge for each IDE reports the editor's events and does what the engine
asks of the editor (`AiEditorBridges`; below). After a pause in the typing (250 ms, 30 after Enter; Alt+\ asks at once)
with the caret at the end of a line of Pascal code or before closing characters only, nothing selected, the engine asks
and shows the answer as grey text at the caret - Tab puts it in, Ctrl+Right its next word, Esc takes it away, Alt+] and
Alt+[ step through other suggestions (another one is asked for with the ones shown). It is laid out as the code around
the caret: before closing characters its first line alone, without what repeats them; else an answer that begins a
statement of its own - after a line that ends with `;` or opens a block, or its first line indented - on a line of its
own, its lines moved right to where Smart indent puts a new line; a line past the editor's right margin - which the request
names - broken at a blank after a comma, a + or an and / or, outside strings and comments, the rest one Block indent in. The suggestions shown are kept (16): typing what one
goes on with, deleting what was typed or putting a word of it in shows the rest at once, without a request, and typing
what the answer coming goes on with keeps it coming. A request carries the 150 lines before the caret and the 40 after
it and what else the bridge knows: in D6 Studio its code insight's - the unit's interface section, the declarations of
the names near the caret, similar code of the other open files -, in Delphi 6 and RAD Studio the unit's interface
section and the most similar lines of the other open files by their words (windows of 10 lines every 5, the share of
their words - reserved words and names every unit has left out -, at least 0.2, the best two; no parser). A worker
thread (`AiInline`) sends them, with a prompt of its own and no tools, to the chat's provider - its key and address - on
the model of the setting `<Id>.CompletionModel` (empty: the chat's model), asking for a short answer (2048 tokens) at the
lowest effort, never summarized; or, with **Fill in the middle** (`<Id>.CompletionFim`), to the provider's
fill-in-the-middle endpoint (`TAiBackend.FillInMiddle`: `/completions` with a `suffix`, Mistral's `/fim/completions`),
the context as comments above the code. The answer streams: each line that is complete is shown at once, and the
request is ended as soon as the answer has said enough - more than 12 lines, the code after the caret written again, a
code fence closed (`CleanAnswer`). The prompt asks for the code between `<completion>` and `</completion>`; only that
is taken when the answer has the tags, and a block of reasoning an answer begins with (`<analysis>` ... `</analysis>`)
is left out - nothing is shown while it is still open (`AnswerCode`). One request at a time: a newer one cancels the one
running. The requests share one backend, so one HTTP session - the connection kept open between them, the proxy found
once - while the provider, the model and the endpoint stay the same; Settings' OK makes it again. The last failure's
reason is in the hint of Settings' check box. Each suggestion is a billed request: a fast, inexpensive model - or a
local code model - suits it.
The bridges:
- **D6 Studio** (`TStudioBridge`): D6 Studio's `IKitStudioEditor` (the kit's `KitStudio.inc`) - its editor's own
  events (a change of the text, a character typed, the caret placed) and keys through the harness's `IKitEditorSink`,
  its Scintilla's ghost text (the first line inside the line, the others under it), its Smart indent and code insight's
  context; its Editor Options' *Inline completion* and status bar switch it on and off.
- **Delphi 6 and RAD Studio** (`TOtaBridge`), whose editors offer no such service. What was typed: a timer (75 ms) reads
  the caret's file, line and column and the caret's line from the edit buffer itself (`IOTAEditReader` - never the
  editor's paint state, current only after a repaint) and tells the engine of an edit of the caret's line - a character
  typed - also lines the editor put in with it, a block it completed after begin or a template Tab expanded -, Enter
  (the caret on a later line with lines more, or the line before split; also a move, the text as it was, from a line that
  opens a block onto the blank line under it: a live template's next field), something deleted - and of a move of the caret;
  blanks the editor drops behind the caret (RAD Studio trims a line's end a moment after typing) are no change. A
  caret past the line's end (the editor's virtual space) counts as spaces up to it, and the caret's column is turned into
  its character with the IDE's `ConvertPos` (tabs). Its keys: a partial binding of the IDE's keyboard services
  (`IOTAKeyboardBinding`, where a key is taken before the editor's own) - Tab, Ctrl+Right, Esc, Alt+], Alt+[, and Alt+\
  -, each going on to the IDE when nothing is shown or the caret is no longer where it was shown. What is shown - the
  first line in grey at the caret, the further lines and an answer that begins a statement of its own in a box over the
  lines below, as neither editor can make room - is the one part each IDE draws its way. RAD Studio (`TRadBridge`): its
  editor line events (`ToolsAPI.Editor`, RAD Studio 12 and later) draw it after a line's own painting
  (`GetCharacterPosPx` counts columns as the caret does, from 1: measured), the canvas given back as it was. Delphi 6
  (`TD7Bridge`): a hook of the messages of its editor window (the edit window's `Editor`) draws it after each of the
  editor's own paints, in the editor's font (Editor Options) and grey half way to the ground the editor painted, clipped
  at the gutter; the place is the caret's as Windows has it (`GetCaretPos`) while the editor has the keyboard, a line's
  height measured as the caret moves to another line (the font's height plus 1 before: measured, 17 px rows for Courier
  New 10's 16), a character's width the font's average; the hook follows the window's end and gives the window its
  procedure back when no one hooked it after.
The self-test drives it as the developer does, in every IDE: characters and keys posted to the editor's window.**A tool's result is cut** when the results of one round of tools would take more than a quarter of
the model's context window (of 100,000 tokens when it is not known): at a line, with a note that
tells the model how to ask for less (`read_file` with `offset` and `limit`, `search_code` with
`max_results` or a narrower scope). The transcript marks such a result `(cut)`.

**Regular expressions** (`search_code` with `regex`) are the harness's own, as Delphi 6 has none: `.`,
classes `[a-z]` and `[^...]`, `\d \w \s` and their negations, `\b \B`, `^` and `$` (the line's ends),
groups `( )` and `(?: )`, `|`, and `* + ? {n} {n,} {n,m}` (also lazy). No backreferences, no
lookarounds. A line is matched in time proportional to its length (no backtracking).

`compile_project` never touches the project's own output. Everything goes to
`%TEMP%\D6AiHarness\<project>-<hash>\`. The compile works like this:
- **The project file.** A copy of it names its units with absolute paths.
- **Scratch copies.** Units come from scratch copies, in the system code page, when they have unsaved
  changes (their text or their form, the form taken from the designer), or when dcc32 cannot read
  them as they are (a BOM, UTF-16).
- **Options.** The project's `.cfg` supplies the options. In front of its paths go the project's
  folder and the copied units' own folders; after them, the IDE's library path.
- **Run-time packages.** When the project builds with them (`-LU` in its `.cfg`), copies of their
  `.dcp` files come first on the paths, in the scratch folder's `dcp\`: Delphi 6's IDE holds the
  packages it compiled with open for writing, and dcc32 could not open the originals. A copy is made
  again when its package changes.
- **Make.** It is a make (`-M`), as in the IDE. Before each compile, the `.dcu` of every unit copied,
  this time or the last time, is deleted, so changes that were undone never linger.
- **Paths.** dcc32 reads the system code page. Paths with other characters reach it in their short
  (8.3) form, and the names it prints are mapped back to the real files.

`build_project` and `run_program` build with the IDE's own builder (`IOTAProjectBuilder`), so the
program lands where the project's options put it: its output folder (a package in its package output
folder, or the IDE's). The builder tells an expert only whether it succeeded, so when it fails the
compile above runs too and gives the messages. A library or package runs through the project's host
application.

**The debugger.** `run_program` with `debug` starts the program with the IDE's own Run \| Run, with
the project's run parameters; the debugger's commands are the Open Tools API's (`IOTAProcess.Run`,
`Pause`, `Terminate`). The debugger answers at once and runs on: the tool waits in the worker thread,
asking the debugger's state in the main thread every 100 ms, until the program stops, ends or the
time given runs out. A stop is told from the state before the command by where it stopped, or by a
run seen in between; after a step the line it was on counts only at the end of the time given, as RAD Studio's
64-bit IDE goes on reporting the old stop for a while (before then only another line of source counts, once two polls
agree on it), and the result then says the step may not have ended. A step's result also says the line it began at.
RAD Studio's 64-bit IDE now and then does not take a step's command (after an evaluation): a step still stopped at its
line after 5 seconds, never seen running, is given once more, and the result says so. Then it reports the state as `debug_state` does: the line, the source around it,
the call stack (25 frames), the threads, and the IDE's exception notification while it is shown.

**Projects and files.** `new_project` and `new_module` hand the IDE creators that give no text of
their own (`IOTAProjectCreator50`, `IOTAModuleCreator`): the IDE writes the source it writes for
File \| New, and the files are saved at once. `rename_file` renames a unit through
`IOTAModule.FileName`, as Save As does, so the IDE renames the unit and the uses clause of its
projects.

## How it works

| Unit | What it holds |
|---|---|
| `AiText` | UTF-8 and code page conversions, files with their encodings (`..\kit\KitText.inc`); its own: the system code page, paths (`AiPathAgainst`, `AiFolderChain`), lists, lines, Base64, DPAPI |
| `AiJson` | JSON: a document tree, a parser and a writer (UTF-8, number literals kept) |
| `AiHttp` | An abstract HTTP client, its WinHTTP implementation (cancellable from any thread; the proxy of the environment variables, Windows or netsh, its login), a parser of server-sent events |
| `AiCore` | The provider-neutral model: the conversation, `TAiBackend` and its registry, context management (the window, summaries of long chats), `TAiTool` with schema validation and its bases (`TAiPathTool`, `TAiChangeTool`, `TAiServerTool` - a tool the provider runs, its calls and results `abServerCall` / `abServerResult` blocks -; `AsksFirst`: whether a call is approved first, `ApprovalKind`: what Allow all allows, `ChangedFiles`: the files Changes can put back, `TAiChangePreview.Allowed`: a rule allows it, `RememberText` / `Remember`: Always Allow), `TAiSettings`, the usage with its web searches and another model's side work (`SideTokens`, `SideCost`, `UsageOnSide`), a backend's `ModelOverride` and `NewAgentBackend`, `TAiToolList.Remove` and its `Version` (the tool list as sent is a version's), the places of the harness's own files (`HarnessPlaces`) |
| `AiAgent` | `TAiSession`, the agent loop in a worker thread: approvals by kind, the user's own text, the checkpoints of the files changed, the cap on a round's results, Ask mode (`ReadOnly`: `TAiTool.ReadsOnly`), the compile after a turn's changes (`CheckCode`: `TAiTool.ChangesCode`, `ChecksCode`, `TAiToolResult.Problems`), the host's check after it (`TurnCheck`: the afterTurn hooks), the cost limit, an agent's usage priced at its model (`UsageForParent`), the messages sent while a turn runs (`SendWhileBusy`, `TakeUnsent`) |
| `AiAgents` | Sub-agents: `run_agents`, the sessions it starts (on the agents' model: `TAiBackend.NewAgentBackend`), their events and approvals passed on to the chat's, their reports |
| `AiChats` | The checkpoints of a chat's changes (each file's text before a turn's first change and after its last), the chats on disk (JSON, with an index), the conversation as JSON (each turn's figures with its last answer), the line diff of the review |
| `AiTitle` | A chat's title written by its model: the request (`TitleRequest`), its answer cleaned (`CleanTitle`), the worker thread (`TAiTitleThread`, `NewTitleThread`) |
| `AiHistory` | The messages sent, for the input box's Up and Down: newest first, each once, at most 100, in `history.json` |
| `AiRegex` | The regular expressions of `search_code`: a parser, a Thompson automaton, a Pike machine |
| `AiRemote` | What the backends behind an HTTP API share: the client, the settings' values, the streamed POST tried again with backoff, the API's errors as messages, the GET of a model's information, the tool list in the API's form (`BuildToolsJson`: the harness's tools, and the provider's own as `ServerToolJson` declares them) |
| `AiClaude` | The Claude backend |
| `AiOpenAI` | `TAiOpenAICompatible`, the base class of the OpenAI-compatible backends (the Responses API and Chat Completions, summaries of their own), and the OpenAI backend |
| `AiCompat` | The OpenAI-compatible providers: OpenRouter, Ollama, LM Studio, a custom endpoint |
| `AiCompileCore` | dcc32's messages, the project file's paths rewritten, where its `{$R *.res}` goes, Pascal comments, Delphi 6's folder |
| `AiProcess` | Running a console program (dcc32) with its output captured (`..\kit\KitProcess.inc`; `RunConsole` its own) |
| `AiIde` | The Open Tools API: projects, modules, editor buffers (`..\kit\KitIde.inc`); its own: the cursor and the selection, the open and modified files, a file's text from its editor or disk; the paths of the tools and of the compiler; the IDE's and a project's options, a project's output file, the IDE's actions, the debugged process |
| `AiCodeTools`, `AiCompile`, `AiFormTools`, `AiOptionTools`, `AiProjectTools`, `AiDebugTools`, `AiIdeCommandTools`, `AiGitTools`, `AiCommandTools`, `AiWebTools` | The tools; `form_restore_component`, which Changes calls to make a deleted component again, is hidden from the model (`TAiToolList.AddHidden`). `AiCommandTools` also holds what `run_program` shares with `run_command` (`TimeoutArg`, `ProcessOutcome`), the one command runner of `run_command`, the project's tools and the hooks (`RunHooks`, `SaveWithHooks`, `LoadProjectRules`, `UpdateProjectTools`); `AiWebTools` the checks of an address (`UrlProblem`, `SiteAllowed`) |
| `AiRules` | The rules of the harness's settings files (`settings.json`: the user's and the project's folders', `AiCore.HarnessPlaces`): `run_command`'s allow and deny patterns, a command line split into its commands, Always Allow written into a file, the hooks, the project's tools (`TAiToolDef`, its command line from the call's values), and the trust of a project's file (its hash; `SettingsSummary` for the question) |
| `AiHtml` | A web page as text for `fetch_url`: its charset, its title, headings, lists, links with their addresses, entities |
| `AiStudioTools` | The tools of D6 Studio's own services, which the kit's `KitStudio.inc` declares (`IKitStudioServices`: `Supports(BorlandIDEServices, ...)`; D6 Studio's `SdOtaStudio` answers it); D6 Studio's Android programs for the other tools (`StudioAndroid`, `AndroidProjectFile`, `AndroidRuntimeFolder`) and their own, `read_android_guide` and `read_android_log` |
| `AiInlineEngine` | Inline completion's engine, the same in every IDE (`TInlineEngine`): when it asks, the request's lines, the layout, the alternatives, the cache and type-through, the keys; `TInlineBridge`, an IDE's editor as it sees it; `IInlineProvider`, what asks a model |
| `AiEditorBridges` | Inline completion's editor bridges: D6 Studio's (`TStudioBridge`, over its `IKitStudioEditor`), and `TOtaBridge` for RAD Studio's and Delphi 6's editors - the editor polled, a key binding, the context by the words of the open files -, drawn by RAD Studio's `ToolsAPI.Editor` events (`TRadBridge`) or in Delphi 6 by a hook of its editor window's messages (`TD7Bridge`) |
| `AiInline` | Inline completion's provider and its engine on the IDE's code editor (`InlineEngine`) while the setting is on: one backend kept, a request of its own in a worker thread - a chat's or a fill-in-the-middle one -, its answer streamed in parts and ended once it has said enough, cleaned (`CleanAnswer`) |
| `AiImages` | Pictures for the models: a control painted, a window as Windows shows it (`WindowImage`), a bitmap or a picture file as PNG in Base64, no larger than the models take (GDI+); a picture put into a tool's result (`PutImage`) |
| `AiPrompt` | The system prompt and the IDE's state sent with each message, with the prompt of its slash command and the files it names with @ (`ListMentions`: the attachments' chips use it too) |
| `AiCommands` | The slash commands: the built-in ones, the files of the user's and the project's folders, a message parsed, a prompt expanded; the skills, read from their folders the same way, and their list for the system prompt |

| `AiCompletion` | The input box's list of commands and files while `/` or `@` is typed |
| `AiHost` | The settings (registry) and the sessions made from them |
| `AiChatWin`, `AiApproveDlg`, `AiSettingsDlg`, `AiChangesDlg`, `AiTitleDlg`, `AiCleanChatsDlg` | The window and the dialogs: the chats saved and reopened, the files put back (`PutBackFile`), the transcript's links to files |
| `AiUI` | Their look, after D6 Studio's views: flat frames and tool bars, the IDE's fonts, IntelliJ's images (`KitBitmapIcons`), the view's status line (`..\kit\KitUI.inc`); its own: the window's colour scheme (`AiSetScheme` - `TAiScheme`, `ColourScheme` - on the kit's `TKitScheme`: the controls' own system colours mapped, the ones they had before kept, and the kit's painting mapped through it), the colours of a success, an error and a question (`AiOkColor`, `AiErrorColor`, `AiAskColor`), the font choice of Settings, the faded buttons, the approval's diff lines |
| `AiBlocks` | The view of blocks of the transcript, the task list and the attachments (`TAiBlockView`: `TAiLayout` paragraphs of runs, `TAiViewBlock` blocks; painted by itself with GDI, the same in every IDE), its scroll bar (`TAiScrollBar`) and the box that says text came below (`TAiNewTextBox`); its marks put each line's capitals in its middle (`LayPara`) and each mark on its first line's middle (`FirstLineMiddle`) |
| `AiMarkdown` | The answer's Markdown as runs of styled text, while it streams in; the files a line names (`NextTextPlace`, `LineStartPlace`) |
| `AiWizard` | The expert: View \| AI Assistant, the window registered with the IDE's desktop, the AI Assistant submenu of the code editor's local menu, Fix with AI Assistant in the Messages view's (the kit's `TKitLocalMenu`), and Ask AI Assistant About the Exception at the Run menu's end |
| `AiSelfTest` | The self-test in the IDE (on the kit's `TKitSelfTest`) |
| `AiIcons.bmp`, `AiIcons.rc` | The window's images: JetBrains' IntelliJ icons and D6 Studio's own drawings, a row of 16 x 16 cells (`AiIcons.bmp`) and linked as the resource `AIICONS` (`AiHarness.dpk`). `AiChatWin` names the cells (`ai...`) and maps its actions' images to them |

`AiText`, `AiUI`, `AiProcess` and `AiIde` compile the include files of `..\kit`, the code the IDE experts share with
the Git expert (`..\git`), under this package's names (`..\kit\README.md`). Their names begin with `Kit`
(`KitFlatToolBar`, `TKitStatusLine`, `TKitStringBuilder` ...); a change there changes both experts. What only the harness
uses is its own, in those units around the include files and in `AiBlocks`, its names beginning with `Ai`.

**Images.** The window shows its own images, never the IDE's. `KitBitmapIcons` (`..\kit\KitUI.inc`)
makes the image lists from the resource `AIICONS`: with alpha where comctl32 6 blends it (D6 Studio),
else blended onto the tool bar's ground with a mask (Delphi 6's IDE runs on comctl32 5). A disabled
command's image is greyed as Visual Studio greys it. The images are
made from the IntelliJ icons (`..\..\THIRD-PARTY-NOTICES.md` has their licence).

**A turn** runs in a worker thread:
1. The backend sends the conversation and streams back the assistant's message.
2. Each tool call is checked against the tool's schema.
3. A change is previewed and approved in the main thread.
4. The IDE's tools run in the main thread (`TThread.Synchronize`); the compiler runs in the worker
   thread.
5. The results go back as the next user message. The loop repeats until the model ends its turn,
   the user stops it, or the tool-round limit is reached.

The window gets the session's events through a queue and a posted message, so streaming never
waits for the window.

**The conversation is only appended to.** A message, once sent, never changes. That keeps the
model's reasoning blocks valid and the prompt cache's prefix intact. A failed, stopped or declined
answer is not added; the next message, or Continue, goes on from the user's last message.

**Context management is the core's, the same for every provider** (`AiCore`):
- **The figure.** A backend gives each message `ContextTokens` (its request's prompt and the
  answer) and the model's `ContextWindow`.
- **Summaries.** A summary of the conversation is a block of the kind `abSummary` at the start of
  an assistant message. It stands for everything before it: the requests after it start with the
  message that holds it (`TAiConversation.LastSummary`), in the form the provider's API takes. A
  summary its provider keeps encrypted is an `abSummary` block without text: that provider's
  backend starts its requests there itself, and the others send the conversation before it.
- **When.** `TAiBackend.CompactAt` decides when to summarize: the setting `<provider>.CompactAt`,
  at least the backend's `MinCompactAt`, and 0 when the model cannot (`ModelCompacts`).
- **The window.** The session passes the threshold on with the usage, and the window reports a
  summary from its block's events.

**The Claude backend** (`POST /v1/messages`, `anthropic-version: 2026-10-21`, streamed) sends:
- adaptive thinking with the chosen display, and `output_config.effort`;
- the system prompt with a cache breakpoint, plus the automatic cache breakpoint for the growing
  conversation;
- the tools with `eager_input_streaming`. The session validates their input itself, and input that
  is not valid JSON goes back to the model as an `INVALID_JSON` error;
- `fallbacks: "default"` with the beta `server-side-fallback-2026-07-01`, on the models that offer
  it. When a safety classifier declines a request, the fallback model answers in the same call.
  The thinking and tool calls of the declined attempt are neither run nor echoed;
- `context_management` with a `compact_20260112` edit (beta `compact-2026-01-12`) when `CompactAt`
  is not 0. It is triggered at `CompactAt` input tokens, and its instructions say what the summary
  keeps and that the summarizer calls no tools. The API returns the summary as a `compaction`
  block: that is the `abSummary` block, echoed as it came, also before a `fallback` block. The
  summary's own tokens (`usage.iterations`) are counted.

After a summary, the requests start with the assistant message that holds the compaction block, the
shape the API's documentation shows. A summary written by another provider, or one the model cannot
take, goes first as a user message of its own. The compaction beta goes with every request that
holds a compaction block, also when summarizing is off.

Before a model's first request, the backend asks the Models API (`GET /v1/models/<id>`, waiting 30 s
at most) for the model's window (`max_input_tokens`) and whether it can summarize
(`capabilities.context_management.compact_20260112`). It asks before each request until it gets an
answer (a refusal counts); until then it uses its own tables.

It keeps the assistant's blocks as the API sent them and sends them back unchanged. Rate limits,
overloads and server errors are retried with backoff (it honours `retry-after`; `AiRemote`, shared
with the other backends).

**The OpenAI backend** (`POST /v1/responses`, streamed) is stateless: `store: false`, and every
request carries the whole conversation as items. What it sends:
- the system prompt as `instructions`, the messages as items: the user's text as `input_text`,
  the tools' results as `function_call_output`;
- the tools as function tools with `strict: false` (their schemas have optional members);
- `reasoning` with the effort and the summary's kind, `include: ["reasoning.encrypted_content"]`,
  and `max_output_tokens`;
- `context_management` with a `compaction` entry and `compact_threshold` = *Summarize at*.

The items of an answer are kept as they came and sent back unchanged: `message` with its `phase`,
`reasoning` with its summaries and encrypted content, `function_call`, `compaction`. On 2026-11-22
OpenAI's API took them back with their ids.

The stream has `event:` lines and no `[DONE]`. The message is built from the output of
`response.completed` (or `incomplete`, `failed`); the deltas (text, reasoning summaries, the
calls' arguments) only show it while it comes. A response cut at the output limit stops as
`max_tokens`; a refusal, or `content_filter`, as declined.

The server's compaction (measured): once the input crosses the threshold, the server summarizes it
before it answers, and after the answer it summarizes the context again when that crossed it. The
output is then `[compaction, message, compaction]`, each `compaction` item encrypted. The requests
after it start with the last one, which OpenAI's guide allows. The usage counts the summaries.

The usage: `input_tokens` holds the cache reads (`cached_tokens`) and writes
(`cache_write_tokens`); the harness counts them apart. The window and the prices are those of
OpenAI's pages on 2026-12-15 (a prompt over 272,000 tokens is billed at OpenAI's higher long-context rates, which the
catalog does not hold):

| Model | Window (largest prompt) | Input | Cached | Cache write | Output (USD per million tokens) |
|---|---|---|---|---|---|
| `gpt-6.3-astra` | 922,000 | 8 | 0.40 | 10 | 40 |
| `gpt-6.2-sol` | 922,000 | 2 | 0.10 | 2.50 | 10 |
| `gpt-6.1-terra` | 922,000 | 1 | 0.05 | 1.25 | 5 |
| `gpt-6-luna` | 922,000 | 0.10 | 0.01 | 0.125 | 0.50 |

**The OpenAI-compatible providers** share the base class `TAiOpenAICompatible` (`AiOpenAI`). It
speaks the Responses API, as above, or Chat Completions (`POST <base>/chat/completions`):
- the system prompt as a `system` message; the user's text as one `user` message, the tools'
  results as `tool` messages before it;
- an answer as `content` plus `tool_calls`;
- `stream_options.include_usage` for the usage chunk, the output limit as `max_completion_tokens`
  (Ollama and LM Studio: `max_tokens`), the effort as `reasoning_effort`.

The stream is `data:` lines that end with `[DONE]`. The model's reasoning comes as
`reasoning_content`, `reasoning` or `reasoning_details` and is shown grey in the transcript. Tool
calls come in pieces or whole, and a call without an id gets one. An error inside the stream
(OpenRouter's chunk with an `error` member) ends the answer.

Each provider's specifics:
- **OpenRouter**:
  - the `reasoning_details` go back with their message unchanged, as its documentation asks;
  - Anthropic's models get the request's automatic `cache_control` breakpoint;
  - the cost is the one OpenRouter reports (`usage.cost`);
  - the window comes from the model's record (`GET <base>/model/<id>`, no key needed).
- **Ollama** takes no `tool_choice`. The window is the context of the loaded model
  (`GET /api/ps`).
- **LM Studio**: the window is the context of the loaded model (`GET /api/v1/models`, LM Studio
  0.4 and later).
- **The custom endpoint** knows nothing of its models: no window, no price.

These providers summarize long chats themselves. Once the prompt would reach *Summarize at* (the
last answer's context and what came after it), the backend first asks the model for a summary:
the conversation, then the summary's instructions, with no tool calls (`tool_choice: "none"`, or
no tools where the server takes no `tool_choice`). Then it sends the summary as a user message of
its own, in place of what it stands for. The summary is a readable `abSummary` block at the start
of the answer. Its request's tokens are counted with the answer's.

## Adding a provider

Write a unit with a class derived from `TAiBackend`:
- `Id` (the prefix of its settings) and `DisplayName`;
- the choices and defaults of the settings dialog: `ListModels`, `ListEfforts`, `ListReasoning`,
  `Default...`, and `KeyVariable`;
- `Send`. It turns the neutral `TAiConversation` into the provider's request and streams the
  answer to `TAiBackendEvents`. It returns a `TAiMessage` of `TAiBlock`s: text, reasoning, tool
  calls. Keep each block's provider form in `Native`, with `NativeOwner = Id`, so that it is
  echoed unchanged; blocks of another provider come with only their neutral fields;
- `Cancel` / `ResetCancel` (from any thread), and `EstimateCost` if you like;
- context management:
  - set each message's `ContextTokens` and override `ContextWindow`, for the figure.
    `ContextWindow` sends no request; learn the window in `Send`;
  - for summaries, override `SupportsCompaction`, `DefaultCompactAt`, `MinCompactAt` and
    `ModelCompacts`. In `Send`, once the prompt reaches `CompactAt`, summarize what came before:
    by the provider's API, or by a request of your own. Return the summary as an `abSummary` block
    at the start of the message, its text the summary, and report it with `BlockStarted` and
    `BlockFinished`;
  - start the requests with the message at `TAiConversation.LastSummary`, and count the summary's
    tokens in `Usage`. A summary another provider wrote (an `abSummary` block without your
    `Native`) goes in the form your API takes; Claude's backend sends it as a user message of its
    own.

Call `RegisterAiBackend` in the unit's `initialization` and add the unit to `AiHarness.dpk`. The
settings dialog lists every registered backend, and the tools and the loop work with any of them.

**A server that speaks OpenAI's API** needs only a class derived from `TAiOpenAICompatible`
(`AiOpenAI`). `AiCompat`'s providers are the examples. It says:
- `Id`, `DisplayName`, `DefaultBaseUrl` (with its `/v1`), `KeyVariable`, `KeyRequired`;
- `ListModels` and `DefaultModel`, and `ListEfforts`;
- its protocol: `DefaultProtocol`, or `ListProtocols` to let the settings choose.

And, where the server differs, it overrides:
- `AddHeaders`: the key's header (default `Authorization: Bearer`);
- `MaxTokensField`: the output limit's member;
- `TakesToolChoice`: False if the server takes no `tool_choice`;
- `AddChatOptions`: members of its own;
- `EchoReasoning`: the model's reasoning, back with its message;
- `KnownModel`: windows and prices it knows without asking;
- `AskWindow`: the window, from the server (`AskServer` GETs its JSON with the request's headers
  and tells a refusal, which is not asked again, from no answer);
- `ContextAdvice`, `ConnectionHint`: what the transcript says of a small context, or of a server
  that does not answer;
- `ServerCompaction`: the server summarizes (Responses' `context_management`).

## In Delphi 6's own IDE

The harness works in Delphi 6's own IDE as well as in D6 Studio, with the same tools (checked on
2026-12-03) but those of D6 Studio's own services (find_declaration, find_references, get_diagnostics, rename_symbol,
run_tests); inline completion through the harness's own host of the code editor (above, "Inline completion"). It
compiles against Delphi 6's own units alone, and what differs there:
- Delphi 6 says *Cannot find resource file ... Recreated.* when `add_project_resource` saves a project
  whose `.res` is not there yet, and writes the `.res`; its Project Manager's Remove asks once more.
  Answer them as usual: the tool goes on.
- `debug_breakpoint` sets and takes out a breakpoint with the editor's *Toggle Breakpoint* there, the
  file shown at the line: Delphi 6's Tools API cannot set one while no program runs, nor take one out.
- `compile_project` compiles with copies of the run-time packages' `.dcp` files (above): once
  Delphi 6's IDE has compiled with them, it keeps the originals open.
- `form_add_component` and the undo of a deleted component use the form's class group (VCL or CLX)
  while they work: Delphi 6's IDE switches the group only when a designer becomes the active window,
  and with the other group active a VCL form's classes (`TButton`, `TLabel`) are not found.

Builds from before 2026-11-24 do not work there: files open in the editor read as empty
(`read_file`, `edit_file`, `search_code` and `compile_project` go wrong), and the tool bar shows only
New Chat, Stop and Continue. If you use an older `AiHarness.bpl` in Delphi 6, build and install it
again.

## In RAD Studio's IDE

The same sources build for RAD Studio's IDE, its 32-bit and its 64-bit one (RAD Studio 13 was tested), with the same
tools but those of D6 Studio's own services, as in Delphi 6's IDE; inline completion through the harness's own host of the code editor (below, "Inline completion"). DXTools' setup, on the
[releases](https://github.com/tony2u/rad6studio/releases/latest) page, installs it ready built into both IDEs of the
RAD Studio version it names. To build it yourself, compile `AiHarness.dpk` with RAD Studio's compiler
for the IDE that loads it - Windows 32-bit for `bin\bds.exe`, Windows 64-bit for `bin64\bds.exe` - and install the
`.bpl` in that IDE (Component | Install Packages). The units use Delphi 6's unit names: the unit scope names must give
them RAD Studio's (`Winapi`, `System.Win`, `System`, `Vcl`, `Vcl.Imaging`; the default of a new project of RAD
Studio's). Delete an `AiHarness.cfg` that Delphi 6's IDE wrote beside the package: RAD Studio's compiler reads it and
finds Delphi 6's units. Compile `AiIcons.rc` into `AiIcons.res` first. What differs there:
- The system prompt tells the model it works in RAD Studio's IDE: the language is that Delphi's (its compiler version;
  generics, inline variables, `string` as `UnicodeString`), the unit scope names (`Winapi.Windows`, `System.SysUtils`
  ...) are right, a project's options belong to its build configurations and platforms, and its options file is the
  `.dproj` (`AiIde.ProjectOptionsFiles`, which `set_project_option` and `new_project` name too). In Delphi 6's IDE and
  D6 Studio it tells of Delphi 6's language and the `.dof` / `.cfg`.
- `compile_project` compiles the scratch copy with RAD Studio's dcc32 or dcc64 - the project's platform, Windows 32-bit
  or 64-bit - and the options of the project's active build configuration: RAD Studio keeps no `.cfg`, and its Tools
  API hands an expert no compiler messages. A project that is not open is compiled for Windows 32-bit.
- A project is its `.dproj` there: the tools name its source (`.dpr`, `.dpk`), as in Delphi 6. A project of
  Delphi 6's that RAD Studio opens gets a `.dproj`; RAD Studio asks whether to give it the VCL framework when one of
  its units uses the VCL.
- `new_project` makes a project of RAD Studio's own kind - Delphi, the VCL for an application, Win32 and Win64 - and
  writes its `.res` with what RAD Studio's wizard gives an application, its manifest (visual styles, per-monitor DPI)
  and its icon; RAD Studio replaces them with its own when it writes the project's resources. `close_project` closes a project group RAD Studio made for a new project, and never saved, without
  asking to save it.
- `run_program` and the tools that name the built program find it where the active configuration puts it (its output
  folder, `.\$(Platform)\$(Config)` for a new project of RAD Studio's).
- `set_project_option` sets the option in the active build configuration; what that configuration inherits (`Defines`
  from the base configuration) comes after the values set when the option is read back.
- The dialogs and the menus take RAD Studio's theme, light or dark, and take it again when it changes; the assistant's
  window keeps its own dark or light colours over it, and its bars' icons with them; the other icons are drawn in IntelliJ's dark colours on a dark ground. The first time
  the window opens (RAD Studio has no place saved for it) it comes at its own size, centred on the IDE.

## Limits

- A handler the designer makes has an empty body: the model writes it with `edit_file`.
- The git tools read the disk: unsaved changes in the editor are not in what they show. They run the
  `git.exe` the Git expert uses (its setting, else the PATH, else Git for Windows' folder); an argument the
  model gives that begins with `-` is refused.
- A component made again by Changes gets its properties, the controls inside it and its handlers back, not
  what other components referred to it (another's `FocusControl`, `PopupMenu` ...).
- `set_project_option` sets numbers, flags and text; not the version information's keys (a list).
  The IDE writes the project's options files: D6 Studio at once, Delphi 6 when the project is saved
  (File | Save All). `compile_project` reads the project's `.cfg`, so in Delphi 6 a changed option
  reaches it only after that save.
- `compile_project` compiles the unsaved changes of the project's units, the ones the project file
  names, and of their forms. Other files with unsaved changes (include files, units found on the
  search path) are compiled from disk, and the result says so.
- `build_project` and `run_program` need the project open in the IDE (`open_project`). In Delphi 6
  a failed build may wait for OK in the IDE's progress box when *Show compiler progress* is on.
- Under the debugger the program gets the project's run parameters (`set_project_option`
  `RunParams`); `parameters` is for a run without it. A run without it that is not waited for shows
  its windows as Run does; its console output is caught only when it is waited for.
- The exception the program stopped at is read from the IDE's notification: D6 Studio's gives its
  class and message, Delphi 6's only that there is one (its text is in labels with no window).
- `debug_evaluate` does not wait for an evaluation the debugger finishes later (one that calls code
  in the program); it reads fields and variables at once.
- `remove_from_project` goes through the IDE's Remove, which asks once more, as Delphi 6's does.
  `rename_file` does not change the uses clauses of other units that name the unit.
- Changes puts back text files, a form's changes and project options. Projects made or closed and renamed
  units are listed, to be undone in the IDE; a file put back is not saved.
- A chat is summarized only by models that can do it, at the prompt size set. A single request
  larger than the window (a huge tool result) still fails; New Chat starts over. A summary keeps
  what its instructions name, not every detail.
- The cost shown uses one price per token kind. Claude Haiku 5.5 costs more for prompts over
  100,000 tokens, and OpenAI's models twice as much input and 1.5 times the output for prompts over
  272,000 tokens, so their estimates are low for those. OpenAI's cache writes are priced at the
  30-minute rate (12-hour writes cost twice as much).
- OpenAI's summaries of a chat are encrypted: the transcript says that the chat was summarized, not
  what the summary keeps.
- A local server cuts what does not fit the context it gave the model (see "Local servers need a
  large context").
- A tool runs in the IDE's main thread at its next chance, also inside the IDE's own nested message
  loops (a dialog, a compile in progress). After Allow all of a kind, no dialog stands between
  the call and the change.
- In Delphi 6's IDE, which works in the system code page, characters that the code page lacks become
  `?`. D6 Studio, which works in UTF-8, keeps them.