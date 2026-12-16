# AI Assistant

## AI Assistant window

Choose View|AI Assistant, or its button at the end of the tool bar, to display the AI Assistant, a chat with an AI model that works with your code in the IDE: it reads and searches the code, edits it in the Code editor, compiles it, changes forms in the Form Designer and reads and sets the project's options. It also opens, creates, builds and runs projects, and debugs their programs with the integrated debugger. It asks you before every change, build and run. The AI Assistant is an expert of D6 Studio's that Setup installs; it uses only Delphi 6's Tools API, so it works in Delphi 6's IDE too.

Before the first chat, choose **Settings** and enter the API key of your provider (AI Assistant Settings dialog box), or set the provider's environment variable. Local servers (Ollama, LM Studio) need no key.

### Chatting

- Type a message in the box at the bottom, which shows the conversation's font. **Enter** sends it; **Ctrl+Enter** or **Shift+Enter** starts a new line. At the box's bottom right, faded until you point at them: **Attach** (pictures go with the message, other files are named with **@**), **Stop**, which stops the assistant while it works, and **Send**. At the right of the status line, as links: the mode of your messages (**Agent** or **Ask**, see Ask mode below), the model they go to and the effort they go with (how much the model reasons, for a provider with such levels) - click one to choose another.
- While the assistant works you can still send a message, to steer it: it shows in the conversation at once and reaches the assistant at its next step, with the results of the tools it is running, or as the next message when it finishes first. If it stops before it reads the message, the message goes back into the message box. While a change or a question waits for your answer, the message box holds your own answer, and Send waits.
- **Up** in the message box (on its first line) brings back the messages you sent before, newest first, and **Down** goes forward again, back to what you had typed - your last 100, for every chat.
- What goes with the next message shows above the message box: a chip for each picture and for each file named with **@**, with its size. Click a chip's **x** to take it away.
- Each message carries the IDE's state: the active project, the file in the Code editor with the cursor's line and column, and the selected text. So "this", "here" and "the selection" mean what you see.
- The assistant follows the instruction files: your own **%LOCALAPPDATA%\D7AiHarness\AGENTS.md**, then **AGENTS.md** and **CLAUDE.md** in the active project's folder and in the folders above it, the one nearer the project winning where two disagree. The AI Assistant reads them itself before each message, for every provider, and the conversation says which files it follows. Write in them what the assistant should always know: the project's rules, its style, what not to touch.
- The answer appears as it streams in, formatted: headings, bold text, lists, tables, code on a shaded ground. A block of code shows its language and two commands: **Copy**, and **Insert at Cursor**, which puts the code into the Code editor in place of its selection, else at its cursor (Edit|Undo takes it back). The whole conversation and the message box show JetBrains Mono 9 by default, which Setup installs, or the font **Conversation font** in Settings gives them.
- By default the window has light colours on a white ground, the colours of Windows. **Colour scheme** in Settings chooses dark colours instead: a black ground, with orange for links, the selection and the buttons you answer with. The tool bar at the top, the status line and the menus keep the IDE's colours.
- As in Claude Code, a dot begins each answer and each line of a tool: green when the tool succeeded, red when it failed, blue while it waits for your answer, blinking while it runs. The result under an open line begins with a grey corner under the dot, and your messages with **>**.
- Your messages are in shaded boxes. Point at one for **Copy**, **Edit** (it goes back into the message box, as Edit and Resend) and **Retry** (it is sent again at once, in a new chat that goes on from before it); point at an answer for **Copy**.
- The model's reasoning is one line, **Thought for 8 s**: click it to read the reasoning. The tools the assistant uses one after the other to read are one line too - **Read 3 files, searched twice** - that opens on each of them with its outcome; click one of those to see the start of its result. A change is a line of its own, opened on what changed: the lines removed on red, the lines added on green, and how many.
- While the assistant works, a line at the foot of the conversation says what it does and for how long; **Esc** stops it. After an error or a stop, **Continue** under the conversation sends it again; after an answer in Ask mode, **Go Ahead** there lets the assistant carry out what it proposed.
- A new chat shows a link to D6 Studio's repository on GitHub after its title, the provider and model of its first message and commands to begin with - explain, fix, review, document or test the selected code, fix the compile errors: click one to send it.
- The files the conversation names are links, underlined: click one to open the file in the Code editor at the line it gives. They are the file a tool works on, the places a tool's result lists - search hits, references, errors: up to ten under its outcome, each file and line once, and how many more there are - and the files the answer names that are there, as in **Unit1.pas** or **Unit1.pas(42)**: a name alone is looked for in the active project and the files open in the editor, a path from the project's folder.
- Every change, build and run is shown before it is made, in the conversation: the line of the change opens on what it will do - the lines removed on red and added on green, or what the action does - with **Allow**, **Allow All** of its kind for the rest of the chat, **Deny** and, where the proposed text can be changed, **Edit Text...**, which opens the dialog box Allow this change? (Allow this change? dialog box). To tell the assistant why you deny a change, type it in the message box before you click **Deny**. **Esc** or **Stop** denies it too. Reading and searching never ask, nor do opening a project, setting breakpoints, reading the debugger's state and pausing the program.
- For work of several steps the assistant keeps a task list, shown above the message box under a line: its title says how many steps are done. Click it to open the list on its steps, each with its state - done, under way, to do -, and again to close it; it stays as you left it while the assistant updates it.
- When it needs your choice to go on, the assistant asks in the conversation: the question with a button per answer, the one it recommends first. Click one, or write an answer of your own in the message box and click **Other**. **Stop** or **Esc** ends the turn instead.
- For independent work - searching or reviewing several parts of the project, changes to separate files - the assistant can hand up to four tasks to sub-agents that work at the same time. Each is an assistant of its own with the same settings and tools and the chat's model - or the model Settings give sub-agents, a cheaper one -, which gets only its task and gives back only its report. The conversation shows each one as a line under the call, its own steps under it; its changes are shown in its steps before they are made, as the assistant's are, and **Changes** lists them too. Their cost counts to the chat's, at their own model's prices, and **Cost limit per chat** holds for the chat and its sub-agents together. **Stop** stops them all. To ask for sub-agents yourself, use **/agents** or a new chat's **Review the project with sub-agents**.
- Edits go into the editor: you can undo them, and nothing is saved unless you allow it. When its work is done, the assistant saves the files it changed itself, which you allow as any change.
- The assistant can run a command line - a build script, a generator, a console test runner - with cmd.exe in the project's folder, without a window, for at most two minutes unless it asks for longer. Each command is shown before it runs, with **Allow**, **Always Allow in This Project** (the command runs without asking from then on), **Allow All Commands** for the chat, **Deny** and **Edit Text...** to change the command first. Your rules decide too: in **.d7ai\settings.json** of the project's folder or a folder above it, and in **%LOCALAPPDATA%\D7AiHarness\settings.json**, `"commands": {"allow": [...], "deny": [...]}` lists patterns of command lines, `*` standing for any text. A command a deny pattern matches is refused, one the allow patterns allow runs without asking. A line of several commands runs without asking only when each of them is allowed. The rules make the questions fewer; they are no sandbox: a command runs with your rights. A project's settings file comes with the project, so its allow list, its hooks and its tools count only once you trust it: before a message the conversation shows what it would let the assistant do, with **Trust This File** and **Not Now**, and asks again when the file changes. Its deny list counts at once.
- Hooks are commands the AI Assistant runs itself, written in the same settings files under `"hooks"`: **afterSave** for each file the assistant saves (a formatter: `$FILE` stands for the file, `"files": "*.pas"` limits it), **beforeCommit** before a commit (one that fails stops the commit), **afterTurn** when a turn that changed something ends (one that fails gives the assistant its output, and it goes on).
- The same settings files can give the assistant tools of the project's own under `"tools"`: each a name with a **description**, a **command** in which `$NAME` stands for the value of the parameter *name*, given in double quotes, its **parameters** (a description each, or `"values"` it must be one of and `"optional": true`), **timeout_seconds**, **ask** (shown to you before it runs; otherwise it runs without asking) and **readOnly** (it may run in Ask mode). A tool runs with cmd.exe in the folder that holds its settings file's **.d7ai** folder; the deny lists apply to it.
- Skills are instructions for a kind of work - how the project's data modules are written, the release checklist - in Markdown files, in the folder **.d7ai\skills** of the project's folder or a folder above it, and in **%LOCALAPPDATA%\D7AiHarness\Skills**. The assistant is told only their names and descriptions, and reads a skill when a task matches it.
- The assistant keeps notes: **/init** has it write the project's **AGENTS.md** from what it reads of the project, and when you say "remember that ..." it adds a note to the Notes of AGENTS.md - the project's, or your own **%LOCALAPPDATA%\D7AiHarness\AGENTS.md** for every project, which it reads first. Each note is shown to you first.
- The assistant can take a picture of the running program's window - the one being debugged, or the one it started - to check a change of the user interface, for a model that sees pictures.
- The assistant can search the web, where the provider has a search of its own (Claude, OpenAI), and read web pages - never this computer or a private network. A search costs what the provider charges for it and counts to the chat's cost. Settings turns either off, limits both to sites you name, and can have each page read asked first.
- The assistant can stage, commit, create and switch branches and push and pop stashes in the project's Git repository, each shown first; you can change a commit's message before you allow it. Staging saves the files with unsaved changes first; a branch switch or a stash is refused while files hold unsaved changes. It never pushes, pulls or fetches. **/commit** has it commit the work: it reads the changes, groups them, and stages and commits each group with a message in the style of the repository.
- **Changes** reviews the files the assistant changed in this chat and puts them back as they were (Changes of This Chat dialog box).
- After a turn that changed code, the assistant's work is compiled before it ends, unless the assistant compiled it since: when the project does not compile, the assistant gets the errors and fixes them (**Compile the project after the assistant changed code** in Settings).
- A chat stops before its next request once its rough cost reaches **Cost limit per chat** in Settings; **Continue** lets it cost as much again.
- Every chat is saved after each answer. **Chats** lists the saved chats: the pinned ones, then those of the active project, then the others by the day they were last saved (Today, Yesterday, This week, Older); choose one and it goes on where it was. The window's caption shows the title of the chat shown. A tool's result too large for the model's context window is cut, and the assistant is told how to ask for less.
- After a chat's first answer its model writes a title of a few words for it, which **Chats** lists in place of the first message. **Rename This Chat** gives the chat a title of your own, which the model does not replace; **Regenerate Title** asks the model for a new one.
- The window follows the active project: when you open a project or make another one active, the window shows that project's last chat, and says so, or a new chat when it has none - unless the assistant is working or the message box holds a message. **Follow the Active Project** in the Chats menu turns this off and on.
- A new chat lists chats to go on with: with a project open, its pinned and newest chats above the suggestions; with no project open, your pinned and most recent chats (choosing one opens its project too), and it offers to create a new VCL application, console application or package.
- Under each turn's last answer a grey line says how long it took and the tokens it read and wrote (cached: read from the prompt cache - each request reads the instructions and the tools' descriptions again, mostly from the cache), and the model when it is another than the chat's first; a reopened chat shows it too.
- When a change or a question waits for your answer, or a turn ends, while the IDE is not the active window, the IDE's button on the taskbar flashes until you come back; **Play a sound when the assistant needs you** in Settings adds a sound.
- **Ctrl+F** shows the find bar over the conversation: the matches of what you type are marked, folded lines of tools and reasoning included, and the current one is shown, with how many there are. **Enter** or **F3** goes to the next, **Shift+Enter** or **Shift+F3** to the one before; **Esc** closes the bar.
- The window's status line counts the tokens of the chat, says how full the model's context window is and, last, a rough cost. Long chats are summarized when the prompt reaches **Summarize at**, so a chat can go on past the context window.

### Commands and files in a message

- A message that begins with **/** and a command's name sends the command's request: type **/** to see the commands, Up and Down to choose one, Enter to take it. What you write after the name goes with it, as its subject. The built-in commands are **/explain**, **/fix**, **/review**, **/document**, **/tests**, **/fix-errors**, **/agents**, which hands the work you write after it to sub-agents - without it, they review the active project -, **/commit**, which commits the work in the project's Git repository, **/init**, which writes the project's AGENTS.md, **/exception**, which explains why the program stopped in the debugger, and **/help**: alone it shows the AI Assistant's guide - these topics - in the conversation, at no cost; with a question after it, the assistant answers the question from the guide.
- Commands of your own are Markdown files: the file's name is the command's, its text the request, where `$ARGUMENTS` stands for what you write after the name (without it, that follows the request). A first line `---`, a line `description: ...` and a line `---` say what the command does in the list. Put a project's commands into the folder **.d7ai\commands** in the project's folder or a folder above it, and your own into **%LOCALAPPDATA%\D7AiHarness\Commands**. A command of the project's folder takes the place of a command of the same name above it, of yours and of a built-in one.
- A picture you paste into the message box (**Ctrl+V**, **Shift+Insert**, or *Paste* on the box's context menu) or a picture file you drop on it goes with your next message, for a model that sees pictures. A file of another kind dropped on the box is named with **@**.
- **@** and a file's name, as in **@Unit1.pas**, sends the file with the message, as the assistant reads it, so that it needs no tool for it: type **@** to choose from the files of the active project and those open in the editor. A file not in the list is named by its path, relative to the project's folder; a path with spaces goes in double quotes, as in **@"My Notes\todo.txt"** (a file dropped on the box is named so). The conversation says which files went with the message.

### Ask mode

In Ask mode the assistant only reads, explains and plans: the tools that would change something are not run, and it describes the change instead. Choose **Ask** or **Agent** in the status line (or on the conversation's context menu); its link there shows the mode. **Go Ahead** leaves Ask mode and tells the assistant to carry out what it proposed, each change shown to you first as ever.

### From the Code editor, the Run menu and the Messages view

The Code editor's context menu has an **AI Assistant** submenu for the selected text, or without a selection the routine at the cursor: **Explain**, **Fix**, **Review**, **Document** and **Write Tests** send the commands of these names, and **Ask About the Selection** shows the AI Assistant to type a question. While the integrated debugger holds the program stopped - at an exception or a breakpoint -, **Ask About the Exception** has the assistant read where and why it stopped, look at the values that matter and propose a fix, changing nothing until you ask; the Run menu has it too, as **Ask AI Assistant About the Exception**. In the Messages view's context menu, **Fix with AI Assistant** has the assistant compile the active project and fix its errors.

### Inline completion

In the code editor of D6 Studio, Delphi 6 and RAD Studio (12 or later) the AI Assistant can also suggest code as you type, once you turn it on in Settings (**Complete code in the editor as you type**, AI Assistant Settings dialog box). It uses the chat's provider, and the chat's model unless you choose a faster one there - or a code model's fill-in-the-middle endpoint (**Fill in the middle**). The suggestion appears in grey at the cursor; **Tab** puts it in, **Ctrl+Right** its next word, **Esc** takes it away, **Alt+]** and **Alt+[** step through other suggestions. See Inline completion. Each suggestion is a request to the provider, which may cost money. Delphi 6's and RAD Studio's IDEs have no such feature of their own: there the AI Assistant draws the suggestion in their editor itself, its further lines in a box over the lines below, and **Alt+\** asks for one at once. It works the same in every IDE; to help the model it sends the code around the cursor and, in D6 Studio, what its code insight knows of it, in Delphi 6 and RAD Studio the unit's interface section and the most similar code of your other open files.

### Commands

| Command | Description |
|---|---|
| New Chat | Starts a new conversation. |
| Chats | Lists the saved chats and reopens the one you choose. Its menu also has **Rename This Chat** (a title of your own for the chat shown), **Regenerate Title** (the model writes the chat's title again), **Pin This Chat** (keeps it at the top of the list and of a new chat), **Delete This Chat** (deletes the chat shown and starts a new one), **Follow the Active Project**, **Delete Old Chats** (the chats not saved for a week up to a year, and those of projects that are no longer there; never a pinned one nor the chat shown) and **Open Chats Folder**. |
| Changes | Opens the Changes of This Chat dialog box (Changes of This Chat dialog box). |
| Stop | At the message box's bottom right, beside Send: stops the assistant while it works (Esc). |
| Ask About the Exception | On the Code editor's AI Assistant submenu and, as Ask AI Assistant About the Exception, on the Run menu, while the program is stopped in the debugger: has the assistant explain why. |
| Continue | Sends the conversation again after an error, a stop, the tool-round limit or the cost limit; also under the conversation then. |
| Agent, Ask | In the status line and on the conversation's context menu: the mode of your next messages. |
| Edit and Resend | In the conversation's context menu: lists your messages; the one you choose goes back into the message box, to change and send again, in a new chat that goes on from before it. The files, forms and project options the assistant changed from that message on can be put back first. The chat as it was stays in **Chats**. |
| Fork Chat | In the conversation's context menu: goes on in a copy of the whole chat; the chat as it was stays in **Chats**. |
| Go Ahead | Leaves Ask mode and lets the assistant carry out what it proposed. |
| Copy | On the conversation's context menu (Ctrl+C): copies the selected text of the conversation. |
| Find | On the conversation's context menu (Ctrl+F): shows the find bar over the conversation, with Previous Match, Next Match and Close. |
| Select All | Selects the whole conversation. |
| Settings | Opens the AI Assistant Settings dialog box. |
| Send | At the message box's bottom right: sends the message (Enter); while the assistant works, to it at its next step. |
| Attach | At the message box's bottom right: pictures to go with the next message; other files are named with @. |

The model in the status line is the one of the next message. Click it to choose another: its menu lists the providers, each with its model, the one in use checked, and **Settings**. The whole conversation goes to the one you choose. While the assistant works, it is not clickable.

### What the assistant can do

| Tool | What it does | Asks first |
|---|---|---|
| update_todos | Keeps the task list of a piece of work, shown above the message box | No |
| ask_user | Asks you a question with answers to click, or one of your own | No |
| run_agents | Hands up to four independent tasks to sub-agents that work at the same time and gives back their reports | No; their changes ask |
| get_ide_state | The project group, active project, open files, the Code editor's file, cursor and selection, the form shown | No |
| list_project_files, read_file, search_code, list_folder | Read the project's files and folders; an open file from its editor. search_code finds plain text or a regular expression, also in every folder of the library and browsing paths | No |
| list_packages | Lists the design packages installed in the IDE and the components each registers | No |
| find_component | Follows a component class to its unit, that unit's source, its package, its palette page and its ancestors | No |
| find_unit | Finds a unit's source - or its compiled unit - by its name, on the project's search path, the library path, the browsing path and in Delphi's Source; for an Android program, in its folders and the Android runtime | No |
| open_file | Shows a file at a line in the Code editor | No |
| edit_file, insert_text | Change text in the editor, which shows the change | Yes |
| create_file | Creates a file, optionally added to the project. Not a project or form file: new_project and new_module make those | Yes |
| save_files | Saves files with unsaved changes; the project's afterSave hooks run for them | Yes |
| remember | Adds a note to the Notes of the project's AGENTS.md or your own | Yes |
| use_skill | Reads one of your skills | No |
| compile_project | Compiles the project with unsaved changes into a scratch folder and lists the messages in the Messages view; a project file that is not open is compiled from disk. An Android program is compiled by D6 Studio's Android compiler | No |
| build_project | Builds the project into its own output folder, as Project\|Compile or Project\|Build; an Android program into its package (.apk) | Yes |
| run_program | Builds and runs the program, on its own or under the integrated debugger (Run\|Run). An Android program is installed on the device and started there, as Run does | Yes |
| run_command | Runs a command line with cmd.exe and gives back its exit code and output | Yes, unless your rules allow it; never when they deny it |
| The project's tools | The tools of the settings files, each a command line with parameters | Only when the tool says so; never when the deny lists deny it |
| web_search | Searches the web with the provider's own search (Claude, OpenAI) | No |
| fetch_url | Reads a web page as text; not this computer or a private network | Only when Settings ask |
| debug_control | Continues, steps over, traces into, runs to a line, pauses or resets the program | Yes, but pausing |
| debug_state, debug_breakpoint, debug_evaluate | Where the program stopped, with its call stack and threads; source breakpoints; an expression evaluated | No, but an evaluation that calls code in the program |
| program_screenshot | A picture of the running program's window, for a model that sees pictures | No |
| program_input | Gives the running program's window keys, typed text, mouse clicks, drags and the wheel, with waits between them, then takes its picture. The input goes to the program's windows and leaves your mouse and keyboard alone; for a program that reads the keyboard or the mouse directly, it can use them instead, the window brought to the front, and puts the pointer and the window in front back afterwards | Yes, with the debugger's commands |
| open_project, close_project | Open a project or project group, close the projects | Closing |
| new_project, new_module | Create a project, form, data module, frame or unit as File\|New does, and save them | Yes |
| add_project_resource | Gives a project its resource file (the icon and version information) | Yes |
| remove_from_project, delete_file, rename_file | Take a file out of a project, delete it, rename a unit with its form | Yes |
| form_list_components, form_get_properties | Read a form's components and properties | No |
| form_screenshot | A picture of the form in the Form Designer, for a model that sees pictures | No |
| form_set_property, form_add_component, form_delete_component | Change a form, shown in the Form Designer. The AI Assistant puts a form's controls on it this way, not in code, unless you ask for code. An event's value is the name of its handler: the Form Designer makes the method in the unit when it has none. A menu item goes into a menu or a menu item, an action into an action list, a field into a dataset; a component's unit goes into the unit's uses clause at once | Yes |
| get_settings | Reads the project's, the IDE's and the Code editor's options | No |
| list_ide_commands | Lists the IDE's commands - the actions and menu items of its windows, also those installed packages and experts add - each with its menu path, shortcut, state and the package or expert whose code runs it | No |
| run_ide_command | Runs one of those commands, as a click on its menu item runs it; a command that opens a dialog box waits until you close it | Yes, as IDE commands |
| set_project_option | Sets one option of a project | Yes |
| git_status, git_diff, git_log | Read the Git repository of the project: the changed files, the differences, the commits | No |
| git_stage, git_unstage, git_commit | Stage files or take them out of the index, commit what is staged; nothing is pushed | Yes |
| git_branch, git_stash | List, create and switch branches; list, push and pop stashes | Yes, but listing |
| find_declaration, find_references | Where a name is declared, and every place of its symbol in the projects and the open files, by code insight | No |
| get_diagnostics | Error Insight's errors, and the warnings and hints the Code editor shows, of a unit, program or package, without a compile | No |
| rename_symbol | Plans D6 Studio's Rename and shows it in the Refactorings view, where you apply it or not | No (you apply it) |
| run_tests | Runs the DUnit tests of a test project, or one class or test, in the Test Explorer, and reports each one's result, those that did not run too | Yes |
| read_android_guide | Reads D6 Studio's guide to Android programs: its headings, or the section on what the AI Assistant is about to use | No |
| read_android_log | Reads the Android device's log, as the Logcat view shows it: the last lines of the active project's program, or of every process | No |

find_declaration to run_tests work with D6 Studio's code insight, Error Insight, refactorings and Test Explorer, the last two with its Android programs; in Delphi 6's IDE the AI Assistant has no such tools.

`compile_project` never writes the project's own output: it compiles into a folder under `%TEMP%\D7AiHarness`. `build_project` and `run_program` build with the IDE, into the project's output folder.

For an Android program the AI Assistant knows D6 Studio's Android compiler and its runtime: it compiles the program with that compiler, looks up units and classes in the runtime's units, reads the section of D6 Studio's guide to Android programs on what it is about to use before it writes their code, and `run_program` installs the program on the device and starts it, under the debugger too, where `debug_state`, `debug_evaluate` and `debug_control` work as for a Windows program; after a run `read_android_log` reads the program's lines of the device's log - its exceptions and what it wrote. An Android program runs as the active project only.

**Note:** The git tools read the files on disk, not the unsaved changes in the editor. They need Git for Windows: the git.exe of **Git executable** in Settings, else the one on the PATH or in Git for Windows' folder.

## AI Assistant Settings dialog box

Use the AI Assistant Settings dialog box to choose the provider and model of the AI Assistant, how it connects and what its tools may do. Choose **Settings** in the AI Assistant window to open it. Its groups lie in two columns - Model, Connection and Providers on the left, Limits, Tools and Sub-agents on the right - over the Inline completion and Window groups, which lie across both. Each provider keeps its own values, the models of its sub-agents and of its inline completion too; the Limits, Tools, Window and whether inline completion is on hold for every provider.

### Model

| Option | Description |
|---|---|
| Provider | The service the assistant uses: Claude (Anthropic API), OpenAI, OpenRouter, Ollama, LM Studio, an OpenAI-compatible endpoint, or a provider your list defines. |
| Model | The model, chosen from the provider's list or typed. |
| Effort | How much the model reasons; `default` leaves it to the model. |
| Show reasoning | How much of the model's reasoning the transcript shows. |

### Limits

| Option | Description |
|---|---|
| Output limit (tokens) | The longest answer the model may give. |
| Tool rounds per message | How many rounds of tools the assistant may use for one message. |
| Summarize at (tokens) | The prompt size at which the conversation so far is summarized. 0: never. |
| Cost limit per chat (US$) | The rough cost at which a chat stops before its next request; **Continue** lets it cost as much again. 0: no limit. A provider whose prices are unknown has none. |
| Compile after the assistant changed code | After a turn that changed code, compile the active project unless the assistant compiled it since, and give the assistant the errors. On by default. |

### Tools

| Option | Description |
|---|---|
| Search the web | The assistant may search the web with the provider's own search, where it has one (Claude, OpenAI). On by default. |
| Read web pages | The assistant may read web pages. On by default. |
| Ask before reading a page | Each page read is shown to you first. Off by default. |
| Allowed sites | The sites the assistant may search and read: host names separated by spaces, their subdomains included. Empty: any site. |
| Git executable | The git.exe of the assistant's Git tools. Empty: the one on the PATH, else in Git for Windows' folder. |

A new chat takes the tools as they are set; a chat that runs goes on with those it began with.

### Sub-agents

| Option | Description |
|---|---|
| Use the model | The model of the sub-agents the assistant hands tasks to: one of the provider's, or typed. **The chat's model**, the default, gives them the chat's. A cheaper model makes their side work cost less; their cost counts to the chat's at their model's prices, and the status line's hint says what they spent. Summaries of a long chat stay with the chat's model. |

### Connection

| Option | Description |
|---|---|
| Base URL | The server's address. Left as it is, it is the provider's own; change it for a proxy, another port or another server. |
| Protocol | The API the server speaks: Chat Completions or Responses (for an OpenAI-compatible endpoint). |
| Key | The API key. It is kept encrypted for your Windows account. Without a saved key, the provider's environment variable is used (`ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `OPENROUTER_API_KEY` ...). |
| Forget the saved key | Deletes the saved key. |

The assistant reaches the server through the proxy it finds first of these: the environment variables that git and curl use - **HTTPS_PROXY** (**HTTP_PROXY** for an http:// address), else **ALL_PROXY**, as `http://host:port` or `http://user:password@host:port`, with **NO_PROXY** listing the servers reached without it -; Windows' proxy settings; the proxy set with `netsh winhttp set proxy`. A server on this computer, such as Ollama or LM Studio, is always reached directly. The proxy must be an HTTP proxy, not a SOCKS proxy.

### Providers

The line says which list of providers and models applies. **Edit the list** opens a list of your own in the Code editor (AI Assistant providers and models).

### Inline completion

| Option | Description |
|---|---|
| Complete code in the editor as you type | Suggests code at the end of a line after a pause in the typing; **Tab** puts it in (AI Assistant window). Off by default. Its hint tells why the last request failed, if it did. Unavailable in RAD Studio before version 12. |
| Model | The model of the suggestions: one of the provider's, or typed. **The chat's model**, the default, uses the chat's. The suggestions go to the provider chosen under Model, with its key and connection; each asks for a short answer at the lowest effort, so a fast, inexpensive model suits them best. |
| Fill in the middle (code models only) | Sends each suggestion to the provider's fill-in-the-middle endpoint instead of its chat: the code before and after the cursor, for a code model trained to fill the gap - such as Qwen2.5-Coder in Ollama, or Mistral's Codestral -, which answers in a fraction of a chat model's time. Only for providers that speak OpenAI's API (Ollama, LM Studio, OpenRouter, your own endpoint). |

### Window

| Option | Description |
|---|---|
| Colour scheme | The AI Assistant window's colours: **Light theme** (the default), the light colours of Windows, or **Dark theme**, light text on a black ground. They stay as chosen when the IDE's theme changes. |
| Conversation font | The font of the conversation and the message box: its name and its size. JetBrains Mono, 9 by default - Setup installs it. **(Default)** in the name box takes the Code editor's font, and follows a change of it; in the size box it is 9; Windows Terminal's font, for one, is Cascadia Mono, 12. |
| Play a sound when the assistant needs you | A sound with the flashing taskbar button when a change or a question waits, or a turn ended, while the IDE is not the active window. Off by default. |

**Note:** Local servers need a large context: give the model at least 32,768 tokens (Ollama's *Context length*, the context length LM Studio loads the model with). What does not fit is lost.

The settings are kept under Delphi 6's registry key, so they are the same in D6 Studio and Delphi 6.

## Allow this change? dialog box

The AI Assistant asks about every change it makes, build and run - an edit, a new file, a save, a change of a form or of a project option, a build, a run, a step of the debugger - in its conversation (AI Assistant window). This dialog box opens when you choose **Edit Text...** there, to change the text the assistant proposes before you allow it, and when the conversation is not shown. It names the tool and the file, and shows the change as lines: the lines that stay in grey, the ones that go on red (`-`), the ones that come on green (`+`).

| Button | Description |
|---|---|
| Edit Text | Shows the text the assistant proposes - an edit's new text, an insert, a new file's content - in a box where you can change it. **Allow** then makes the change with your text, and the assistant is told what was applied. **Show Changes** shows the lines again. |
| Allow | Makes this change. |
| Allow all | Makes this change and every later one of its kind in this chat without asking. The button names the kind: edits (text, forms, options, saves), file changes (new projects and modules, removing, deleting, renaming, closing), builds and runs, debugger steps, commands, Git changes, web pages, or IDE commands (the IDE's own commands and those of its packages and experts). |
| Deny | Refuses the change. Type in the box why, if you like: the reason goes to the assistant. |

## Changes of This Chat dialog box

Choose **Changes** in the AI Assistant window to review the files the assistant changed in this chat and to put them back as they were.

| Item | Description |
|---|---|
| Show | Which changes: all of this chat, or those from one of your messages on. |
| The list of files | The files changed; **(new)** marks a file the assistant made. After them come the changes that are not a file's: those of forms and project options, which can be put back, and those that cannot be put back here - a project made or closed, a unit renamed -: undo those in the IDE. |
| The lines | For the file chosen, its text before the changes against its text now: the lines that differ, with three lines around them. |
| Revert File | Puts the file chosen back as it was before the changes shown. For a change of a form or a project option, the button is **Revert Change**: it puts the property, component or option back as it was before it. |
| Revert All | Puts every change shown back: the forms' and the options' first, the newest first, then the files. |

A file is put back in its editor, unsaved: **Edit|Undo** takes it back again. A file the assistant made is taken out of the project and deleted to the Recycle Bin; a file deleted since is made again in the encoding it had. When a file changed after the assistant's last change, the line under the list says so: putting it back drops that change too. A component the assistant deleted is made again with its properties, the controls inside it and its event handlers; what other components referred to it is not set again. The assistant is told what was put back with your next message.

## AI Assistant providers and models

The providers the AI Assistant offers, their models, each model's context window and prices come from a list in JSON. The assistant comes with one; you can keep your own.

To use a list of your own:

1. Choose **Settings** in the AI Assistant window.
2. Choose **Edit the list**. The settings are saved, the file `%LOCALAPPDATA%\D7AiHarness\providers.json` is made from the list the assistant came with, and it opens in the Code editor.
3. Change it and save it. The provider menu and Settings show the change at once; a chat takes it at its next message.

While that file is there it is the list, in place of the one the assistant came with. Delete it to go back. A file that is not valid JSON, or an entry that cannot be used, is reported in a message box.

When a newer version of the assistant comes with a newer list, the changes of that list are brought into your file the next time the IDE starts: new providers and models are added, the ones it no longer has are removed, and new defaults, prices and context windows are taken. What you changed yourself is kept: a value you changed stays, a model you changed stays even when the new list drops it, and a provider or model you removed is not added again. A message box lists what changed, and so does the hint of the line in **Settings**, which then says *(updated)*. The file `providers.base.json` beside yours keeps the list your file was last brought up to date with; leave it there. A file made by an earlier version of the assistant, which has no such file beside it, gets only the new models of the providers it lists.

```
{
  "format": 1,
  "providers": [
    { "id": "Ollama", "defaultModel": "my-model",
      "models": [ { "id": "my-model", "window": 65536 } ] },
    { "id": "MyCloud", "name": "My Cloud",
      "baseUrl": "https://api.mycloud.example/v1",
      "protocol": "Chat Completions", "keyVariable": "MYCLOUD_API_KEY",
      "models": [ { "id": "big-coder", "window": 262144 } ] }
  ]
}
```

- An entry with a built-in provider's id (`Claude`, `OpenAI`, `OpenRouter`, `Ollama`, `LMStudio`, `OpenAICompatible`) gives that provider its models; it may also change its name, `baseUrl`, `keyVariable`, `keyRequired` and `protocol`.
- An entry with another id defines an OpenAI-compatible service of its own, with its address, key variable, protocol and models.
- `models` replaces the provider's list; `window` is the context window in tokens. The prices `input`, `cacheRead`, `cacheWrite` and `output` are US dollars per million tokens; without them the assistant shows no cost.
- Without `defaultModel`, the first model is the default.
