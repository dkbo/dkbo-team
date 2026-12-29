load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

@test "install creates symlinks, entry files, gitignore; idempotent" {
  run .dkbo/install.sh; [ "$status" -eq 0 ]
  for s in init add-role auto boss verify; do
    [ "$(readlink .claude/skills/dkbo-$s)" = "../../.dkbo/skills/$s" ]
    [ "$(readlink .agents/skills/dkbo-$s)" = "../../.dkbo/skills/$s" ]
    [ -f ".claude/skills/dkbo-$s/SKILL.md" ]
  done
  grep -q '^讀 .dkbo/ENTRY.md' AGENTS.md; grep -q '^@AGENTS.md$' CLAUDE.md; grep -q '.dkbo/.sessions' .gitignore; grep -qx '.worktrees/' .gitignore
  run .dkbo/install.sh; [ "$status" -eq 0 ]
  [ "$(grep -c '^@AGENTS.md$' CLAUDE.md)" -eq 1 ]
}
@test "install.sh links all eight skills into both skill dirs" {
  run .dkbo/install.sh
  [ "$status" -eq 0 ]
  for d in .claude/skills .agents/skills; do
    for s in init add-role brain plan run auto boss verify; do
      [ -L "$d/dkbo-$s" ] || { echo "missing symlink $d/dkbo-$s"; false; }
      [ -f "$d/dkbo-$s/SKILL.md" ] || { echo "$d/dkbo-$s does not resolve to a SKILL.md"; false; }
    done
  done
}
@test "install refuses an herdr below the floor and does not require a herdr pane" {
  HERDR_STUB_VERSION=0.8.0 run .dkbo/install.sh
  [ "$status" -ne 0 ]; [[ "$output" == *"older than"* ]]; [ ! -e .claude/skills/dkbo-init ]
  HERDR_ENV=0 run .dkbo/install.sh; [ "$status" -eq 0 ]   # installing from a plain shell stays allowed
}
@test "install appends to an existing CLAUDE.md and AGENTS.md" {
  echo '# my project' > CLAUDE.md; echo '# agents rules' > AGENTS.md; .dkbo/install.sh >/dev/null
  head -1 CLAUDE.md | grep -q '# my project'; grep -q '^@AGENTS.md$' CLAUDE.md
  head -1 AGENTS.md | grep -q '# agents rules'; grep -q '^讀 .dkbo/ENTRY.md' AGENTS.md
}
@test "install skips CLAUDE.md line when it symlinks AGENTS.md" {
  echo '# agents rules' > AGENTS.md; ln -s AGENTS.md CLAUDE.md; .dkbo/install.sh >/dev/null
  refute_grep -q '^@AGENTS.md$' AGENTS.md; grep -q '^讀 .dkbo/ENTRY.md' AGENTS.md
}
@test "README carries the one-shot install and update commands" {
  for needle in '.dkbo/install.sh' 'git add -A' '/dkbo-init' 'herdr --version' 'dk-whoami' 'rsync' '--exclude=tasks' '--branch' 'dk-version'; do
    grep -qF -- "$needle" .dkbo/README.md || { echo "missing: $needle"; return 1; }
  done
  [ -f "$REPO_ROOT/README.md" ]; grep -q '.dkbo/MANUAL.md' "$REPO_ROOT/README.md"
}
@test "skills have agent-skills frontmatter" {
  for s in init add-role brain plan run auto boss verify; do
    head -1 ".dkbo/skills/$s/SKILL.md" | grep -q '^---$'
    grep -q "^name: dkbo-$s$" ".dkbo/skills/$s/SKILL.md"; grep -q '^description: ' ".dkbo/skills/$s/SKILL.md"
  done
}
@test "install appends cleanly to files without a trailing newline" {
  printf 'node_modules' > .gitignore; printf '# my project' > CLAUDE.md; printf '# rules' > AGENTS.md
  .dkbo/install.sh >/dev/null
  grep -qx 'node_modules' .gitignore; grep -qx '.dkbo/.sessions/\*' .gitignore
  grep -qx '# my project' CLAUDE.md; grep -qx '@AGENTS.md' CLAUDE.md
  grep -qx '# rules' AGENTS.md; grep -q '^讀 .dkbo/ENTRY.md' AGENTS.md
}
@test "install leaves a pre-existing real directory alone" {
  mkdir -p .claude/skills/dkbo-init; touch .claude/skills/dkbo-init/keep
  run .dkbo/install.sh; [ "$status" -eq 0 ]; [[ "$output" == *"not a symlink"* ]]
  [ ! -L .claude/skills/dkbo-init ]; [ -f .claude/skills/dkbo-init/keep ]; [ ! -e .claude/skills/dkbo-init/init ]
  [ "$(readlink .agents/skills/dkbo-init)" = "../../.dkbo/skills/init" ]
}
@test "全新安裝：README 的一鍵指令先拿掉源碼倉的開發紀錄，install.sh 補空白起始檔" {
  strip=$(grep -o '(cd "$tmp/.dkbo" && rm -rf [^)]*)' "$REPO_ROOT/README.md" | head -1)
  [ -n "$strip" ]
  tmp=$(mktemp -d); cp -r "$REPO_ROOT/.dkbo" "$tmp/.dkbo"
  eval "$strip"
  rm -rf .dkbo; cp -r "$tmp/.dkbo" ./.dkbo; rm -rf "$tmp"
  run bash .dkbo/install.sh; [ "$status" -eq 0 ]
  [[ "$output" == *"seeded .dkbo/decisions.md"* ]]
  [ -z "$(find .dkbo/tasks -mindepth 1 -maxdepth 1 -name '20*')" ]
  for f in tasks/INDEX.md:INDEX.seed.md tasks/BACKLOG.md:BACKLOG.seed.md decisions.md:decisions.seed.md PROJECT.md:PROJECT.seed.md settings.env:settings.seed.env; do
    cmp ".dkbo/${f%%:*}" ".dkbo/templates/seed/${f#*:}" || { echo "not seeded: ${f%%:*}"; false; }
  done
  grep -q '^DK_TEST_CMD=""' .dkbo/settings.env
  [ -f .dkbo/tasks/_chores/.gitkeep ]; [ -f .dkbo/.sessions/.gitkeep ]
}
@test "install.sh 不覆蓋既有的專案記憶與設定" {
  echo '- 2026-01-01 我的決策' >> .dkbo/decisions.md
  for f in decisions.md settings.env PROJECT.md tasks/INDEX.md tasks/BACKLOG.md; do cp ".dkbo/$f" "$BATS_TEST_TMPDIR/$(basename "$f").bak"; done
  run .dkbo/install.sh; [ "$status" -eq 0 ]; [[ "$output" != *seeded* ]]
  for f in decisions.md settings.env PROJECT.md tasks/INDEX.md tasks/BACKLOG.md; do cmp ".dkbo/$f" "$BATS_TEST_TMPDIR/$(basename "$f").bak"; done
}
@test "三份 README 的全新安裝都先拿掉專案檔，且涵蓋升級 rsync 排除的每一項（roles 除外）" {
  for f in README.md README.en.md .dkbo/README.md; do
    cp_n=$(grep -c 'cp -r "$tmp/.dkbo" ./.dkbo' "$REPO_ROOT/$f"); rm_n=$(grep -c '(cd "$tmp/.dkbo" && rm -rf ' "$REPO_ROOT/$f")
    [ "$cp_n" -ge 1 ] && [ "$cp_n" -eq "$rm_n" ] || { echo "$f: cp -r $cp_n 次、先拿掉 $rm_n 次"; false; }
  done
  strip=$(grep -o '(cd "$tmp/.dkbo" && rm -rf [^)]*)' "$REPO_ROOT/.dkbo/README.md" | head -1)
  for x in $(grep -o -- "--exclude=[^ ]*" "$REPO_ROOT/.dkbo/README.md" | sed 's/^--exclude=//; s/^'\''//; s/'\''$//' | sort -u); do
    [ "$x" = 'roles/*' ] && continue
    [[ " ${strip%)} " == *" $x "* ]] || { echo "全新安裝沒拿掉 $x"; false; }
  done
}
@test "升級：README 的兩條 rsync 照跑後 templates/seed/ 一個不少（seed 檔名不能撞到 --exclude）" {
  command -v rsync >/dev/null || skip "no rsync"
  tmp=$(mktemp -d); cp -r "$REPO_ROOT/.dkbo" "$tmp/.dkbo"
  rm -rf .dkbo/templates/seed
  while IFS= read -r line; do eval "${line%%#*}"; done < <(grep '^rsync -a ' "$REPO_ROOT/.dkbo/README.md")
  rm -rf "$tmp"
  for f in "$REPO_ROOT"/.dkbo/templates/seed/*; do
    [ -f ".dkbo/templates/seed/$(basename "$f")" ] || { echo "升級後少了 seed/$(basename "$f")"; false; }
  done
  rm -f .dkbo/decisions.md; run .dkbo/install.sh; [ "$status" -eq 0 ]; [[ "$output" == *"seeded .dkbo/decisions.md"* ]]
}

@test "noprompt AC4: install.sh 的 chmod 涵蓋 .dkbo/hooks/dk-guard" {
  # backend-guard 才建真檔；夾具裡自己放一個假檔（沒有執行權限），裝完要有
  mkdir -p .dkbo/hooks; printf '#!/usr/bin/env bash\nexit 0\n' > .dkbo/hooks/dk-guard; chmod -x .dkbo/hooks/dk-guard
  [ ! -x .dkbo/hooks/dk-guard ]
  run .dkbo/install.sh; [ "$status" -eq 0 ]
  [ -x .dkbo/hooks/dk-guard ]
}
@test "clearchore: install.sh 的 chmod 涵蓋 .dkbo/hooks/dk-session" {
  chmod -x .dkbo/hooks/dk-session .dkbo/hooks/dk-guard .dkbo/hooks/dk-subagent-mark
  run .dkbo/install.sh; [ "$status" -eq 0 ]
  [ -x .dkbo/hooks/dk-session ]; [ -x .dkbo/hooks/dk-guard ]; [ -x .dkbo/hooks/dk-subagent-mark ]
}

# --- hubagents：多 repo 產品只用 AGENTS.md ------------------------------------------
multi_repo() { sed -i 's/^DK_REPOS="[^"]*"/DK_REPOS="hub=."/' "${1:-.dkbo}/settings.env"; }

@test "hubagents AC1: DK_REPOS 非空 → 不建 CLAUDE.md，AGENTS.md 入口行照舊，連跑兩次一樣" {
  multi_repo
  run .dkbo/install.sh; [ "$status" -eq 0 ]
  [ ! -e CLAUDE.md ]; [ ! -L CLAUDE.md ]; grep -q '^讀 .dkbo/ENTRY.md' AGENTS.md
  local sum; sum=$(cksum AGENTS.md .gitignore)
  run .dkbo/install.sh; [ "$status" -eq 0 ]; [ ! -e CLAUDE.md ]; [ "$(cksum AGENTS.md .gitignore)" = "$sum" ]
  [[ "$output" != *CLAUDE.md* ]]
}
@test "hubagents AC1: DK_REPOS 只看目標自己的 settings.env：不吃繼承值、全空白算單 repo、--target 讀目標的" {
  DK_REPOS="hub=." run .dkbo/install.sh; [ "$status" -eq 0 ]; grep -qx '@AGENTS.md' CLAUDE.md
  rm CLAUDE.md; sed -i 's/^DK_REPOS="[^"]*"/DK_REPOS="  "/' .dkbo/settings.env
  run .dkbo/install.sh; [ "$status" -eq 0 ]; grep -qx '@AGENTS.md' CLAUDE.md
  local t="$BATS_TEST_TMPDIR/target"; mkdir -p "$t"; cp -r .dkbo "$t/.dkbo"; multi_repo "$t/.dkbo"
  run .dkbo/install.sh --target "$t"; [ "$status" -eq 0 ]; [ ! -e "$t/CLAUDE.md" ]; [ -f "$t/AGENTS.md" ]
}
@test "hubagents AC3: 多 repo 的 CLAUDE.md 只有 @AGENTS.md（含 CR、行尾空白、空行）→ 移除並印一行" {
  multi_repo
  printf '\r\n@AGENTS.md  \r\n\n' > CLAUDE.md
  run .dkbo/install.sh; [ "$status" -eq 0 ]; [ ! -e CLAUDE.md ]
  [ "$(grep -c '^install\.sh: .*CLAUDE\.md' <<< "$output")" -eq 1 ]
  [[ "$output" == *"移除了 CLAUDE.md"* ]]; [[ "$output" != *"請自己 commit"* ]]   # 沒進版控的檔沒有要 commit 的刪除
}
@test "hubagents AC4: 多 repo 的 CLAUDE.md 有其他內容 → 一個位元不變，印一行提醒並給出路" {
  multi_repo
  local body sum
  for body in '# 我的規則\n@AGENTS.md\n' '@AGENTS.md\n@AGENTS.md\n' '  @AGENTS.md\n' '\n'; do
    printf "$body" > CLAUDE.md; sum=$(cksum CLAUDE.md)
    run .dkbo/install.sh; [ "$status" -eq 0 ]; [ "$(cksum CLAUDE.md)" = "$sum" ]
    [ "$(grep -c '^install\.sh: .*CLAUDE\.md' <<< "$output")" -eq 1 ]
    [[ "$output" == *"併進 AGENTS.md"* ]]; [[ "$output" == *".dkbo/MANUAL.md"* ]]
  done
}
@test "hubagents AC4: 多 repo 的 CLAUDE.md 是 symlink → 不動，印一行提醒" {
  multi_repo
  local to; echo '@AGENTS.md' > other.md
  for to in AGENTS.md other.md nowhere.md; do
    ln -sfn "$to" CLAUDE.md
    run .dkbo/install.sh; [ "$status" -eq 0 ]; [ "$(readlink CLAUDE.md)" = "$to" ]
    [ "$(grep -c '^install\.sh: .*CLAUDE\.md' <<< "$output")" -eq 1 ]; [[ "$output" == *"併進 AGENTS.md"* ]]
  done
  [ "$(cat other.md)" = '@AGENTS.md' ]
}
one_line() { [ "$(grep -c '^install\.sh: .*CLAUDE\.md' <<< "$output")" -eq 1 ] || { echo "$output"; false; }; }
@test "hubagents review: git 查不到狀態（有 .git 但 git 一直失敗）→ 不刪、只提醒" {
  multi_repo; echo '@AGENTS.md' > CLAUDE.md; git add CLAUDE.md; git commit -q -m entry
  local bin="$BATS_TEST_TMPDIR/bin"; mkdir -p "$bin"; printf '#!/bin/sh\nexit 128\n' > "$bin/git"; chmod +x "$bin/git"
  PATH="$bin:$PATH" run .dkbo/install.sh; [ "$status" -eq 0 ]
  [ -f CLAUDE.md ]; one_line; [[ "$output" == *"沒有移除 CLAUDE.md"* ]]; [[ "$output" == *"git 查不到"* ]]
  # 上下層都沒有 .git 的資料夾本來就不在版控：照舊移除
  local t="$BATS_TEST_TMPDIR/plain"; mkdir -p "$t"; cp -r .dkbo "$t/.dkbo"; echo '@AGENTS.md' > "$t/CLAUDE.md"
  PATH="$bin:$PATH" run .dkbo/install.sh --target "$t"; [ "$status" -eq 0 ]; [ ! -e "$t/CLAUDE.md" ]; one_line
}
@test "hubagents review: settings.env 有語法錯誤 → 分不出單／多 repo，CLAUDE.md 不建、不附加、不刪" {
  multi_repo; sed -i '1i DK_TEST_CMD_x="a "b"' .dkbo/settings.env; refute bash -n .dkbo/settings.env
  run .dkbo/install.sh; [ "$status" -eq 0 ]; [ ! -e CLAUDE.md ]; one_line; [[ "$output" == *"語法錯誤"* ]]
  local body sum
  for body in '# 我的規則' '@AGENTS.md'; do
    echo "$body" > CLAUDE.md; sum=$(cksum CLAUDE.md)
    run .dkbo/install.sh; [ "$status" -eq 0 ]; [ "$(cksum CLAUDE.md)" = "$sum" ]; one_line; [[ "$output" == *"沒有移除"* ]]
  done
}
@test "hubagents review: 多 repo 的 AGENTS.md 是指向 CLAUDE.md 的 symlink → 兩個都不動，叫人先換成一般檔" {
  multi_repo
  local body sum
  for body in '# 我的規則' '@AGENTS.md'; do
    echo "$body" > CLAUDE.md; ln -sfn CLAUDE.md AGENTS.md; sum=$(cksum CLAUDE.md)
    run .dkbo/install.sh; [ "$status" -eq 0 ]
    [ "$(cksum CLAUDE.md)" = "$sum" ]; [ "$(readlink AGENTS.md)" = CLAUDE.md ]
    one_line; [[ "$output" == *"先把 AGENTS.md 換成一般檔"* ]]; [[ "$output" != *"自己刪掉它"* ]]
  done
  rm CLAUDE.md   # 斷掉的連結：入口行不能透過它生出 CLAUDE.md
  run .dkbo/install.sh; [ "$status" -eq 0 ]; [ ! -e CLAUDE.md ]; one_line
}
@test "hubagents qa: 斷掉的 AGENTS.md symlink 不管怎麼寫（./、絕對路徑、多段）指到 CLAUDE.md，多 repo 都不建出它" {
  multi_repo
  local to
  for to in CLAUDE.md ./CLAUDE.md "$PWD/CLAUDE.md" hop.md; do
    rm -f hop.md; [ "$to" != hop.md ] || ln -s ./CLAUDE.md hop.md
    ln -sfn "$to" AGENTS.md
    run .dkbo/install.sh; [ "$status" -eq 0 ] || { echo "$output"; false; }
    [ ! -e CLAUDE.md ] || { echo "$to：建出了 CLAUDE.md"; false; }
    [ "$(readlink AGENTS.md)" = "$to" ]; one_line; [[ "$output" == *"先把 AGENTS.md 換成一般檔"* ]]
  done
}
@test "hubagents review: 經 symlink 進到別的倉的子資料夾而 git 失敗 → 用實體路徑往上找 .git，不刪" {
  local t; t=$(cd "$BATS_TEST_TMPDIR" && pwd -P)
  mkdir -p "$t/outer/.git" "$t/outer/sub" "$t/bin"; cp -r .dkbo "$t/outer/sub/.dkbo"; multi_repo "$t/outer/sub/.dkbo"
  echo '@AGENTS.md' > "$t/outer/sub/CLAUDE.md"; ln -s outer/sub "$t/link"
  printf '#!/bin/sh\nexit 128\n' > "$t/bin/git"; chmod +x "$t/bin/git"
  PATH="$t/bin:$PATH" run .dkbo/install.sh --target "$t/link"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ -f "$t/outer/sub/CLAUDE.md" ] || { echo "$output"; false; }; one_line; [[ "$output" == *"git 查不到"* ]]
}

# --- subworker AC9 ---------------------------------------------------------------------
@test "subworker: 員工定義檔連到 .claude/agents/，不列進 .gitignore（雲端只看得到提交的檔），重跑冪等" {
  run .dkbo/install.sh; [ "$status" -eq 0 ]; run .dkbo/install.sh; [ "$status" -eq 0 ]
  [ "$(readlink .claude/agents/dkbo-worker.md)" = "../../.dkbo/agents/dkbo-worker.md" ]
  grep -qx 'name: dkbo-worker' .claude/agents/dkbo-worker.md
  refute_grep -xF '.claude/agents/dkbo-worker.md' .gitignore; [[ "$output" != *"在 .gitignore 裡"* ]]
  echo '.claude/agents/dkbo-worker.md' >> .gitignore; run .dkbo/install.sh; [ "$status" -eq 0 ]; [[ "$output" == *"在 .gitignore 裡"* ]]
}
@test "subworker: .claude/agents/dkbo-worker.md 已經是一般檔 → 不動、提醒" {
  mkdir -p .claude/agents; echo mine > .claude/agents/dkbo-worker.md
  run .dkbo/install.sh; [ "$status" -eq 0 ]; [[ "$output" == *"dkbo-worker.md exists and is not a symlink"* ]]
  [ "$(cat .claude/agents/dkbo-worker.md)" = mine ]
}
@test "subworker: 沒裝 herdr → 警告後照裝；有裝但太舊照舊擋" {
  HERDR_STUB_VERSION=0.8.0 run .dkbo/install.sh; [ "$status" -ne 0 ]; [ ! -e .claude/agents ]
  no_herdr; run .dkbo/install.sh; [ "$status" -eq 0 ] || { echo "$output"; false; }
  for w in herdr 多窗格 佇列 BOSS 雜務 子代理; do [[ "$output" == *"$w"* ]] || { echo "沒提到 $w"; false; }; done
  [ -L .claude/skills/dkbo-run ]; [ -L .claude/agents/dkbo-worker.md ]; grep -q '^讀 .dkbo/ENTRY.md' AGENTS.md
}
@test "subworker AC10: 定義檔掛 guard、擋掉再開子代理與換 worktree 的工具" {
  f=.dkbo/agents/dkbo-worker.md; fm=$(awk '/^---$/{n++; next} n==1' "$f")
  for t in Agent Workflow SendMessage EnterWorktree ExitWorktree; do grep -Eq "^disallowedTools: (.*, )?$t(,|\$)" <<< "$fm" || { echo "沒擋 $t"; false; }; done
  grep -q 'PreToolUse:' <<< "$fm"; grep -q 'matcher: Bash' <<< "$fm"
  cmd=$(sed -n "s/^ *command: '\(.*dk-guard\)'\$/\1/p" <<< "$fm"); [ -n "$cmd" ]
  run env -u DK_ROOT CLAUDE_PROJECT_DIR="$PROJECT" sh -c "$cmd" <<< '{"tool_input":{"command":"git push"}}'
  [ "$status" -eq 2 ]; [[ "$output" == "dkbo guard: 已擋下"* ]]
}
@test "install.sh 忽略任務的 .blocked/、.panes、.panes.tmp：新裝有、舊專案重跑補上、各一行、原有內容不變" {
  local l i want
  printf 'node_modules\n.dkbo/tasks/*/.panes\n# 自己的' > .gitignore; want=$(cat .gitignore)
  for i in 1 2; do .dkbo/install.sh >/dev/null; done
  for l in '.dkbo/tasks/*/.blocked/' '.dkbo/tasks/*/.panes' '.dkbo/tasks/*/.panes.tmp'; do
    [ "$(grep -cxF "$l" .gitignore)" -eq 1 ] || { echo "$l 不是剛好一行"; cat .gitignore; false; }
  done
  [ "$(head -3 .gitignore)" = "$want" ]
  rm .gitignore; .dkbo/install.sh >/dev/null
  mkdir -p .dkbo/tasks/t/.blocked; touch .dkbo/tasks/t/.blocked/x .dkbo/tasks/t/.panes .dkbo/tasks/t/.panes.tmp .dkbo/tasks/t/brief.md
  for l in .blocked/x .panes .panes.tmp; do git check-ignore -q ".dkbo/tasks/t/$l"; done
  refute git check-ignore -q .dkbo/tasks/t/brief.md
}
