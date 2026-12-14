# CLAUDE.md

Guidance for Claude Code in this repository. Machine-specific notes go in `CLAUDE.local.md`
(git-ignored).

# loveseattv-tvos

LoveseatTV for Apple TV: a cozy, native SwiftUI tvOS media hub and Home Assistant companion.
It shows what's on, what's next and where to watch it, from the self-hosted
`cbyrd01/loveseattv-server`, and talks to Home Assistant. Profiles switch automatically with
the tvOS user (User Management entitlement), and a **Together** toggle in the top bar records
what a couple watches as one.

**Status:** Plan 1 is done: setup's health check, the top bar, Settings and About, a Top Shelf stub
and the UI tests. Pairing is plan 2.

## Commands

- Once per clone: `mise install`, then `mise run setup` (git hooks, and Apple's Xcode agent
  skills exported from your Xcode if they match `scripts/apple-skills.sha256`).
- `mise run gate`: swift-format (strict) and SwiftLint, ShellCheck and shfmt, zizmor, the hook
  tests, and gitleaks over the whole history.
- Building needs only Xcode 27.2.
- `mise run test`: the package tests, then the app build, both below (not in the gate; run it
  outside the sandbox).
- Build the app: `xcodebuild build -project LoveseatTV.xcodeproj -scheme LoveseatTV -destination 'platform=tvOS Simulator,name=Apple TV 4K (4th generation)' -quiet`
- Test the package: `xcodebuild test -workspace LoveseatKit -scheme LoveseatKit -destination 'platform=tvOS Simulator,name=Apple TV 4K (4th generation)' -quiet`

## Engineering rules

- **Latest OS and tools only:** tvOS 27, Swift 6.4, the newest APIs, no `#available` guards.
- Swift 6 language mode, complete strict concurrency, no warnings.
- **No third-party Swift packages** unless approved as below; Apple's frameworks first.
- **Bring your own key:** no key, token or server address is committed, bundled or logged.
  Credentials live in the Keychain. Everything the server and Home Assistant send is untrusted.
- Show TMDB's logo and "This product uses the TMDB API but is not endorsed or certified by
  TMDB." in About, and credit streaming availability to JustWatch.
- Swift Testing (`import Testing`), TDD: watch each test fail before writing the code. The one
  exception is the `LoveseatTVUITests` target, which uses XCTest because UI automation
  (`XCUIApplication`, `XCUIRemote`) has no Swift Testing form; the maintainer approved it on
  2026-12-13.
- Log with `os.Logger`; no `print`. Never log tokens, viewing history or profile names.
- Small, single-purpose files of at most 400 lines. Comments state the current rule or fact.

## Apple tvOS HIG & SwiftUI compliance

Follow Apple's Human Interface Guidelines for tvOS strictly; when unsure, read the HIG page
rather than guessing. The `hig-reviewer` agent checks every UI change.
The app's colours, type, components and words are in `docs/design-language.md`, which works
inside these rules.

- **Focus first.** Every interactive element is reachable and visibly focused with the Siri
  Remote alone. Use the system's focus effects (`.buttonStyle(.card)`, `.borderless`,
  `.plain` with care, `hoverEffect`) rather than hand-made highlights. Shape focus with
  `@FocusState`, `.focusSection()`, `.defaultFocus` and `.focusable()`: predictable paths, no
  dead ends or traps, and focus restored when returning to a screen.
- **The remote:** Menu/Back always goes back one level (top level: to the Home Screen); Play/Pause
  acts on the focused media (`.onPlayPauseCommand`). No touch-surface gestures beyond the
  system's; no game controller required.
- **Ten-foot layout:** keep content inside the safe area (60 pt top and bottom, 80 pt at the
  sides); text in system styles, legible from the sofa; artwork as the hero, with
  parallax-ready layered images where the HIG calls for them. Liquid Glass and materials on
  chrome only, never over artwork or video.
- **Native patterns:** `TabView` top-bar navigation (the Together control sits beside the tab
  bar, not in it; placement still to prototype, see `docs/design-language.md`),
  `NavigationStack`, lazy stacks and grids, `.searchable`, `AVPlayerViewController` for
  playback. UIKit only where SwiftUI can't do the job.
- **Top Shelf:** a Top Shelf extension offers Continue Watching and Up Next, each item deep
  linking into the app.
- **Users:** profile data follows the current tvOS user (`com.apple.developer.user-management`);
  nothing per-person in shared storage.
- **Accessibility:** VoiceOver labels on artwork-only controls; respect Reduce Motion, Bold
  Text, Increase Contrast and Dynamic Type.
- **Concurrency:** `@MainActor` views and models, `@Observable` (not `ObservableObject`),
  `Sendable` data, structured concurrency (`.task {}`, `async let`, task groups) and
  cancellation; no callbacks, Combine or `DispatchQueue` in new code.

## Passing the gate the first time

The checks run as early as they can, so write to them rather than fixing afterwards:

- **Each edit:** a hook formats and lints the file (swift-format and SwiftLint; shfmt and
  ShellCheck; zizmor) and returns what's left. Fix it before the next edit. **Each stop:** the
  same on changed Swift. **Each commit:** the staged files' linters. **CI:** all of `mise run gate`.
- SwiftLint (`.swiftlint.yml`) enforces the Swift rules above as errors, and adds: functions at
  most 60 lines, cyclomatic complexity at most 12; no force unwrap, cast or `try!`, no
  implicitly unwrapped optionals.
- Shell: 4-space indent, ShellCheck clean. Temporary files use
  `mktemp -d "${TMPDIR:-/tmp}/name.XXXXXX"`: a bare `mktemp` on macOS ignores `TMPDIR`, which
  the sandbox sets. A `// swiftlint:disable:next` or
  `# shellcheck disable=` carries its reason on the same line.
- A task is done when `mise run gate` passes, with its output shown.

## Documentation and writing

@docs/writing-style.md

- Everything Claude writes follows `docs/writing-style.md` (imported above): docs, comments,
  commit messages, pull request titles and descriptions, issues, review replies and web pages.
- `README.md` says what the project is, what it needs and how to start. `docs/` holds the
  rest, written for the people using the app and the person setting it up first, then for contributors. Claude decides what to
  document and when.
- Docs change in the same commit as the behaviour, setup, configuration, commands, API or
  architecture they describe.
- **Architecture:** the system's C4 model (Structurizr DSL) lives in loveseattv-server at
  `docs/architecture/workspace.dsl`. Once the app has structure worth drawing, its component
  views can live here in `docs/architecture/`, and they change in the same pull request as the
  code they describe.

## Dependencies: a hard rule

- **Never add, replace or major-upgrade a third-party dependency without the maintainer's
  explicit approval in the conversation**, after vetting it with `/vet-dependency`. That covers
  Swift packages, mise tools, GitHub Actions, container base images, skills, plugins and MCP servers.
- Vetting criteria: maintained (a release in the last 6 months), popular and battle-tested,
  a healthy community (several active maintainers, not one person's project), production-mature,
  and an OSI licence compatible with Apache-2.0. Prefer what the platform already provides.
- **Versions:** the newest release that has cleared the 3-day cooldown, unless there is a good
  reason and the maintainer approves it.

## Apple skills

Apple's Xcode agent skills (`swiftui-specialist`, `swiftui-whats-new-27`, `modernize-tests`,
`xctrace`) are installed into `.claude/skills/` by `mise run setup`; Apple's licence doesn't
allow redistributing them. This file wins over any skill: Swift Testing only (UI tests
excepted, as above), `os.Logger` not
`print`, no `#available` gating, and check each API's tvOS availability.

## Xcode project

- Change the `.xcodeproj` only with Xcode's own `xcrun xcodeproj` (targets, build settings,
  groups, local packages); never edit its files by hand. Targets use filesystem-synchronized
  folders, so adding or removing a source file needs no project change.
- `xcodeproj pkg add-local` and `pkg link` for this repository's own packages only. A remote
  package (`pkg add`) or a build-tool plugin (`pkg link-plugin`) is a dependency: vet it and
  wait for the maintainer's approval, as in Dependencies.
- The maintainer's signing team lives in the git-ignored `Config/Local.xcconfig`, never in the
  project (Xcode's Team pop-up writes it there). The maintainer adds capabilities in Xcode;
  Claude writes the `.entitlements` files (each edit asks) and says which capabilities they need.

## Guardrails

`.claude/settings.json` asks before `swift package` commands and edits to `Package.swift`,
entitlements, `mise.toml` and workflows, and denies edits to `Package.resolved`, hand edits
to the Xcode project (see Xcode project), lockfiles, hooks,
`.swift-format`, `.gitleaks.toml` and its own settings, `--no-verify`, `core.hooksPath`
changes, force pushes, and merging other than through the merge gate. Hooks: `merge-gate.sh`
(see Merging), `format-lint.sh` (formats and lints each
edited file), `stop-gate.sh` (lint of changed Swift), `docs-check.sh` (at a stop, a reminder to
update the docs when code changed and they didn't).

- **Sandbox:** shell commands run in Claude Code's sandbox (`sandbox` in `.claude/settings.json`).
  They can write only inside the repository, the temp folder and the mise and SwiftLint caches,
  and reach only the hosts listed there; a new host asks first. They may listen on localhost ports (`allowLocalBinding`), for test
  servers. `git push`, `fetch` and
  `pull`, `gh`, `hc`, `xcodebuild` and `xcrun` run outside it, because they need the Keychain,
  `.git/config`, a local socket or `~/Library/Developer`. Run `mise run setup` yourself: the
  sandbox blocks the `.git/config` write it makes.

## Workflow

- Each piece of work is built on its own branch and lands on `main` through a pull request.
  `main` is protected: pull requests only, the `Gate` check and CodeQL green, every review
  thread resolved, linear history, no force push or deletion. Claude merges only as in Merging.
- New behaviour: `superpowers:brainstorming`, then `superpowers:writing-plans`, then
  `superpowers:subagent-driven-development` (the `implementer` agent), test-first throughout.
  Specs and plans go in `notes/specs/` and `notes/plans/` (git-ignored, never committed).
- **Research before proposing.** Before proposing how anything should work (architecture,
  storage, security, a UX flow, product behaviour), read the Apple documentation, sample code,
  HIG pages and WWDC sessions that cover the problem, in full, and look at how well-regarded
  tvOS apps solve it. Cite them; keep Apple's guidance apart from other apps' behaviour, forum
  reports and your own inference; name any source you couldn't check. A subagent asked for a
  proposal gets this rule in its prompt, since not every agent reads this file.
- Commit as often as is useful; each commit passes `mise run gate` (the pre-commit hook lints
  the staged files).
- Once per pull request, before opening it: `/simplify`, then `/code-review high`, fixing
  each finding, then the gate and the docs (see Documentation and writing). Don't rerun them
  for commits that answer review findings.
- A milestone ends with `/code-review xhigh` and `/security-review`.
- Bugs: `superpowers:systematic-debugging`. Say something works only with the gate's output
  in hand (`superpowers:verification-before-completion`).

## Reviews converge

Reviews exist to catch real defects, and each round costs the maintainer's CodeRabbit allowance
and time. So:

- **Threat model.** Claude is a cooperative agent. The hooks and settings catch slips, and
  `main`'s ruleset plus the maintainer's auto-mode rules are the enforcement. A finding that
  needs deliberate evasion (quoting tricks, globs, substitutions, aliases, interpreters,
  encoded commands) to get past a hook is out of scope: reply saying so and resolve the thread.
- **Fix what's real, answer the rest.** Fix a finding that is a defect, test-first. Otherwise
  reply in one or two sentences with why it doesn't apply, then resolve that thread. Never
  comment `@coderabbitai approve` or `resolve`.
- **Two rounds.** After two rounds of fixes for CodeRabbit on one pull request, stop. Write the
  open findings and your view on each into a pull request comment, and ask the maintainer.
- **No arms races.** If a fix to one finding produces a new finding of the same kind, the design
  is wrong for the problem: stop and ask the maintainer rather than patching again.

## Merging

- CodeRabbit reviews every pull request (`.coderabbit.yaml`). After each push, check that it
  reviewed the head commit; if it didn't (with fewer than 10 stars a review can need a trigger),
  comment a line holding only `@coderabbitai review`. Reviews share the maintainer's hourly
  allowance: `@coderabbitai rate limit` shows what's left.
- Merge with exactly `gh pr merge <number> --squash --match-head-commit <head sha>`. The
  `merge-gate.sh` hook allows it only when, on that head commit, the Gate succeeded, no check
  failed, CodeRabbit approved that commit and no review thread is open. Never `--admin`,
  `--auto`, an alias or the API.
- **A pull request that changes the guardrails or what the Gate runs** (`.claude/`, `scripts/`,
  `.github/`, `.coderabbit.yaml`, `.gitleaks*`, `mise.*` and the tool configs and manifests)
  **is merged by the maintainer**, never by Claude. Pull requests merge only into `main`.

## Models

- The main session runs Opus 5.5 at its default effort.
- Subagents (`.claude/agents/`): `explorer` (Haiku 5.5, read-only search), `implementer`
  (Sonnet 5.5, one well-scoped plan task), `architect` (Fable 5.2, read-only: architecture
  decisions and root causes that survived two fixes), and `hig-reviewer` (Opus 5.5, read-only, every UI change).
- Raise effort when work is skipped (files unread, tests not run); move to a larger model when
  the reasoning is wrong despite full context. `max` and `ultra` only when the maintainer asks.
- Context: `/clear` between unrelated tasks; send broad searches to `explorer`.
