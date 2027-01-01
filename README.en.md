# dkbo

[繁體中文](README.md) · **English**

A development team kit for people who build with AI. You state the request; a leader (Claude Code) writes the plan, splits the work, dispatches AI workers, has the result reviewed, runs the tests and merges. It can wait for your approval at each gate, or, in the auto queue, run all the way to the merge once you say so (risky paths still stop and ask).

- **Runs locally, and can go to the cloud.** Workers are Claude Code subagents, so there is nothing extra to install. If you want to see every worker's screen, install herdr and use panes.
- **Works out of the box, and everything can be changed.** It ships with a default configuration; roles, models, test commands and risky paths are text files in `.dkbo/`.
- **It does not forget.** Every piece of memory is a small markdown file, so a leader that loses its context recovers with one command. The whole kit is one portable directory, `.dkbo/`: copy it into any git project and it works.

- Current version: `.dkbo/VERSION` (0.25.0); history in [CHANGELOG.md](CHANGELOG.md)
- Repo: https://github.com/dkbo/dkbo-team
- The repository front page shows the development branch, `beta`, which can be ahead of the release you install. For the release, read the [README on `master`](https://github.com/dkbo/dkbo-team/blob/master/README.en.md); unreleased changes are listed in [changes/](https://github.com/dkbo/dkbo-team/tree/beta/changes) (Chinese)
- Full install, update and troubleshooting manual: **[.dkbo/MANUAL.md](.dkbo/MANUAL.md)** (Traditional Chinese)

## Who it is for, and what it costs

**The short version: if a feature fits in one conversation, plain Claude Code is better value.** What dkbo charges extra for is a plan, divided work, review by someone other than the author, and the option to walk away while it carries on.

Our own comparison (2027-01-01, the dkbo release of that day, efficient profile, subagents): the same request went to dkbo and to plain Claude Code without dkbo. Both tasks change an existing project of about 50 files. Every result was checked against one list, and whatever failed was fixed until everything passed.

| Task | Setup | First pass | Items missed | Total once everything passed |
|---|---|---|---|---|
| Hard: partial returns plus 4 bugs described only by symptom (38 items) | dkbo (2 runs) | 32 min, $11.1 | 3, 4 | 48 min, $15.2 |
| | Plain, Opus medium (2 runs) | 6 min, $1.6 | 5, 5 | 9 min, $2.4 |
| | Plain, Sonnet medium (2 runs) | 4 min, $0.7 | 7, 7 | 8 min, $1.2 |
| Extreme: one shop becomes many branches, with a way back to the old version (36 items) | dkbo (1 run) | 44 min, $13.7 | 2 | 54 min, $15.6 |
| | Plain, Opus medium (2 runs) | 9 min, $2.4 | 3, 3 | 12 min, $3.1 |
| | Plain, Sonnet medium (2 runs) | 8 min, $1.2 | 5, 4 | 14 min, $1.8 |

- **Time and cost:** in total dkbo took about 5 times as long and cost about 5 times as much as plain Opus. Times and costs are averages; costs are converted at API prices.
- **Quality:** dkbo missed slightly less on the first pass, but only by an item or two, and all of them were small. With plain Sonnet, 3 of 4 runs had a mistake that had to be fixed before merging, such as a wrong return interface or a closed month's report changing. We found none of that kind with dkbo or plain Opus (dkbo's result for the extreme task was not kept, so the closed-month check could not be repeated on it).
- **Not tested:** features that take days and do not fit in one conversation, and working through many items overnight. That is what dkbo is designed for, but we have no numbers yet showing it does better there.
- **Very small sample:** two tasks, 1 or 2 runs each. Re-running dkbo on the same task moved its total from $11.9 to $18.5. Part of the list was added after looking at earlier dkbo results. Read this as an order of magnitude, not an exact ratio.

| Your situation | Suggestion |
|---|---|
| A line or two, or a feature that fits in one conversation | Use Claude Code directly; if you worry about gaps, have a second conversation review it |
| A small change, but you want a record and a second reviewer before the merge | dkbo's light route: one worker, one reviewer, no written plan |
| A feature too big for one conversation, that needs dividing up or a plan you approve first | Worth trying dkbo; expect $10 to $20 or more per task |
| A list of items you want done while you are away | Worth trying `/dkbo-auto`, starting with a few small ones |
| No automated tests, a tight quota, or changes you cannot read yourself | Do not use it yet, and do not turn on automatic merging |

**Claude Code alone is enough.** Codex, agy and herdr are optional; the full process works without them.

### Try it safely

1. **Start with a test project.** Use something disposable or a copy of the real project, with tests that run. Install it as described in "Quick start" below, then run `/dkbo-init`.
2. **Leave automatic start and merge off.** When `/dkbo-init` asks whether low-risk items may run automatically, answer no (the default). Keep a task's finish mode at `等人` (wait for me, the default), so it stops for you before merging.
3. **Work on a trial branch.** The light route merges into your current local branch without asking once the review and tests pass, so do not try it while on `main`. It does not push unless you say so.
4. **Look before you allow more.** Run one small and one medium item, check the changes with `git diff`, read the decisions it made for you in `report.md`, and look at how much quota it used.
5. **Open up step by step.** Move to a real project only when you are satisfied, with the main branch protected on GitHub (PR and green CI required). Then set `DK_GATE1_AUTO="1"`, and only after that say "做到合併" (run through to the merge). If the project handles logins, payments or deletion, list those paths in `DK_RISK_PATHS` first.

## Quick start

Prerequisites: git >= 2.17, jq >= 1.5, bash 3.2+ (the version macOS ships is enough; `flock` is a soft dependency and its absence degrades to unlocked writes), and at least one of the three AI CLIs (`claude`, `codex`, `agy`; `claude` alone is enough). Which one drives the leader is set by `DK_LEADER_KIND` (default `claude`); the rest serve as workers and second/third opinions. The target project must be a clean git repo. If you want one window per worker, also install herdr ≥ 0.9.0 and open Claude Code in one of its panes (the version is enforced by every dk-* command and by `install.sh`: older refuses to run, newer than the verified 0.9.x prints a one-off nudge to run the integration test). Without it dkbo uses subagents and needs no extra setup (see "Dispatch mode").

Paste this into a Claude Code session opened at the project root. It installs the latest official release:

```bash
git status --porcelain | grep -q . && { echo "working tree dirty, commit first"; exit 1; }
tmp=$(mktemp -d) && git clone -q --depth 1 --branch master https://github.com/dkbo/dkbo-team.git "$tmp" \
  && (cd "$tmp/.dkbo" && rm -rf tasks decisions.md PROJECT.md settings.env .sessions) \
  && cp -r "$tmp/.dkbo" ./.dkbo && rm -rf "$tmp"
.dkbo/install.sh && git add -A && git commit -m "chore: add dkbo"
.dkbo/bin/dk-whoami   # expected: leader
```

Then run `/dkbo-init`. It detects the AI CLIs, test command and dependency install on its own and asks at most three questions (test command, whether low-risk items may start and merge automatically, which branch finished work goes to). Everything else uses defaults and is listed at the end so you can change it. To install a specific version, replace `master` with a [tag](https://github.com/dkbo/dkbo-team/tags). Manual install and upgrade steps are in [.dkbo/MANUAL.md](.dkbo/MANUAL.md).

Three ways to start once it is installed:

| You want to | Say | What happens |
|---|---|---|
| Build a feature | `/dkbo-brain` plus the request | The leader gives its view first; a small change is done by one worker, reviewed by another and merged, a large one becomes a task you confirm before work starts |
| Clear many small items | "開始自動修 issue" (`/dkbo-auto`) | Items are done one by one and merged once reviewed; anything that needs you is collected and asked in one go |
| See where things stand | `.dkbo/bin/dk-resume <task>`, `.dkbo/bin/dk-queue`, `.dkbo/bin/dk-pending` | Progress of one task, where the queue is, and what is waiting for your answer |

All skills:

| Skill | What it is for |
|---|---|
| `/dkbo-brain`, `/dkbo-plan`, `/dkbo-run` | One product: advice and chores / planning / execution |
| `/dkbo-auto` | One product's auto queue |
| `/dkbo-boss` | (Experimental) the cross-product manager: progress, dispatch, answer all pending items at once |
| `/dkbo-verify` | Live check of dkbo itself: fresh install in a throwaway project, one small task with real AI workers (uses quota) |
| `/dkbo-init`, `/dkbo-add-role` | Initialise a project, add a role |

## Why

Once a feature no longer fits in one conversation, a single agent tends to hit three walls: it forgets things once its context fills up, it confirms its own mistakes without a second opinion, and it steps on files that belong to someone else. dkbo answers with three mechanisms:

- **Memory lives on disk.** Everything about a task (brief, process log, each worker's state and report, the message log) is a file. For a claude leader started by `dk-leader`, just type `/clear`: it restores its own progress and carries on (in any other session, invoke `/dkbo-run` afterwards; its first step is `dk-resume`). Once the conversation reaches `DK_CTX_WARN` tokens (`"0"` or no key means no reminder) you are told it is a good time to clear. A dead worker is re-spawned with `--resume`.
- **A multi-model review gate on every wave.** When a wave's implementation is done the leader dispatches one to three read-only reviewers, optionally of different kinds. `dk-wave-close` refuses until a verdict is recorded, every dev report has a filled test section, the project's test command passes, and the real diff stays inside the wave's declared ownership.
- **File ownership.** Each member's writable globs are declared in the brief and may not overlap. `dk-brief-check` blocks overlaps up front; afterwards `dk-wave-close` compares the worktree's **real git diff** (uncommitted and untracked work included) against those globs and refuses to close a wave that changed a file no member of it owns.

## How it works

```
you ──chat──▶ leader (Claude Code)
                │  dk-task-new / dk-leader --run / dk-spawn / dk-review / dk-wave-close / dk-task-close
                ▼
        workers (subagents, or one herdr pane each; all inside the task worktree)
        backend · frontend · qa · reviewer-a(claude) · reviewer-b(codex) …
                │  dk-msg: [DONE] [BUG] [FIXED] [QUESTION] [ESCALATE] …
                ▼
        .dkbo/tasks/<date-short>/  brief.md · process.md · state/ · messages.log · report.md
```

**Life of a task** (shown for panes; subagents follow the same process without tabs or panes, and the same session carries on)

1. You invoke `/dkbo-plan` and tell it: "open task login, display name 'User login', requirements are…".
2. The leader first picks a process level (small / medium / large, with a one-line reason; you can change it): a small change opens no task and goes straight to a chore (code changes take the light route by default), and a large one starts with up to 5 questions to you. It then writes `brief.md`: goal, acceptance criteria (each with how to check it), file ownership, shared contracts, and a wave table with one row per member tagged S/M/L (workload only; it does not pick the model). It runs `dk-brief-check` and only then moves on to review. Next `dk-brief-review` dispatches 2 to 3 reviewers (of different kinds if you have other AI CLIs installed) to read the raw request and the brief; after each revision the leader asks the same reviewers to look again (`--recheck`; in round 2 they only re-check what changed). A first round with zero must-fix items passes; with must-fix items, a medium task can close out after fixing them and a large one needs at least 2 rounds (closing out means answering every item; a task the leader relabels from large to medium mid-review still needs 2 rounds; a queued task still needs zero, even after it is removed from the queue), at most 4 rounds and at the cap you decide. Only then does the leader hand you the raw request, the brief, a summary of the ruling, the level, and any fixes that were not re-reviewed, to confirm. This is **gate 1**.
3. You invoke `/dkbo-run`: only then does `dk-leader <short> --run` "materialize" the task — one worktree per repo in `DK_REPOS` (a multi-repo project; see [.dkbo/MANUAL.md](.dkbo/MANUAL.md), Traditional Chinese), a new tab (labeled `<product>・<task>・<status>`, see "Titles and Remote Control") opened in the workspace you invoke `/dkbo-run` from (`HERDR_WORKSPACE_ID`; falls back to `.task.env`'s `DK_WORKSPACE` when empty, and rewrites it when the two differ), and a handoff to an execution leader in its root pane, freeing your session for the next task. Each wave: `dk-wave-open` writes a per-member slice of the brief, `dk-spawn` opens a pane and sends the first prompt. Workers may only edit files they own (in a multi-repo project, ownership and `touched` carry a `<name>:` prefix). When done they write their state and report and send `dk-msg leader "[DONE] …"`.
4. After a dev is done the leader runs `dk-review-pack` to build the diff pack and `dk-review` to dispatch reviewers; reviewers and qa run in parallel. Important findings go back to the dev as a BUG. The same worker keeps fixing its own findings; a bug that survives two rounds goes to someone else. Full test suite: with `DK_PR_BASE` set it is left to the CI of the pull request (if that CI does not run the full suite, treat it as unset); otherwise the leader runs it once after the whole-branch review and before merging.
5. Any A-or-B choice, any edit outside one's ownership, any tight context: the worker sends `[ESCALATE]`. If the brief settles it the leader replies `[DECISION]` and records a ruling; if it does not, the leader still rules on its own (recorded as `ruling: [自主] …`). **Once `/dkbo-run` starts it never stops to ask you**, so a task keeps running while you sleep; problems that stay unfixed are parked or worked around with the smallest change by a circuit breaker instead of stalling the task.
6. Once qa is done and the review has a verdict, `dk-wave-close` applies four gates — the verdict line, every dev's `## 測試` section, `DK_TEST_CMD`, and an ownership check against the worktree's real diff — then closes the panes and commits the wave inside the worktree (`-m` sets the message).
7. After the last wave the leader runs a whole-branch review, then writes `report.md` for you to sign off; its "自主裁定（待你複核）" section lists every decision made on your behalf mid-run, and qa's screenshots cover visual changes. This is **gate 3**. `dk-task-close` merges into the main branch, removes the worktree, and marks the task done in INDEX. At gate 1 you also pick how the task is closed (`等人` = wait for you, the default; `自動合併` = auto-merge; `自動合併並關 tab` = auto-merge and close the tab): with an automatic choice the leader runs `dk-task-close --auto` after writing the report, which merges only if all ten conditions hold and otherwise falls back to gate 3 with the reason (see "結案方式" in `.dkbo/MANUAL.md`).

**Chores.** Small jobs outside any task ("translate the README", "fix that login page bug first") go through `dk-chore`, which dispatches one worker. With `--code` the worker gets its own worktree branch; `dk-chore-close` runs the full test suite first and merges only when it is green. Chore workers report with `dk-msg leader`, which logs the message at once and wakes the leader when it is idle, so nothing is lost while the leader is mid-turn.

**The light route.** A small code change takes the light route by default: `dk-chore … --light --files "<files you expect to change>"`. One worker does it, one reviewer checks it, with no brief and no waves. It merges only with zero must-fix findings and green tests; findings go back to the same worker and the same reviewer looks again. Touching `DK_RISK_PATHS` blocks it, and the change goes through `/dkbo-plan` instead. Details are in [.dkbo/MANUAL.md](.dkbo/MANUAL.md) (in Chinese).

**Layout (panes).** The leader owns the left column of tab 1; workers fill a 2×2 or 3×2 grid on the right. From the fifth worker a new tab is opened automatically, and closed panes trigger a re-balance. Set `DK_LAYOUT="tabs"` in `settings.env` to skip splitting altogether: every worker (pm, chores and the planning leader included) gets its own tab, which closes with its pane.

## Dispatch mode: panes or subagents

The leader can dispatch workers in two ways, fixed once a task is opened. The process is the same (brief, gates, review, the four wave-close gates, close-out).

- **panes** (default inside herdr): each worker gets its own herdr pane.
- **subagents** (default outside herdr): the leader dispatches workers and reviewers with Claude Code's Agent tool. herdr is not needed at all.

How to choose: with Claude only and no need to watch the workers, use subagents; to mix in `codex` or `agy`, or to keep an eye on each worker, use panes. In our own benchmark (one small, medium, large and very hard task, each run once with three model setups) subagents took about a third less time and money in total; panes have since had a mutual-waiting problem fixed and have not been re-measured.

Settings: `DK_WORKERS` in `settings.env` is the project default: `"auto"` (new installs; panes inside herdr, subagents otherwise), `"panes"` or `"subagents"` (no key means `panes`); a flag overrides it for one task.

```bash
.dkbo/bin/dk-task-new pay "Payments" --workers subagents   # this task uses subagents
.dkbo/bin/dk-task-new pay "Payments" --workers panes       # this task uses panes
```

| Topic | panes | subagents |
|---|---|---|
| herdr | required | not needed |
| AI CLI | `claude`, `codex`, `agy` | `claude` only |
| Where workers run | their own panes, screens visible | background subagents inside the leader's session |
| Handoff | a task tab with an execution leader | the same session carries on |
| Worker messages | directly to each other | to the leader only, which relays |
| Waking the leader | once when every dev is done | once per finished worker |
| Watcher | notifies on timeout, approval stall, quota | none |
| New session | `dk-resume` and carry on | workers must be re-dispatched |

Limits of subagent mode:
- Claude only, Claude Code 2.1.292 or newer. A role whose kind is not claude is refused.
- The folder must be trusted, otherwise the guard does not run, and a subagent can then run commands that only you or the leader may run (push, authorization, close-out).
- There is no watcher: no automatic notice for a timeout, an approval stall or exhausted quota, no automatic breaker, and no automatic switch kind. The leader only gets a reminder on stderr, when it runs a `dk-*` command (normally not `dk-process`), naming who has run past the limit.
- Workers cannot message each other directly.
- After a new session or `/clear`, run `dk-resume <name>`, then re-dispatch with `--resume`.
- Every finished worker wakes the leader.
- The BOSS layer and chores always use panes, except light-route chores (`dk-chore --light`), which work in both modes. The auto queue uses panes inside herdr; outside it, the current conversation works through the items one by one with subagents.
- Model records hold the requested value; `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` and `CLAUDE_CODE_EFFORT_LEVEL` override it.
- Without herdr there is no progress restore after `/clear` and no reminder that the conversation is too long.

Details, dispatch steps and the verified versions are in [.dkbo/SUBAGENTS.md](.dkbo/SUBAGENTS.md) (in Chinese).

## Roles and kinds

Role files live in `.dkbo/roles/<role>.md`. The frontmatter declares the kind; the body is the job description and the definition of done. `/dkbo-add-role` adds a new one.

Models come in two presets, switched with `DK_PROFILE` in `.dkbo/settings.env`:

| Preset | Leader and planning | Implementation | Review |
|---|---|---|---|
| `efficient` (default) | Opus medium | Sonnet medium | Opus medium |
| `economy` | Sonnet medium | Sonnet medium | Sonnet medium |

In subagent mode the leader is the session you opened, which this setting cannot reach; pick its model with `/model`. The table covers claude only. A role file with its own `tiers:` wins, and `--model` / `--effort` override a single dispatch.

| Role | In one line |
|---|---|
| pm | Turns requirements into verifiable acceptance criteria; writes no code |
| frontend / backend | UI / API and data layer; edits only owned files |
| qa | Verifies against the acceptance criteria and files BUGs; never fixes |
| it | Environment, dependencies, CI, merge-conflict repair |
| reviewer | Read-only review of the diff pack (spec compliance / Important / Minor); never edits |

A kind maps an AI CLI to its flags, in `.dkbo/kinds/`: `claude` (opus / sonnet), `codex` (gpt-5.5), `agy` (gemini). Reviewers can be given a different kind from the implementers to get a genuine second opinion.

## Product folders (one product, several repos)

`dk-ws` keeps every product in a fixed place (root `DK_WS`, default `$HOME/ws`):

```
~/ws/<product>/          main repo (a small git repo): .dkbo/, README.md, .gitignore
~/ws/<product>/<repo>/   independent repos (front end, back end, related services), ignored by the main repo
```

`dk-ws init shop` creates the product and `dk-ws add shop <source> --name web` puts a repo into it. A task spanning repos can use auto-merge too: everything is merged together only after every pre-check passes and every test is green (main repo last); a failure part-way stops and asks you, with no automatic rollback. Moving an existing folder, upgrading dkbo and creating the remote record repo each need your own sentence, and `dk-ws` does not delete your files (the only exception is the `CLAUDE.md` described below). Details (in Chinese): [.dkbo/MANUAL.md](.dkbo/MANUAL.md).

The product folder of a multi-repo product (`DK_REPOS` not empty) uses only `AGENTS.md` and gets no `CLAUDE.md`: when Claude Code sees a `CLAUDE.md`, `.claude/CLAUDE.md` or `CLAUDE.local.md` in the current folder or above it, it does not read `AGENTS.md` by default. When `dk-ws upgrade` updates an existing product, a `CLAUDE.md` holding only `@AGENTS.md` is removed; one with anything else is left alone and you are told. Single-repo projects are unchanged.

- Reading `AGENTS.md` directly needs Claude Code 2.1.277 or later, so upgrade anything older. Before 2.1.281 some setups (such as Bedrock, or telemetry turned off) still do not read it.
- When a repo underneath ships one of those files, a session opened there does not read the product-level `AGENTS.md` by default. dkbo workers still get dkbo's own rule files, which their first prompt names, but they do not see the rules you wrote in the product-level `AGENTS.md` either.
- To read both layers, or when a `CLAUDE.md` cannot be removed, put this in `~/.claude/settings.json` (project-level settings are ignored; before 2.1.285 the plugin id is `agents-md@builtin`): `{"pluginConfigs":{"cc-plugin-agents-md@builtin":{"options":{"instructionFiles":"claude-md-and-agents-md"}}}}`
- A name in `DK_REPOS` cannot contain `-` but a folder name can, for example `web_admin=web-admin`. Add such a repo by hand to `DK_REPOS` and `.gitignore` (`/web-admin/`), and set `DK_TEST_CMD_web_admin`.

## BOSS layer (experimental, several products at once)

**Experimental and frozen.** Only useful when you run several products at once; for many items in one project use `/dkbo-auto`.

Say "開 BOSS" (start the BOSS): one long-lived claude session sees every product under `ws`. You only tell it "do X"; it splits the work into items, reports them back, and dispatches them in order to each product, with one task running on the whole machine at a time (`BOSS_MAX`). It pings you only when you have to decide, something stops, or everything is finished.

From zero to the first order (inside herdr, **run from the dkbo source repository** — the BOSS uses that copy, so updating it is how the BOSS gets new versions):

1. `dk-ws init shop`, `dk-ws add shop <git source> --name web`, then run `/dkbo-init` once inside the product.
2. `dk-boss start`: opens the `BOSS` tab. If the first run stops on a folder-trust or Remote Control confirmation, accept it in that pane and run the command again.
3. `dk-boss enroll shop "<your own words>"`: nothing is dispatched to a product before this (it turns on that product's automatic gate 1).
4. Go to the `BOSS` tab and say what you want.

With `BOSS_RC="1"` (default, set in `~/ws/.boss/boss.env`) the BOSS starts Remote Control, so the conversation is stored on Anthropic's servers. It has not been run on a real herdr yet. Details (in Chinese): [.dkbo/MANUAL.md](.dkbo/MANUAL.md).

## Auto queue

Say "開始自動修 issue" (start fixing issues automatically) or run `/dkbo-auto`: the leader collects BACKLOG rows, GitHub issues or your own list, queues the ones with a clear cause and a small scope into `dk-queue`, and starts the next only after the previous one merged. Anything that needs you piles up in `dk-pending`, so you answer it all at once. Whether gate 1 passes on its own for low-risk tasks is set in `settings.env` by `DK_GATE1_AUTO` (default `"0"`, off) and `DK_GATE1_HOLD` (globs that always wait for you). Say 「做到合併」 (take it all the way to merge) when you start, and large multi-wave tasks also begin on their own once the plan passes review; risky paths still stop (a scope written as a whole folder is checked against the files already in it). Details (in Chinese): [.dkbo/MANUAL.md](.dkbo/MANUAL.md).

## Push and CI

After a task is merged, you say in your own words that it should be pushed, and the leader runs `dk-ship push "<your words>"`: it pushes the main branch only (a multi-repo project is pushed as a whole, and nothing is pushed if any repo fails its checks), then waits for GitHub CI in the background (zero tokens). A red run adds an item to `dk-pending` asking whether to open a fix task. To check a result yourself, run `dk-ship ci [<sha>]`.

`gh` and `curl` are both optional. A logged-in `gh` is used when there is one. Without `gh` you can still push, and CI of a public repo is read with `curl`; CI of a private repo cannot be read. Unauthenticated queries are limited to 60 requests per hour; when rate limited, dkbo backs off and does not report CI as red. Exit codes: 0 success / all green, 1 execution failed, 2 usage, permission or precondition, 3 red or condition not met, 4 unknown (`exit 4` means neither green nor red). Details (in Chinese): [.dkbo/MANUAL.md](.dkbo/MANUAL.md).

When a long-lived branch only accepts pull requests (say `beta`), set `DK_PR_BASE="beta"` in `settings.env`; tasks keep merging into your own working branch. `dk-ship deliver "<your words>"` opens a PR from the working branch into that base branch, merges it once CI is green, and pulls the result back (`dk-ship sync` only pulls). Run `dk-ship auto-deliver on "<your words>"` once and every closed task is delivered automatically. This needs a logged-in `gh` (`gh auth login`). Everything that becomes public is checked first: list private words in `DK_PRIVATE_WORDS` in `settings.local.env`, and release a false positive with `--allow <short sha>`. Details, including what to do when delivery stops, are in the "PR 交付" section of [.dkbo/MANUAL.md](.dkbo/MANUAL.md).

## Titles and Remote Control

The task tab shows `<product>・<task>・<status>` and follows the task as it progresses. The status words are written in Chinese: 計畫中 (planning), 準備中 (preparing), 波N (wave N), 波N審查 (wave N in review), 收尾 (wrapping up), 等你決定 (waiting for you), 已完成 (done), 已放棄 (abandoned). A tab you renamed by hand is never overwritten. `dk-title` shows the current titles, `dk-title set` renames the task, `dk-title auto` goes back to automatic. The product name is `DK_PRODUCT` in `settings.env` (empty means the folder name).

With `DK_RC="1"` the execution leader's claude starts Remote Control, so `<product>・<task>` shows up on your phone (requires a claude.ai login). **While it is on, the conversation is stored on Anthropic's servers.** Set `DK_RC="0"` to turn it off for one product, or use Claude Code's `disableRemoteControl` setting for the whole machine. An existing project without the key stays off after upgrading. The first time on each machine, run `/rc` by hand and accept the confirmation, otherwise the leader hangs on that dialog at start. Details are in the 「取名與遠端控制」 section of [.dkbo/MANUAL.md](.dkbo/MANUAL.md).

## Running in the cloud (optional)

Work continues with your computer off: `.dkbo/bin/dk-cloud "<request>"` sends one job to a Claude Code cloud session, Claude Projects manages many from one place, and scheduled tasks run every night or when an issue is labelled. Local use is unaffected. See [.dkbo/CLOUD.md](.dkbo/CLOUD.md) (in Chinese).

## Commands

All live in `.dkbo/bin/` and wrap herdr in panes mode (subagent mode never calls herdr). Only the leader uses them; workers use `dk-msg` and nothing else.

| Command | What it does |
|---|---|
| `dk-whoami` | Is this pane the leader or a worker |
| `dk-detect` | Detection used by `/dkbo-init`: AI CLIs, test command, dependency install; read-only |
| `dk-task-new` / `dk-brief-check` | Create the task directory only (no worktree — `/dkbo-run` materializes it at handoff); `--workers panes\|subagents` picks the dispatch mode; mechanical brief check, including an ownership-overlap comparison against running and planned tasks (WARN/INFO only, never blocks; hotspots come from `DK_HOTSPOTS`) |
| `dk-brief-review` | Before work starts, dispatch 1 to 3 reviewers to review the brief and the raw request (an AI gate, the second one before gate 1); `--recheck` asks the same batch to look again; `--model` / `--effort` pick the reviewer model |
| `dk-wave-open N` / `dk-spawn <role>` | Open a wave and write member slices (`--refresh` re-derives every member's slice for wave N from the current brief and resets the wave timeout); open a worker pane and prompt it |
| `dk-kind [status]` / `dk-kind up <k>` / `dk-kind down <k> [--until YYYY-MM-DDTHH:MM] [--note <text>]` | List tripped kinds and their recovery time (this project's, plus account-level ones recorded by other projects on this machine); clear the breaker for one kind; record by hand a quota exhaustion confirmed elsewhere (without `--until` it guesses now + 5 hours) |
| `dk-msg <target> "[TYPE] body"` | Wait until the target is idle, deliver, log to messages.log; messages to the leader are logged first, then wait |
| `dk-review-pack N` / `dk-review` | Build the diff pack; dispatch one to three reviewers, count chosen by `dk-tier`; `--model` / `--effort` override |
| `dk-tier [N]` | Grade a diff small / medium / heavy from its code lines and risk categories; `--raise heavy "<reason>"` moves it up |
| `dk-wave-close` | Four gates, then close panes and commit the wave inside the worktree |
| `dk-known-red add` / `list` / `report` | Register tests that were already red when the task started (confirmed by running them at the base commit). Wave close and main-sync let only those through, never report it as a full pass, and `--auto` waits for you. bats only, single repo |
| `dk-process` / `dk-resume` | Append an event; print the recovery pack (brief, current wave, rulings, unread messages, plus how long the task and the current wave have been running and how long each worker has been waiting) |
| `dk-timeline` | Read-only: compute the whole timeline from process.md (task, planning, each wave's dev and review, close-out), plus a second table of where the time went (planning, coding, review and fixes, tests and wave close, total; `—` when the log lacks a timestamp); `dk-task-close` appends it to report.md |
| `dk-metrics [<task>]`, `dk-metrics --all [<dkbo dir>…]` | Read-only task statistics (zero tokens): interruptions (approval stalls, quota, timeouts, undelivered messages, guard denials…), plan-review and wave-review rounds, finish mode and auto-merge rate, per-phase durations, and each seat (one dev member in one wave) with its model and first-pass result; `--all` prints a cross-task table, totals and the first-pass rate per kind/tier/model, and can take other projects' `.dkbo/` directories |
| `dk-status --json [<task>]` | Read-only: print the task memory as JSON for the dashboard (no task: a summary of every task; with a task: that task's detail; never calls herdr, writes no file); schema in `.dkbo/status-schema.md` |
| `dk-task-close` | Merge into the main branch, remove the worktree, mark INDEX done; the task tab is not closed automatically (the last line prints `herdr tab close <id>`; close it yourself after reading the report); `--auto` is run by the leader only when gate 1 chose auto-merge and exits 6 when it declines; `自動合併並關 tab` closes the tab a few seconds later; closing is a merge queue: it holds `merge.lock`, merges new main-branch changes into the task branch first and re-runs the tests, and only merges once they are green (conflict exits 3, red tests after the sync exit 7, `--no-sync` skips it) |
| `dk-chore` / `dk-chore-close` | Dispatch and finish a chore; a `--code` one merges only after tests pass, `--skip-tests "<reason>"` skips them; one that touches a risk category is not merged unless you say so (`--allow-risk`); in a multi-repo project pick the repo with `--repo <name>`; `--light` is the light route (adds one reviewer), followed by `--review` and `--fix` |
| `dk-queue` | Auto queue: `add` a request file, `start "<your own words>"` launches a background runner (zero tokens) that opens tasks one at a time, starts the next only after the previous one merged, and stops on a declined or failed one; outside herdr there is no runner and the current conversation asks `next` for each item; `remove`, `resume`, `stop` |
| `dk-pending` | Pending decisions: everything that needs a human, in one numbered list; `answer "1A 3B"` for choices, authorization only takes your own sentence (`grant`), `drop` to refuse or withdraw |
| `dk-cloud "<request>"` | Send one job to a Claude Code cloud session; by default it stops at an open PR, `--auto "<your own words>"` lets it merge once CI is green, `--dry-run` only prints what would be sent (see "Running in the cloud") |
| `dk-ship` | After the merge: `push "<your own words>"` pushes the main branch and waits for CI in the background (a multi-repo project is pushed as a whole; `ci` and `fix-request` take `<name>:<sha>`); `ci [<sha>] [--watch]` queries CI (exit 0 green, 3 red, 4 unknown); `fix-request [<sha>]` writes a request file for a CI fix; with no argument it shows recent pushes and deliveries. With `DK_PR_BASE` set, `push` is replaced by `dk-ship deliver ["<your own words>"] [--allow <short sha>]`, plus `dk-ship sync` and `auto-deliver [on "<your own words>"｜off]` |
| `dk-ws` | Product folders `~/ws/<product>/<repo>`: `init` creates a product, `add <product> <source>` puts a repo in it, no argument lists them all, `check` reports problems, `upgrade "<your words>"` updates dkbo, `remote <product> "<your words>"` creates a private record repo (needs `gh`) |
| `dk-boss` | BOSS layer: `start` / `stop` / `resume`, `status`, `pending`, `answer`, `grant`, `drop`, `order` + `add` + `go`, `next`, `remove`, `enroll` / `unenroll`, `run`, `upgrade` (see "BOSS layer") |
| `dk-verify` | Live check of dkbo: `setup`, `start "<your words>"`, `wait`, `check`, `clean` (see `/dkbo-verify`) |
| `dk-chore-tidy` | File chore notes under their date folder, archive `messages.log` (only when no chore is running) |
| `dk-watch` | Background watcher: pushes `[BLOCKED]` when a worker is stuck on an approval, `[TIMEOUT]` when a reviewer overruns, and trips the breaker for that kind (a reviewer still working only gets a reminder, no breaker); dev / qa idle too long without delivering also get a `[TIMEOUT]` (no breaker). `--ensure` restarts it idempotently (dk-spawn, dk-wave-open and dk-resume all call it); `--chores` watches the chore side; the task watcher also refreshes the tab title on each pass |
| `dk-leader` / `dk-version` | Start a second leader (kind from `DK_LEADER_KIND`, model from `DK_PROFILE`); `--run` materializes the task (worktrees per `DK_REPOS`, a task tab in the workspace you invoke `/dkbo-run` from) and hands off to the execution leader in that tab's root pane (a subagent task opens no tab; the same session carries on); print the version |
| `dk-title` | `dk-title [<short>]` shows the task's tab and session titles and whether the tab was renamed by hand; `set [<short>] "<name>"` renames the task and updates the tab at once; `auto [<short>]` goes back to the automatic name |

## Layout of the repo

```
.dkbo/
  ENTRY.md            the only entry point: dk-whoami identifies you; the leader must invoke a skill to start
  LEADER.md           shared leader rules (hard boundaries, settings.env, ruling format)
  skills/             init, add-role, auto (the auto queue), boss (the BOSS layer), verify (live check), plus the brain / plan / run stage rules (install.sh symlinks them into .claude/skills and .agents/skills)
  SUBAGENTS.md        subagent mode (dispatch without herdr)
  PROTOCOL.md         messaging protocol: types, escalation rules, stop conditions, state / report formats
  PROJECT.md          project facts, ≤40 lines, pre-filled by init
  settings.env        DK_LEADER_KIND, DK_TEST_CMD, DK_SETUP_CMD, DK_REPOS, DK_REVIEW_KINDS, DK_REVIEW_MIN, DK_PROFILE, DK_REVIEW_TIMEOUT_MIN, DK_TAB1_SLOTS, DK_LAYOUT, DK_WAVE_TIMEOUT_MIN, DK_GUARD_DENY_RE, DK_HOTSPOTS, DK_GATE1_AUTO, DK_GATE1_HOLD, DK_RISK_PATHS, DK_PRODUCT, DK_RC, DK_CTX_WARN, DK_PR_BASE, DK_WORKERS
  settings.local.env  optional per-host overrides, not committed (sample in templates/); DK_PRIVATE_WORDS belongs only here
  roles/  kinds/      role files; flag mappings per AI CLI
  hooks/              worker guard (PreToolUse hook, claude workers only) and the licence of the work it is adapted from
  bin/  lib/          dk-* scripts and shared functions
  templates/          brief, slice, state, report and chore templates
  tasks/<date-short>/ all memory for one task
  tasks/INDEX.md  tasks/BACKLOG.md  decisions.md   cross-task memory
tests/                unit (bats, fake herdr), integration (real herdr), smoke (real agents), e2e RUNBOOK
changes/              CHANGELOG fragments: one `changes/<task-folder>.md` per task, see `changes/README.md`
tools/                this repo's own tooling (not shipped inside `.dkbo/`), e.g. `tools/changelog-release`
example/              minimal Node project used by the e2e RUNBOOK
```

## Development and testing

```bash
tests/run.sh                          # full unit suite; clones bats-core into tests/lib on first run; uses the fake herdr in tests/stub
tests/run.sh --jobs "$(nproc)"        # full suite, several test files at once (much faster); prints a summary and fails if even one test is missing
tests/run.sh --changed origin/beta    # trimmed: quick checks plus tests related to your changes (uncommitted and untracked included)
tests/integration/herdr-real.sh       # verifies the JSON shapes the stub assumes against a real herdr 0.9.0; zero tokens
tests/smoke/kind-smoke.sh             # verifies each kind's flags and prompt behaviour against real AI CLIs
shellcheck .dkbo/bin/* .dkbo/lib/*.sh .dkbo/install.sh .dkbo/kinds/*.sh .dkbo/hooks/dk-guard .dkbo/hooks/dk-session tools/changelog-release tools/release tools/pr-policy tools/ci-dedupe tests/run.sh   # target: zero warnings
```

This repo's `DK_TEST_CMD` is `tests/run.sh --changed origin/beta --jobs 4`: closing a wave or a task locally runs only the trimmed set; CI runs the full suite (on every PR, including those into `beta`, and on the way to a release); this repo sets `DK_PR_BASE`, so the leader does not run it locally (`tests/run.sh --jobs 4` if you want to). The trade-off is that a local green only covers tests related to your changes, so a miss shows up at the PR; run `tests/run.sh --jobs "$(nproc)"` for the full suite locally. CI splits it into 8 shards balanced by the seconds in `tests/durations.tsv`; refresh them with `tests/run.sh --jobs "$(nproc)" --record` and commit (files not in the table are estimated from their test count, never skipped).

`tests/e2e/RUNBOOK.md` walks a full task by hand with `example/` as the target project. Every script change starts with a failing bats test.

New CHANGELOG entries go into `changes/<task-folder>.md` (one fragment per task; nothing is added to `## Unreleased` any more) and `tools/changelog-release <version> --tests <N>` merges them into one version section at release time; documentation tests live in `25_docs_<task-short>.bats` and read their own entries through `changes_text`.

CI is [`.github/workflows/ci.yml`](.github/workflows/ci.yml). shellcheck runs on every push and pull request. The full unit test suite runs on every pull request (including those into `beta`) and for `release/*`, `hotfix/*`, `master` and `v*` tags; `master` and pull requests into `master` skip it when the same content already passed on the branch (for pull requests, a branch run still in progress also counts). Run the workflow manually to test a development branch. Version-string consistency is one of the bats tests and is also checked before each beta. Pushing a `v*` tag additionally checks that the tag matches `.dkbo/VERSION` and that CHANGELOG.md has an entry for it.

## Documents

- [.dkbo/MANUAL.md](.dkbo/MANUAL.md): install, verify, daily use, upgrade, troubleshooting (Traditional Chinese)
- [.dkbo/SUBAGENTS.md](.dkbo/SUBAGENTS.md): subagent mode (Chinese)
- [.dkbo/CLOUD.md](.dkbo/CLOUD.md): using dkbo in the cloud, optional (Chinese)
- [.dkbo/LEADER.md](.dkbo/LEADER.md) and [.dkbo/skills/{brain,plan,run,auto,boss}/SKILL.md](.dkbo/skills), [.dkbo/PROTOCOL.md](.dkbo/PROTOCOL.md): the rules the leader and workers actually follow
- Design documents are not version-controlled (`docs/` is gitignored): settled conclusions go into `.dkbo/decisions.md`, and work still to be done becomes a task's `plan.md`.
