# cb6build - building Delphi 6 and C++Builder 6 projects on a build server

`cb6build.exe` builds a Delphi 6 or C++Builder 6 project - or a project group - from the command
line exactly as RAD Studio's IDE builds it, runs the DUnit tests of Delphi 6 test projects, measures
their code coverage and writes the results in the formats build servers read. RAD Studio's Setup
installs it into C++Builder 6's `Bin`, beside `dcc32.exe`, `bpr2mak.exe` and `make.exe`, together
with this file.

What RAD Studio is and how Setup installs it: [README.md](README.md), beside this file.

## Why not the compilers alone

A Delphi 6 project RAD Studio builds gets more at its compile than `dcc32` does on its own: sources in
UTF-8 or UTF-16 given to the compiler in its code page (or to the UTF-8 compiler for a program that
runs in UTF-8), the manifest of *Project | Options | Application* (visual styles, DPI awareness, the
UTF-8 code page, the execution level), the build configurations, the resource scripts compiled by
`brcc32`, the modern program header, and the exception reports with their table of routines and
lines. A C++Builder 6 project is made by `bpr2mak` and `make`, which run `bcc32` and `ilink32` over
the project's `.mak`, with its resource scripts compiled by `brcc32` first. `cb6build` runs the same
steps as the IDE, so the program a build server makes is the one you build at your desk.

## Requirements

- Windows with C++Builder 6 (Update 4) installed and patched by RAD Studio's Setup (the modernized
  RTL/VCL), which also puts `cb6build.exe` into C++Builder 6's `Bin`. `dcc32.exe`, `bpr2mak.exe`,
  `make.exe` and `brcc32.exe` are that installation's.
- For Delphi 6 tests: DUnit on Delphi 6's library path or on the test project's search path (RAD
  Studio does not ship it).
- On GitHub Actions a self-hosted runner, as GitHub's own runners have neither Delphi 6 nor
  C++Builder 6.

`cb6build` reads the settings of the RAD Studio beside it (`D6Studio.ini`) and C++Builder 6's library
path and environment variables. It writes none of them.

## Usage

```
cb6build <project.dpr | package.dpk | project.bpr | package.bpk | group.bpg> [options]
```

A Delphi 6 project (`.dpr`, `.dpk`) is built as the IDE builds it; a C++Builder 6 project (`.bpr`,
`.bpk`) is built through `bpr2mak` and `make`. A project group (`.bpg`) builds its projects in its
order, Delphi and C++Builder projects alike. Run `cb6build -help` for the list below and the version.

| Option | What it does |
|---|---|
| `-make` | Compiles only what changed. Without it every unit is compiled again (a clean build). |
| `-config <name>` | Builds the build configuration `<name>` of each project. A project without one of that name fails. *Delphi 6 projects only.* |
| `-all-configs` | Builds every build configuration of each project, one after another. *Delphi 6 projects only.* |
| `-tests` | Runs the DUnit tests of the group's test projects after their build. *Delphi 6 projects only.* |
| `-coverage` | Runs the tests and measures which lines of the projects' other units ran. *Delphi 6 projects only.* |
| `-junit <file>` | Writes the test results as JUnit XML (runs the tests). *Delphi 6 projects only.* |
| `-cobertura <file>` | Writes the coverage as Cobertura XML (runs the tests with coverage). *Delphi 6 projects only.* |
| `-format text` | Messages as RAD Studio shows them: `[Error] Unit1.pas(24): ...` (the default). |
| `-format msbuild` | Messages as MSBuild writes them: `C:\...\Unit1.pas(24): error D6: ...` - Azure DevOps, Jenkins and TeamCity read them as errors and warnings of the build. |
| `-format github` | Messages as GitHub Actions' workflow commands: `::error file=src/Unit1.pas,line=24::...` - the errors and warnings are marked on the lines of the files, in the run and in a pull request. |
| `-timeout <s>` | Stops a test run that has not ended after `<s>` seconds (600 by default; 0: no limit). *Delphi 6 projects only.* |
| `-quiet` | Writes errors only, and the summary of each project. |

Without `-config` and `-all-configs` each Delphi 6 project is built in its active configuration.
GitHub's paths are relative to `GITHUB_WORKSPACE`, else to the current folder: run `cb6build` in the
repository's folder.

C++Builder 6 projects have no build configurations and no DUnit tests, so `-config`, `-all-configs`,
`-tests`, `-coverage`, `-junit` and `-cobertura` are refused (exit code 3) when a `.bpr` or `.bpk`
is built.

## C++Builder 6 projects

A `.bpr` or `.bpk` is built in the project's folder:

1. its resource scripts (`RESFILES`) are compiled by `brcc32` first, as the IDE does;
2. `bpr2mak` writes the project's `.mak` (`<project>.mak`);
3. `make` runs `bcc32` and `ilink32` over the `.mak` - with `-B` for a clean build, without it for
   `-make`.

The tools' output is read as the IDE reads it: `Unit1.cpp(12): E2451 ...` and
`Error E2268 Unit1.cpp 12: ...` are errors, `W8004` and `Warning ...` warnings, the linker's
`Error: ...` errors, and the banners and progress lines are left out of the messages (they stay in
the log unless `-quiet`). The program is made when `make` succeeds and the `.bpr`'s `PROJECT` file
(the `.exe` or `.bpl`) exists; the build fails otherwise.

A `.bpg` builds its projects one after another, in the order its `PROJECTS` lists them, whether they
are `.bpr`, `.bpk` or Delphi `.dpr`/`.dpk` projects.

### Android

A C++Builder 6 project whose target platform is Android is built to its package - the `.apk` - by RAD Studio's own
C++ front end: no `bcc32`, `bpr2mak` or `make`.

```powershell
cb6build -platform Android MyApp.bpr
```

- A VCL project - its source names the form unit with `USEFORM("Unit1.cpp", Form1)` - is compiled from `MyApp.cpp`,
  `Unit1.h`, `Unit1.cpp` and `Unit1.dfm`; a project with a `MyApp.dfm` form is compiled from that form and its source.
  A project with neither is refused, with the reason.
- The package is signed with RAD Studio's debug key (`android-debug.key` in `%LOCALAPPDATA%\D6Studio`).
- The Android runtime's sources must be found: the setup's `Source\Android`, or the `D6S_ANDROID_RTL` environment
  variable naming them (a development tree).
- The package is `MyApp.apk` beside the project (the project's output folder), as the IDE's *Build* makes it.
- `-config`, `-all-configs`, `-tests`, `-coverage`, `-junit` and `-cobertura` do not apply: a C++Builder 6 project
  has no build configurations and no DUnit tests. Deploying to a device is not part of a build - the IDE's *Run* does
  that.

## Exit code

| Code | Meaning |
|---|---|
| 0 | Every project was built and every test passed. |
| 1 | A build failed - also a build event's command (or a project or its configuration could not be read). |
| 2 | Every build succeeded, but a test failed, raised an exception or could not run. |
| 3 | The command line is wrong, a file is missing, or no C++Builder 6 was found. |

## Tests

With `-tests` (or `-coverage`, `-junit`, `-cobertura`), each test project of the group - a Win32
Delphi program whose sources use DUnit's `TestFramework` - is run after its build as RAD Studio's
Test Explorer runs it (*Run | Run Tests*):

- its tests are found in its sources: the classes that descend from `TTestCase` and their published
  methods;
- a *test host* is built from the test project - its own units, with a main block of RAD Studio's
  that runs DUnit's registered tests and reports each result -, written into RAD Studio's data
  folder; your test program is not changed, and its own main block (DUnit's window) does not run;
- the host runs without a window, in the folder of *Run | Parameters* (else the project's output
  folder), with its parameters and environment;
- a failed check is reported at the line of the test where it failed, an exception at the line that
  raised it, with its class and message.

A test project whose target platform is Win64, a host that cannot be built (`TestFramework` not
found: DUnit is not on the paths), that does not start, runs no test or does not end within
`-timeout` counts as a failed test run.

With `-coverage` the host runs under RAD Studio's coverage: each line of the test project's units -
its test units left out - is counted the first time it runs, at almost full speed.

## Reports

`-junit` writes one test suite per test project and one test case per test: its class
(`Unit.TClass`), name, time, file and line; a failure or an error with its message, class and place;
tests that did not run as skipped. A test host that failed is one more test case in error, so that a
broken run never shows green.

`-cobertura` writes one package per test project and one class per covered unit, with the hits of its
lines and the line rate of each routine. The paths are relative to the folder of the project or group
given.

Both are UTF-8 and read by Jenkins (JUnit, Coverage), Azure DevOps (Publish Test Results, Publish
Code Coverage Results), GitLab (`artifacts:reports`) and GitHub's test-report and coverage actions.

## What cb6build changes

- A Delphi 6 project: the programs, packages and units, where the project's options put them; the
  project's `.dof`, `.cfg` and `.res` only while it builds - switching to another build
  configuration, recording which configuration the units were built in, and the manifest. They are
  written back as they were when the project is done, so the work tree stays clean. A `.res` or
  `.cfg` the project did not have is made, as the IDE makes it.
- A C++Builder 6 project: the `.mak`, the object files, the `.res` files of its resource scripts and
  the program or package, where the project puts them.
- The version's build number is never raised (*Auto-increment build number* is for the IDE only).
- A Delphi 6 project's build events: `cb6build` runs its pre-build and post-build commands (*Project |
  Options | Build Events*) as the IDE does, in the project's folder, their output in the log and their
  errors as messages. A command that fails fails the build.
- The test hosts, in RAD Studio's data folder; Run's debug information, beside RAD Studio's settings.

## Examples

A clean build of a C++Builder 6 project group, with GitHub's annotations:

```
cb6build App.bpg -format github
```

An incremental build of one C++Builder 6 project:

```
cb6build Project1.bpr -make
```

A release build of a Delphi 6 project group with its tests and both reports:

```
cb6build App.bpg -config Release -coverage -junit out\test-results.xml -cobertura out\coverage.xml
```

### GitHub Actions (self-hosted runner)

```yaml
jobs:
  build:
    runs-on: [self-hosted, windows, bcb6]
    steps:
      - uses: actions/checkout@v4
      - name: Build
        run: cb6build App.bpg -format github
      - name: Build and test a Delphi 6 group
        run: cb6build DelphiApp.bpg -config Release -coverage -junit out\test-results.xml -cobertura out\coverage.xml -format github
      - name: Keep the reports
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: test-results
          path: out\
```

C++Builder 6's `Bin` must be on the runner's `PATH`, or call `cb6build` by its full path
(`C:\Program Files (x86)\Borland\CBuilder6\Bin\cb6build.exe`).

### Azure Pipelines

```yaml
steps:
  - script: cb6build App.bpg -format msbuild
  - script: cb6build DelphiApp.bpg -config Release -coverage -junit $(Build.ArtifactStagingDirectory)\tests.xml -cobertura $(Build.ArtifactStagingDirectory)\coverage.xml -format msbuild
  - task: PublishTestResults@2
    condition: always()
    inputs:
      testResultsFormat: JUnit
      testResultsFiles: $(Build.ArtifactStagingDirectory)\tests.xml
  - task: PublishCodeCoverageResults@2
    inputs:
      summaryFileLocation: $(Build.ArtifactStagingDirectory)\coverage.xml
```

### Jenkins

```groovy
bat 'cb6build App.bpg -format msbuild'
bat 'cb6build DelphiApp.bpg -config Release -coverage -junit out\\tests.xml -cobertura out\\coverage.xml -format msbuild'
junit 'out/tests.xml'
recordCoverage tools: [[parser: 'COBERTURA', pattern: 'out/coverage.xml']]
```

`cb6build` exits with 1 when a build failed and 2 when only tests failed: a pipeline that should
still publish its reports then runs those steps always, as above.
