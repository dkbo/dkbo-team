# dkbo

[繁體中文](README.md) · **English**

A multi-model AI development team packaged as one portable directory, `.dkbo/`, built on top of herdr. One leader (Claude Code) sits in the main pane, reads the request, writes the brief, splits the work into waves, dispatches, and rules on escalations. Workers (`claude`, `codex`, `agy`) each get their own pane to implement, test, review, and message each other; without herdr, Claude Code subagents can be the workers instead (see "Panes or subagents"). Every piece of memory is a small markdown file, so a leader that loses its context recovers with one command. Copy `.dkbo/` into any git project and it works.

- Current version: `.dkbo/VERSION` (0.23.0); history in [CHANGELOG.md](CHANGELOG.md)
- Repo: https://github.com/dkbo/dkbo-team
- Full install, update and troubleshooting manual: **[.dkbo/README.md](.dkbo/README.md)** (Traditional Chinese)

## Why

A single agent working on a medium-sized feature hits three walls: it forgets things once its context fills up, it confirms its own mistakes without a second opinion, and it steps on files that belong to someone else. dkbo answers with three mechanisms:

- **Memory lives on disk.** Everything about a task (brief, process log, each worker's state and report, the message log) is a file. For a claude leader started by `dk-leader`, just type `/clear`: it restores its own progress and carries on (in any other session, invoke `/dkbo-run` afterwards; its first step is `dk-resume`). Once the conversation reaches `DK_CTX_WARN` tokens (`"0"` or no key means no reminder) you are told it is a good time to clear. A dead worker is re-spawned with `--resume`.
- **A multi-model review gate on every wave.** When a wave's implementation is done the leader dispatches one to three read-only reviewers, optionally of different kinds. `dk-wave-close` refuses until a verdict is recorded, every dev report has a filled test section, the project's test command passes, and the real diff stays inside the wave's declared ownership.
- **File ownership.** Each member's writable globs are declared in the brief and may not overlap. `dk-brief-check` blocks overlaps up front; afterwards `dk-wave-close` compares the worktree's **real git diff** (uncommitted and untracked work included) against those globs and refuses to close a wave that changed a file no member of it owns.

## How it works

```
you ──chat──▶ leader (Claude Code, left column of tab 1)
                │  dk-task-new / dk-leader --run / dk-spawn / dk-review / dk-wave-close / dk-task-close
                ▼
        worker panes (herdr splits, each inside the task worktree)
        backend · frontend · qa · reviewer-a(claude) · reviewer-b(codex) …
                │  dk-msg: [DONE] [BUG] [FIXED] [QUESTION] [ESCALATE] …
                ▼
        .dkbo/tasks/<date-short>/  brief.md · process.md · state/ · messages.log · report.md
```

**Life of a task**

1. You invoke `/dkbo-plan` and tell it: "open task login, display name 'User login', requirements are…".
2. The leader first picks a process level (small / medium / large, with a one-line reason; you can change it): a small change opens no task and goes straight to a chore, and a large one starts with up to 5 questions to you. It then writes `brief.md`: goal, acceptance criteria (each with how to check it), file ownership, shared contracts, and a wave table with one row per member tagged S/M/L. It runs `dk-brief-check` and only then moves on to review. Next `dk-brief-review` dispatches 2 to 3 reviewers of different kinds to read the raw request and the brief; after each revision the leader asks the same reviewers to look again (`--recheck`; in round 2 they only re-check what changed). A first round with zero must-fix items passes; with must-fix items, a medium task can close out after fixing them and a large one needs at least 2 rounds (closing out means answering every item; a task the leader relabels from large to medium mid-review still needs 2 rounds; a queued task still needs zero, even after it is removed from the queue), at most 4 rounds and at the cap you decide. Only then does the leader hand you the raw request, the brief, a summary of the ruling, the level, and any fixes that were not re-reviewed, to confirm. This is **gate 1**.
3. You invoke `/dkbo-run`: only then does `dk-leader <short> --run` "materialize" the task — one worktree per repo in `DK_REPOS` (a multi-repo project; see [.dkbo/README.md](.dkbo/README.md), Traditional Chinese), a new tab (labeled `<product>・<task>・<status>`, see "Titles and Remote Control") opened in the workspace you invoke `/dkbo-run` from (`HERDR_WORKSPACE_ID`; falls back to `.task.env`'s `DK_WORKSPACE` when empty, and rewrites it when the two differ), and a handoff to an execution leader in its root pane, freeing your session for the next task. Each wave: `dk-wave-open` writes a per-member slice of the brief, `dk-spawn` opens a pane and sends the first prompt. Workers may only edit files they own (in a multi-repo project, ownership and `touched` carry a `<name>:` prefix). When done they write their state and report and send `dk-msg leader "[DONE] …"`.
4. After a dev is done the leader runs `dk-review-pack` to build the diff pack and `dk-review` to dispatch reviewers; reviewers and qa run in parallel. Important findings go back to the dev as a BUG. One fix attempt per bug, then it escalates.
5. Any A-or-B choice, any edit outside one's ownership, any tight context: the worker sends `[ESCALATE]`. If the brief settles it the leader replies `[DECISION]` and records a ruling; if it does not, the leader still rules on its own (recorded as `ruling: [自主] …`). **Once `/dkbo-run` starts it never stops to ask you**, so a task keeps running while you sleep; problems that stay unfixed are parked or worked around with the smallest change by a circuit breaker instead of stalling the task.
6. Once qa is done and the review has a verdict, `dk-wave-close` applies four gates — the verdict line, every dev's `## 測試` section, `DK_TEST_CMD`, and an ownership check against the worktree's real diff — then closes the panes and commits the wave inside the worktree (`-m` sets the message).
7. After the last wave the leader runs a whole-branch review, then writes `report.md` for you to sign off; its "自主裁定（待你複核）" section lists every decision made on your behalf mid-run, and qa's screenshots cover visual changes. This is **gate 3**. `dk-task-close` merges into the main branch, removes the worktree, and marks the task done in INDEX. At gate 1 you also pick how the task is closed (`等人` = wait for you, the default; `自動合併` = auto-merge; `自動合併並關 tab` = auto-merge and close the tab): with an automatic choice the leader runs `dk-task-close --auto` after writing the report, which merges only if all ten conditions hold and otherwise falls back to gate 3 with the reason (see "結案方式" in `.dkbo/README.md`).

**Chores.** Small jobs outside any task ("translate the README", "fix that login page bug first") go through `dk-chore`, which dispatches one worker. With `--code` the worker gets its own worktree branch; `dk-chore-close` runs the full test suite first and merges only when it is green. Chore workers report with `dk-msg leader`, which waits for the leader to be idle before delivering, so nothing is lost while the leader is mid-turn.

**Layout.** The leader owns the left column of tab 1; workers fill a 2×2 or 3×2 grid on the right. From the fifth worker a new tab is opened automatically, and closed panes trigger a re-balance. Set `DK_LAYOUT="tabs"` in `settings.env` to skip splitting altogether: every worker (pm, chores and the planning leader included) gets its own tab, which closes with its pane.

## Panes or subagents

The leader can run its workers and reviewers in one of two ways, chosen per task:

- **Panes** (`panes`, the default): each worker gets a herdr pane, and you can mix Claude, Codex and agy. Pick this to watch live screens, to get second opinions from different models, or to use the queue or chores.
- **Subagents** (`subagents`): the leader starts workers with Claude Code's built-in Agent tool. Pick this when you have no herdr, use Claude only, and are running a single task with someone nearby.

How to choose:

- Whole project: set `DK_WORKERS="panes"` or `DK_WORKERS="subagents"` in `.dkbo/settings.env`. No key means `panes`.
- One task only: tell the leader "use subagents for this one" when you open it; it runs `dk-task-new <short> "<name>" --workers subagents`.
- Installing without herdr: `.dkbo/install.sh --workers subagents`.
- The choice is fixed once the task is open. Changing the setting only affects tasks opened later.

| | Panes | Subagents |
|---|---|---|
| Needs herdr | Yes | No, but it must run inside Claude Code |
| Workers and reviewers | Claude, Codex, agy | Claude only |
| Execution leader | `/dkbo-run` hands off to a new task tab and frees your session | The session where you invoke `/dkbo-run`; it stays busy until the task is done |
| Watching progress | Look at the panes | `dk-resume` and the state files; no live screen |
| Worker finishes or fails | Messages and the background watcher wake the leader | Claude Code's completion notification wakes the leader |
| Worker-to-worker messages | Delivered to the other pane | Logged in `messages.log` and relayed by the leader |
| Permission prompts | Stop in the worker's pane; the watcher tells the leader | Appear in the leader's session, naming who asked; Esc denies only that one request |
| After the leader's `/clear` | Workers keep running and progress is restored automatically | Invoke `/dkbo-run` again; unfinished workers must be re-dispatched |

The brief, file ownership, reviews, the four wave-close gates, the human gates and closing a task work the same in both modes.

Limits of subagents:

- Claude only. If a role file or `DK_REVIEW_KINDS` names Codex or agy, dispatch is refused; it never silently switches to Claude.
- No worker guard: only the rules and Claude Code's own permission prompts stop dangerous commands. Edits to files owned by nobody in the wave are still caught when it closes.
- No watcher, so no stuck or timeout alerts. A permission prompt waits until someone answers it.
- Workers cannot wake each other; everything goes through the leader.
- After `/clear` the old workers are unreachable and must be re-dispatched from their state files. There is also no "conversation is long" reminder and no automatic progress restore. The official docs do not say whether subagents still running at `/clear` are stopped, and we have not verified it, so wait for them or stop them first. To keep them, go back to the original session with `/resume`.
- No live screen: you only see state files, reports and the message log.
- Replacing a worker means stopping the old one yourself: the leader uses TaskStop before re-dispatching. The scripts only remind; they cannot stop it.
- Environment variables can override the model and effort: `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` overrides the model and `CLAUDE_CODE_EFFORT_LEVEL` overrides the effort; `dk-spawn` warns when it sees them. Setting the effort needs a recent enough Claude Code; `/dkbo-init` checks the version.
- Subagents can start their own subagents by default, up to three levels. dkbo forbids this in the prompt; to really turn it off, set `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH=1`.
- At most 64 subagents run at once by default, or 32 on machines with 4 GB of memory or less.
- These still need herdr: Chores (`dk-chore`), the queue (`dk-queue`), BOSS (`dk-boss`), a second leader (`dk-leader` without `--run`) and `dk-verify`, because each starts a separate session and sends messages into it, while a subagent lives only inside the leader's own session. Queued tasks always use panes.
- Desktop notifications from `dk-pending` and `dk-ship` still call herdr. Without it you get no notification; the flow is unaffected.

Claude Code behavior above comes from the official docs, [Subagents](https://code.claude.com/docs/en/sub-agents) and [Environment variables](https://code.claude.com/docs/en/env-vars), checked on 2026-12-27.

## Quick start

Prerequisites: herdr ≥ 0.9.0 and a shell inside one of its panes (`echo $HERDR_ENV` prints `1`; the version is enforced by every dk-* command and by `install.sh` — older refuses to run, newer than the verified 0.9.x prints a one-off nudge to run the integration test), git >= 2.17, jq >= 1.5, bash 3.2+ (the version macOS ships is enough; `flock` is a soft dependency and its absence degrades to unlocked writes), and at least one of the three AI CLIs (`claude`, `codex`, `agy`). Which one drives the leader is set by `DK_LEADER_KIND` (default `claude`); the rest serve as workers and second/third opinions. The target project must be a clean git repo.

Paste this into a Claude Code session running inside herdr at the project root:

```bash
test "$HERDR_ENV" = 1 || { echo "not inside herdr"; exit 1; }
git status --porcelain | grep -q . && { echo "working tree dirty, commit first"; exit 1; }
VER=v0.23.0; tmp=$(mktemp -d) && git clone -q --depth 1 --branch "$VER" https://github.com/dkbo/dkbo-team.git "$tmp" \
  && (cd "$tmp/.dkbo" && rm -rf tasks decisions.md PROJECT.md settings.env .sessions) \
  && cp -r "$tmp/.dkbo" ./.dkbo && rm -rf "$tmp"
.dkbo/install.sh && git add -A && git commit -m "chore: add dkbo"
.dkbo/bin/dk-whoami   # expected: leader
```

No herdr, using subagents: open Claude Code in any terminal, drop the first check line, and change the install line to `.dkbo/install.sh --workers subagents`. Everything else is the same.

Then run `/dkbo-init`. It detects installed AI CLIs, lets you pick the leader kind (`DK_LEADER_KIND`) and the workers' primary model plus second/third-opinion kinds, writes `settings.env`, wires the entry files, pre-fills `PROJECT.md`, and scans your existing CLAUDE.md / AGENTS.md for rules that conflict with dkbo's. Manual install and upgrade steps are in [.dkbo/README.md](.dkbo/README.md).

## Roles and kinds

Role files live in `.dkbo/roles/<role>.md`. The frontmatter declares the kind and the S/M/L tiers (model and effort); the body is the job description and the definition of done. `/dkbo-add-role` adds a new one.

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

`dk-ws init shop` creates the product and `dk-ws add shop <source> --name web` puts a repo into it. A task spanning repos can use auto-merge too: everything is merged together only after every pre-check passes and every test is green (main repo last); a failure part-way stops and asks you, with no automatic rollback. Moving an existing folder, upgrading dkbo and creating the remote record repo each need your own sentence, and `dk-ws` does not delete your files (the only exception is the `CLAUDE.md` described below). Details (in Chinese): [.dkbo/README.md](.dkbo/README.md).

The product folder of a multi-repo product (`DK_REPOS` not empty) uses only `AGENTS.md` and gets no `CLAUDE.md`: when Claude Code sees a `CLAUDE.md`, `.claude/CLAUDE.md` or `CLAUDE.local.md` in the current folder or above it, it does not read `AGENTS.md` by default. When `dk-ws upgrade` updates an existing product, a `CLAUDE.md` holding only `@AGENTS.md` is removed; one with anything else is left alone and you are told. Single-repo projects are unchanged.

- Reading `AGENTS.md` directly needs Claude Code 2.1.277 or later, so upgrade anything older. Before 2.1.281 some setups (such as Bedrock, or telemetry turned off) still do not read it.
- When a repo underneath ships one of those files, a session opened there does not read the product-level `AGENTS.md` by default. dkbo workers still get dkbo's own rule files, which their first prompt names, but they do not see the rules you wrote in the product-level `AGENTS.md` either.
- To read both layers, or when a `CLAUDE.md` cannot be removed, put this in `~/.claude/settings.json` (project-level settings are ignored; before 2.1.285 the plugin id is `agents-md@builtin`): `{"pluginConfigs":{"cc-plugin-agents-md@builtin":{"options":{"instructionFiles":"claude-md-and-agents-md"}}}}`
- A name in `DK_REPOS` cannot contain `-` but a folder name can, for example `web_admin=web-admin`. Add such a repo by hand to `DK_REPOS` and `.gitignore` (`/web-admin/`), and set `DK_TEST_CMD_web_admin`.

## BOSS layer (several products at once)

Say "開 BOSS" (start the BOSS): one long-lived claude session sees every product under `ws`. You only tell it "do X"; it splits the work into items, reports them back, and dispatches them in order to each product, with one task running on the whole machine at a time (`BOSS_MAX`). It pings you only when you have to decide, something stops, or everything is finished.

| Skill | What it is for |
|---|---|
| `/dkbo-brain`, `/dkbo-plan`, `/dkbo-run` | One product: advice and chores / planning / execution |
| `/dkbo-auto` | One product's auto queue |
| `/dkbo-boss` | The cross-product manager: progress, dispatch, answer all pending items at once |
| `/dkbo-verify` | Live check of dkbo itself: fresh install in a throwaway project, one small task with real AI workers (uses quota) |
| `/dkbo-init`, `/dkbo-add-role` | Initialise a project, add a role |

From zero to the first order (inside herdr, **run from the dkbo source repository** — the BOSS uses that copy, so updating it is how the BOSS gets new versions):

1. `dk-ws init shop`, `dk-ws add shop <git source> --name web`, then run `/dkbo-init` once inside the product.
2. `dk-boss start`: opens the `BOSS` tab. If the first run stops on a folder-trust or Remote Control confirmation, accept it in that pane and run the command again.
3. `dk-boss enroll shop "<your own words>"`: nothing is dispatched to a product before this (it turns on that product's automatic gate 1).
4. Go to the `BOSS` tab and say what you want.

With `BOSS_RC="1"` (default, set in `~/ws/.boss/boss.env`) the BOSS starts Remote Control, so the conversation is stored on Anthropic's servers. It has not been run on a real herdr yet. Details (in Chinese): [.dkbo/README.md](.dkbo/README.md).

## Auto queue

Say "開始自動修 issue" (start fixing issues automatically) or run `/dkbo-auto`: the leader collects BACKLOG rows, GitHub issues or your own list, queues the ones with a clear cause and a small scope into `dk-queue`, and starts the next only after the previous one merged. Anything that needs you piles up in `dk-pending`, so you answer it all at once. Whether gate 1 passes on its own for low-risk tasks is set in `settings.env` by `DK_GATE1_AUTO` (default `"0"`, off) and `DK_GATE1_HOLD` (globs that always wait for you). Details (in Chinese): [.dkbo/README.md](.dkbo/README.md).

## Push and CI

After a task is merged, you say in your own words that it should be pushed, and the leader runs `dk-ship push "<your words>"`: it pushes the main branch only (a multi-repo project is pushed as a whole, and nothing is pushed if any repo fails its checks), then waits for GitHub CI in the background (zero tokens). A red run adds an item to `dk-pending` asking whether to open a fix task. To check a result yourself, run `dk-ship ci [<sha>]`.

`gh` and `curl` are both optional. A logged-in `gh` is used when there is one. Without `gh` you can still push, and CI of a public repo is read with `curl`; CI of a private repo cannot be read. Unauthenticated queries are limited to 60 requests per hour; when rate limited, dkbo backs off and does not report CI as red. Exit codes: 0 success / all green, 1 execution failed, 2 usage, permission or precondition, 3 red or condition not met, 4 unknown (`exit 4` means neither green nor red). Details (in Chinese): [.dkbo/README.md](.dkbo/README.md).

If you want a task reviewed through a pull request (this needs a logged-in `gh`), tell the leader: it opens the PR with `dk-ship pr <name> "<your words>"`, asks for your authorization once CI is green and the review has an outcome, then merges with `dk-ship pr-merge`. Without `gh` there is no PR path; merge locally and push. The PR flow has only been tested against stubs, never against real GitHub.

When a long-lived branch only accepts pull requests (say `beta`), set `DK_PR_BASE="beta"` in `settings.env`; tasks keep merging into your own working branch. `dk-ship deliver "<your words>"` opens a PR from the working branch into that base branch, merges it once CI is green, and pulls the result back (`dk-ship sync` only pulls). Run `dk-ship auto-deliver on "<your words>"` once and every closed task is delivered automatically. This needs a logged-in `gh` (`gh auth login`). Everything that becomes public is checked first: list private words in `DK_PRIVATE_WORDS` in `settings.local.env`, and release a false positive with `--allow <short sha>`. Details, including what to do when delivery stops, are in the "PR 交付" section of [.dkbo/README.md](.dkbo/README.md). Not yet exercised against real GitHub.

## Titles and Remote Control

The task tab shows `<product>・<task>・<status>` and follows the task as it progresses. The status words are written in Chinese: 計畫中 (planning), 準備中 (preparing), 波N (wave N), 波N審查 (wave N in review), 收尾 (wrapping up), 等你決定 (waiting for you), 已完成 (done), 已放棄 (abandoned). A tab you renamed by hand is never overwritten. `dk-title` shows the current titles, `dk-title set` renames the task, `dk-title auto` goes back to automatic. The product name is `DK_PRODUCT` in `settings.env` (empty means the folder name).

With `DK_RC="1"` the execution leader's claude starts Remote Control, so `<product>・<task>` shows up on your phone (requires a claude.ai login). **While it is on, the conversation is stored on Anthropic's servers.** Set `DK_RC="0"` to turn it off for one product, or use Claude Code's `disableRemoteControl` setting for the whole machine. An existing project without the key stays off after upgrading. The first time on each machine, run `/rc` by hand and accept the confirmation, otherwise the leader hangs on that dialog at start. Details are in the 「取名與遠端控制」 section of [.dkbo/README.md](.dkbo/README.md).

## Claude cloud coordinator

Optional, Claude Code cloud sessions only for now: one cloud session coordinates and hands tasks to other cloud sessions. Local herdr use is unaffected. See [.dkbo/CLOUD.md](.dkbo/CLOUD.md) (in Chinese).

## Commands

All live in `.dkbo/bin/` and wrap herdr. Only the leader uses them; workers use `dk-msg` and nothing else.

| Command | What it does |
|---|---|
| `dk-whoami` | Is this pane the leader or a worker |
| `dk-task-new` / `dk-brief-check` | Create the task directory only (no worktree — `/dkbo-run` materializes it at handoff); mechanical brief check, including an ownership-overlap comparison against running and planned tasks (WARN/INFO only, never blocks; hotspots come from `DK_HOTSPOTS`); `--workers panes\|subagents` picks how this task runs its workers |
| `dk-brief-review` | Before work starts, dispatch 1 to 3 reviewers to review the brief and the raw request (an AI gate, the second one before gate 1); `--recheck` asks the same batch to look again |
| `dk-wave-open N` / `dk-spawn <role>` | Open a wave and write member slices (`--refresh` re-derives every member's slice for wave N from the current brief and resets the wave timeout); open a worker pane and prompt it; with subagents it opens no pane and prints the Agent tool parameters instead, then `dk-spawn --started <agent> <agent-id>` records the id |
| `dk-kind [status]` / `dk-kind up <k>` / `dk-kind down <k> [--until YYYY-MM-DDTHH:MM] [--note <text>]` | List tripped kinds and their recovery time (this project's, plus account-level ones recorded by other projects on this machine); clear the breaker for one kind; record by hand a quota exhaustion confirmed elsewhere (without `--until` it guesses now + 5 hours) |
| `dk-msg <target> "[TYPE] body"` | Wait until the target is idle, deliver, log to messages.log; with subagents, workers pass `--as <agent>` and the leader gets the `SendMessage` parameters printed |
| `dk-review-pack N` / `dk-review` | Build the diff pack; dispatch one to three reviewers, count and tier chosen by `dk-tier` |
| `dk-tier [N]` | Grade a diff small / medium / heavy from its code lines and risk categories; `--raise heavy "<reason>"` moves it up |
| `dk-wave-close` | Four gates, then close panes and commit the wave inside the worktree |
| `dk-process` / `dk-resume` | Append an event; print the recovery pack (brief, current wave, rulings, unread messages, plus how long the task and the current wave have been running and how long each worker has been waiting) |
| `dk-timeline` | Read-only: compute the whole timeline from process.md (task, planning, each wave's dev and review, close-out); `dk-task-close` appends it to report.md |
| `dk-metrics [<task>]`, `dk-metrics --all [<dkbo dir>…]` | Read-only task statistics (zero tokens): interruptions (approval stalls, quota, timeouts, undelivered messages, guard denials…), plan-review and wave-review rounds, finish mode and auto-merge rate, per-phase durations, and each seat (one dev member in one wave) with its model and first-pass result; `--all` prints a cross-task table, totals and the first-pass rate per kind/tier/model, and can take other projects' `.dkbo/` directories |
| `dk-status --json [<task>]` | Read-only: print the task memory as JSON for the dashboard (no task: a summary of every task; with a task: that task's detail; never calls herdr, writes no file); schema in `.dkbo/status-schema.md` |
| `dk-task-close` | Merge into the main branch, remove the worktree, mark INDEX done; the task tab is not closed automatically (the last line prints `herdr tab close <id>`; close it yourself after reading the report); `--auto` is run by the leader only when gate 1 chose auto-merge and exits 6 when it declines; `自動合併並關 tab` closes the tab a few seconds later; closing is a merge queue: it holds `merge.lock`, merges new main-branch changes into the task branch first and re-runs the tests, and only merges once they are green (conflict exits 3, red tests after the sync exit 7, `--no-sync` skips it) |
| `dk-chore` / `dk-chore-close` | Dispatch and finish a chore; a `--code` one merges only after tests pass, `--skip-tests "<reason>"` skips them; one that touches a risk category is not merged unless you say so (`--allow-risk`); in a multi-repo project pick the repo with `--repo <name>` |
| `dk-queue` | Auto queue: `add` a request file, `start "<your own words>"` launches a background runner (zero tokens) that opens tasks one at a time, starts the next only after the previous one merged, and stops on a declined or failed one; `remove`, `resume`, `stop` |
| `dk-pending` | Pending decisions: everything that needs a human, in one numbered list; `answer "1A 3B"` for choices, authorization only takes your own sentence (`grant`), `drop` to refuse or withdraw |
| `dk-ship` | After the merge: `push "<your own words>"` pushes the main branch and waits for CI in the background (a multi-repo project is pushed as a whole; `ci` and `fix-request` take `<name>:<sha>`); `ci [<sha>] [--watch]` queries CI (exit 0 green, 3 red, 4 unknown); `fix-request [<sha>]` writes a request file for a CI fix; `dk-ship pr <name> "<your words>"` opens a PR, `pr-watch` keeps waiting, `pr-findings` lists review comments, `dk-ship pr-merge <name> "<your words>"` merges (all need `gh`); with no argument it shows recent pushes and deliveries. With `DK_PR_BASE` set, `push` and `pr` are replaced by `dk-ship deliver ["<your own words>"] [--allow <short sha>]`, plus `dk-ship sync` and `auto-deliver [on "<your own words>"｜off]` |
| `dk-ws` | Product folders `~/ws/<product>/<repo>`: `init` creates a product, `add <product> <source>` puts a repo in it, no argument lists them all, `check` reports problems, `upgrade "<your words>"` updates dkbo, `remote <product> "<your words>"` creates a private record repo (needs `gh`) |
| `dk-boss` | BOSS layer: `start` / `stop` / `resume`, `status`, `pending`, `answer`, `grant`, `drop`, `order` + `add` + `go`, `next`, `remove`, `enroll` / `unenroll`, `run`, `upgrade` (see "BOSS layer") |
| `dk-verify` | Live check of dkbo: `setup`, `start "<your words>"`, `wait`, `check`, `clean` (see `/dkbo-verify`) |
| `dk-chore-tidy` | File chore notes under their date folder, archive `messages.log` (only when no chore is running) |
| `dk-watch` | Background watcher: pushes `[BLOCKED]` when a worker is stuck on an approval, `[TIMEOUT]` when a reviewer overruns, and trips the breaker for that kind (a reviewer still working only gets a reminder, no breaker); dev / qa idle too long without delivering also get a `[TIMEOUT]` (no breaker). `--ensure` restarts it idempotently (dk-spawn, dk-wave-open and dk-resume all call it); `--chores` watches the chore side; the task watcher also refreshes the tab title on each pass |
| `dk-leader` / `dk-version` | Start a second leader (kind from `DK_LEADER_KIND`, tier L of that kind); `--run` materializes the task (worktrees per `DK_REPOS`, a task tab in the workspace you invoke `/dkbo-run` from) and hands off to the execution leader in that tab's root pane; print the version |
| `dk-title` | `dk-title [<short>]` shows the task's tab and session titles and whether the tab was renamed by hand; `set [<short>] "<name>"` renames the task and updates the tab at once; `auto [<short>]` goes back to the automatic name |

## Layout of the repo

```
.dkbo/
  ENTRY.md            the only entry point: dk-whoami identifies you; the leader must invoke a skill to start
  LEADER.md           shared leader rules (hard boundaries, settings.env, ruling format)
  skills/             init, add-role, auto (the auto queue), boss (the BOSS layer), verify (live check), plus the brain / plan / run stage rules (install.sh symlinks them into .claude/skills and .agents/skills)
  PROTOCOL.md         messaging protocol: types, escalation rules, stop conditions, state / report formats
  PROJECT.md          project facts, ≤40 lines, pre-filled by init
  settings.env        DK_LEADER_KIND, DK_TEST_CMD, DK_REVIEW_KINDS, DK_REVIEW_MIN, DK_REVIEW_TIER, DK_REVIEW_TIMEOUT_MIN, DK_TAB1_SLOTS, DK_LAYOUT, DK_WAVE_TIMEOUT_MIN, DK_GUARD_DENY_RE, DK_HOTSPOTS, DK_GATE1_AUTO, DK_GATE1_HOLD, DK_RISK_PATHS, DK_PRODUCT, DK_RC, DK_CTX_WARN, DK_PR_BASE, DK_WORKERS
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
tests/run.sh --changed origin/beta    # trimmed: quick checks plus tests related to your changes (uncommitted and untracked included)
tests/integration/herdr-real.sh       # verifies the JSON shapes the stub assumes against a real herdr 0.9.0; zero tokens
tests/smoke/kind-smoke.sh             # verifies each kind's flags and prompt behaviour against real AI CLIs
shellcheck .dkbo/bin/* .dkbo/lib/*.sh .dkbo/install.sh .dkbo/kinds/*.sh .dkbo/hooks/dk-guard .dkbo/hooks/dk-session tools/changelog-release tools/release tools/pr-policy tools/ci-dedupe tests/run.sh   # target: zero warnings
```

This repo's `DK_TEST_CMD` is `tests/run.sh --changed origin/beta`: closing a wave or a task locally runs only the trimmed set, and CI runs the full suite on the way to a release. The trade-off is that a local green only covers tests related to your changes, so a miss shows up late; run `tests/run.sh` for the full suite locally.

`tests/e2e/RUNBOOK.md` walks a full task by hand with `example/` as the target project. Every script change starts with a failing bats test.

New CHANGELOG entries go into `changes/<task-folder>.md` (one fragment per task; nothing is added to `## Unreleased` any more) and `tools/changelog-release <version> --tests <N>` merges them into one version section at release time; documentation tests live in `25_docs_<task-short>.bats` and read their own entries through `changes_text`.

CI is [`.github/workflows/ci.yml`](.github/workflows/ci.yml). shellcheck runs on every push and pull request. The full unit test suite runs only for `release/*`, `hotfix/*`, `master`, pull requests into `master` and `v*` tags, and `master` and those pull requests skip it when the same content already passed on the branch (for pull requests, a branch run still in progress also counts); pull requests into `beta` run a quick set plus the tests related to the changed files. Run the workflow manually to test a development branch. Version-string consistency is one of the bats tests and is also checked before each beta. Pushing a `v*` tag additionally checks that the tag matches `.dkbo/VERSION` and that CHANGELOG.md has an entry for it.

## Documents

- [.dkbo/README.md](.dkbo/README.md): install, verify, daily use, upgrade, troubleshooting (Traditional Chinese)
- [.dkbo/CLOUD.md](.dkbo/CLOUD.md): the optional Claude cloud coordinator (Chinese)
- [.dkbo/LEADER.md](.dkbo/LEADER.md) and [.dkbo/skills/{brain,plan,run,auto,boss}/SKILL.md](.dkbo/skills), [.dkbo/PROTOCOL.md](.dkbo/PROTOCOL.md): the rules the leader and workers actually follow
- Design documents are not version-controlled (`docs/` is gitignored): settled conclusions go into `.dkbo/decisions.md`, and work still to be done becomes a task's `plan.md`.
