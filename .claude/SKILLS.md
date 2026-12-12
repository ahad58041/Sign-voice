# Project skills registry

Installed 5 Dec 2026 at project level in `.claude/skills/` (vendored copies,
pinned to the commits below, reviewed before install). Claude Code loads them
automatically in this folder. Licences are in `.claude/vendor-licenses/`.
How Claude should use them is in `CLAUDE.md` section 11.

Why vendored copies instead of `/plugin install`: the files are reviewed and
pinned, they work offline, they live in git with the project, and only the
skills that fit this project are present (no conflicting or irrelevant ones).

## Sources

| Source | Commit | Licence | Installed skills |
|---|---|---|---|
| flutter/agent-plugins (official Dart and Flutter team) | ff6d472 (18 Nov 2026) | BSD-3-Clause | dart-add-unit-test, dart-collect-coverage, dart-fix-runtime-errors, dart-resolve-package-conflicts, dart-run-static-analysis, dart-use-pattern-matching, dart-write-documentation, flutter-add-integration-test, flutter-add-widget-preview, flutter-add-widget-test, flutter-apply-architecture-best-practices, flutter-build-responsive-layout, flutter-fix-layout-issues, flutter-implement-json-serialization |
| flutter/agent-plugins MCP server | Dart SDK 3.13 `dart mcp-server` | BSD-3-Clause | `.mcp.json` entry `dart` (analyze, format, tests, hot reload, widget inspector, runtime errors) |
| thienqo/flutter-skills | a696db8 (5 Dec 2026) | BSD-3-Clause | flutter-performance, flutter-media, flutter-accessibility, flutter-device-testing, flutter-persistence, flutter-platform-integration, dart-concurrency |
| obra/superpowers v7.0.2 | 22f0b46 (3 Nov 2026) | MIT | test-driven-development, systematic-debugging, verification-before-completion, requesting-code-review, receiving-code-review |
| sickn33/agentic-awesome-skills | 87b76a6 (5 Dec 2026) | MIT | ml-engineer |
| anthropics/skills | c82f95b (4 Dec 2026) | Apache-2.0 (file in the skill folder) | frontend-design |
| pbakaus/impeccable (124k stars) | 446a8aa (9 Dec 2026) | Apache-2.0 (`vendor-licenses/impeccable-LICENSE`) | impeccable (`SKILL.md` and `reference/` only; added 9 Dec 2026 for the UI review) |
| nextlevelbuilder/ui-ux-pro-max-skill | plugin v2.11.0 (user scope, installed Aug 2026) | MIT | ui-ux-pro-max (already installed globally, not duplicated here) |

## Left out on purpose

| Skill | Source | Reason |
|---|---|---|
| flutter-use-http-package | flutter/agent-plugins | The app is offline with no INTERNET permission |
| flutter-setup-declarative-routing | flutter/agent-plugins | Adds `go_router`; the plan uses Navigator without a routing package |
| dart-generate-test-mocks | flutter/agent-plugins | Adds `mockito` and `build_runner` (code generation); the plan uses hand-written fakes |
| flutter-setup-localization | flutter/agent-plugins | Adds `intl`; Urdu is only a Could item. Add it if that item starts |
| dart-migrate-to-checks-package | flutter/agent-plugins | Adds a test package the project does not need |
| dart-build-cli-app, dart-setup-ffi-assets, dart-use-ffigen, dart-use-doc-examples, dart-use-path-package, dart-use-primary-constructors | flutter/agent-plugins | Not relevant to this app (no CLI, no FFI, no package docs) or style churn only |
| using-superpowers | obra/superpowers | Session bootstrap that forces skill checks on every message; routing is in CLAUDE.md section 11 instead |
| brainstorming, writing-plans, executing-plans, subagent-driven-development, using-git-worktrees, finishing-a-development-branch, dispatching-parallel-agents | obra/superpowers | Their workflow commits after every task, creates worktrees and branches, and writes plans to `docs/superpowers/`. This project commits only when the user asks and its plan is `implementation.md`. The brainstorming companion also loads a logo from the maintainer's site (telemetry) |
| writing-skills, diagnosing-superpowers | obra/superpowers | For authoring skills and diagnosing the plugin itself |
| The other 34 thienqo skills | thienqo/flutter-skills | Not requested; several overlap the official Flutter skills |

| impeccable `scripts/` (launcher, browser bundles, font index) | pbakaus/impeccable | The launcher downloads a binary on first run and its tools target web pages. The skill's own fallback ("launcher unavailable") reads the playbooks in `reference/` directly, which is how it is used here; Android screenshots come from `adb` as `reference/android.md` says |

## Reviewed scripts

Only three runnable files came with the installed skills. None makes network
calls. They run only when Claude chooses to use them for a task.

- `flutter-device-testing/scripts/run_lifecycle_matrix.py`: replays deep-link
  or notification scenarios through `adb`/`flutter`. Has a dry-run mode. Not
  needed by this app (no deep links or notifications).
- `systematic-debugging/find-polluter.sh`: bisects which test leaves files
  behind (written for `npm test`; adapt to `flutter test` if used).
- `systematic-debugging/condition-based-waiting-example.ts`: a code example,
  not executed.

## Updating

Fetch the repository at a newer commit, compare the skill folder with the
copy here (`git diff --no-index`), review any new scripts, copy it over and
update the commit in the table above. For UI/UX Pro Max use `/plugin` in
Claude Code (2.15.0 is available upstream).
