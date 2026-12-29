load ../helpers
load 48_ws
# 48_ws.bats 的後半（拆成兩檔讓 CI 能分開同時跑）。
@test "AC7: 一個產品失敗 → 完整還原它、續跑下一個、exit 1" {
  ok init blog; ok init shop; local b="$DK_WS/blog" t h; echo mem >> "$b/.dkbo/tasks/BACKLOG.md"
  printf '#!/bin/sh\nexit 1\n' > "$b/.git/hooks/pre-commit"; chmod +x "$b/.git/hooks/pre-commit"
  t=$(tree "$b"); h=$(git -C "$b" rev-parse HEAD); newer
  code 1 upgrade "$UP"; has blog; [ "$(tree "$b")" = "$t" ]; [ "$(git -C "$b" rev-parse HEAD)" = "$h" ]; [ "$(git -C "$b" status --porcelain)" = " M .dkbo/tasks/BACKLOG.md" ]
  [ "$(cat "$P/.dkbo/VERSION")" = 99.0.0 ]; clean "$P"
}
@test "AC7: 原話不合格、忘了帶原話（最後一個是產品名）、產品不存在、員工 → exit 2 不動" {
  ok init shop; newer; code 2 upgrade; code 2 upgrade shop; code 2 upgrade shop 好; code 2 upgrade nope "$UP"; code 2 upgrade shop nope
  DK_AGENT=x code 2 upgrade shop "$UP"; [ "$(cat "$P/.dkbo/VERSION")" != 99.0.0 ]
}
@test "AC8: remote 先印名稱、建私有倉、確認 private、加 origin、推主分支；再跑一次 exit 2" {
  gh_setup; ok remote shop "推到私有倉吧"
  [[ "$(head -1 <<< "$output")" == *acme/shop-dkbo* ]]; grep -q '^repo create acme/shop-dkbo --private' "$FAKE_GITHUB/gh.log"
  [ "$(rsha acme/shop-dkbo)" = "$(git -C "$P" rev-parse HEAD)" ]; [ "$(git -C "$P" config remote.origin.url)" = https://github.com/acme/shop-dkbo.git ]
  [ "$(git -C "$P" config branch.main.merge)" = refs/heads/main ]
  code 2 remote shop "推到私有倉吧"; code 2 remote shop "推到私有倉吧" --repo acme/else
}
@test "AC8: 建出來不是 private → 不加 origin、不推、exit 1" {
  gh_setup; FAKE_GH_VISIBILITY=PUBLIC code 1 remote shop "推到私有倉吧" --repo acme/pub
  [ -z "$(git -C "$P" remote)" ]; refute rsha acme/pub
}
@test "AC8: 加了 origin 而推失敗 → 重跑只補推；origin 指向別處 → exit 2" {
  gh_setup; printf '#!/bin/sh\nexit 1\n' > "$P/.git/hooks/pre-push"; chmod +x "$P/.git/hooks/pre-push"
  code 1 remote shop "推到私有倉吧"; [ -n "$(git -C "$P" config remote.origin.url)" ]; rm "$P/.git/hooks/pre-push"
  ok remote shop "推到私有倉吧"; [ "$(grep -c '^repo create' "$FAKE_GITHUB/gh.log")" -eq 1 ]; [ "$(rsha acme/shop-dkbo)" = "$(git -C "$P" rev-parse HEAD)" ]
  ok init blog; git -C "$DK_WS/blog" remote add origin https://github.com/acme/shop-dkbo.git; code 2 remote blog "推到私有倉吧"
}
@test "AC8: 沒有 gh 登入、原話不合格、倉名不合、員工 → exit 2，什麼都沒建" {
  gh_setup; FAKE_GH_AUTH= code 2 remote shop "推到私有倉吧"; has gh; code 2 remote shop; code 2 remote shop 好; code 2 remote nope "推到私有倉吧"
  code 2 remote shop "推到私有倉吧" --repo 'a b/c'; code 2 remote shop "推到私有倉吧" --repo --x/y; DK_AGENT=x code 2 remote shop "推到私有倉吧"
  refute_grep '^repo create' "$FAKE_GITHUB/gh.log"; [ -z "$(git -C "$P" remote)" ]
}

# --- 波 1 審查 --------------------------------------------------------------------
@test "審查 I1: 找不到基準 → 說明查不到基準，並列出每個跟新版不同而被換掉的檔" {
  ok init shop; echo '# 我改的' >> "$P/.dkbo/lib/title.sh"; git -C "$P" add -A; git -C "$P" commit -q --amend -m "手動裝的"
  newer; ok upgrade shop "$UP"; cmp "$P/.dkbo/lib/title.sh" "$DK_ROOT/lib/title.sh"
  has '查不到基準（'; has '改過、已換成新版，舊版在 git：.dkbo/lib/title.sh'; has '舊版在 git：.dkbo/bin/dk-whoami'
  [[ "$output" != *"舊版在 git：.dkbo/lib/common.sh"* ]]; [[ "$output" != *"舊版在 git：.dkbo/lib/brandnew.sh"* ]]   # 沒變的、新增的不算換掉
}
@test "審查 M2: 只有這台機器忽略（全域 excludes、.git/info/exclude）不算寫進 .gitignore" {
  ok init shop; mkrepo web; git clone -q --bare "$SRC/web" "$SRC/web.git"; git clone -q --bare "$SRC/web" "$SRC/api.git"
  printf 'web/\n' > "$T/excl"; git config --global core.excludesFile "$T/excl"; echo 'api/' >> "$P/.git/info/exclude"
  ok add shop "$SRC/web.git"; grep -qx '/web/' "$P/.gitignore"; ok add shop "$SRC/api.git"; grep -qx '/api/' "$P/.gitignore"
  printf 'DK_TEST_CMD_web="true"\nDK_TEST_CMD_api="true"\n' >> "$P/.dkbo/settings.env"; git -C "$P" commit -qam cmd; ok check shop
  sed -i '/^\/web\/$/d; /^\/api\/$/d' "$P/.gitignore"; git -C "$P" commit -qam i
  code 3 check shop; has 'web 沒有寫進主 repo 的 .gitignore'; has 'api 沒有寫進主 repo 的 .gitignore'
}
@test "M2: git 被包過、check-ignore -v 印別的 info/exclude 路徑 → 一樣不算寫進 .gitignore" {
  mkrepo api; git clone -q --bare "$SRC/api" "$SRC/api.git"; ok init shop; echo api/ >> "$P/.git/info/exclude"
  mkdir "$T/wrap"; printf '#!/usr/bin/env bash\nset -o pipefail\n"%s" "$@" | sed "s#^\.git/info/exclude:#/tmp/git-view.x/info/exclude:#"\n' "$(type -P git)" > "$T/wrap/git"
  chmod +x "$T/wrap/git"; PATH="$T/wrap:$PATH" ok add shop "$SRC/api.git"; grep -qx '/api/' "$P/.gitignore"
}
@test "審查 M3: herdr 沒回報 cwd 的 agent → 印提醒並點名，照樣搬" {
  ok init shop; mkrepo web
  echo '{"result":{"agents":[{"name":"ghost","pane_id":"wB:p8"},{"name":"seen","cwd":"/"}]}}' > "$HERDR_STUB_RESPONSES/agent_list.json"
  ok add shop "$SRC/web" --move "$WORDS"; has 提醒; has ghost; [[ "$output" != *seen* ]]; [ -d "$P/web/.git" ]
}
@test "審查 M5: 新增的檔落在產品 .gitignore 忽略的位置 → 照樣進 commit；失敗還原時也清掉" {
  ok init shop; echo 'lib/' >> "$P/.gitignore"; git -C "$P" commit -qam ign; newer
  printf '#!/bin/sh\nexit 1\n' > "$P/.git/hooks/pre-commit"; chmod +x "$P/.git/hooks/pre-commit"
  local t; t=$(tree "$P"); code 1 upgrade shop "$UP"; [ "$(tree "$P")" = "$t" ]; clean "$P"; [ -z "$(git -C "$P" ls-files -- .dkbo/lib/brandnew.sh)" ]
  rm "$P/.git/hooks/pre-commit"; ok upgrade shop "$UP"
  git -C "$P" cat-file -e HEAD:.dkbo/lib/brandnew.sh; clean "$P"
}
@test "用法：不認得的子指令 exit 2" { code 2 bogus; code 2 list x; }
@test "AC7: 裝了 beta 的產品升得到同號正式版；正式版不會被 beta 蓋回去" {
  ok init shop; newer; echo 99.0.0-beta.1 > "$DK_ROOT/VERSION"; ok upgrade shop "$UP"; [ "$(cat "$P/.dkbo/VERSION")" = 99.0.0-beta.1 ]
  echo 99.0.0 > "$DK_ROOT/VERSION"; code 3 check shop; has 99.0.0-beta.1; ok upgrade shop "$UP"; [ "$(cat "$P/.dkbo/VERSION")" = 99.0.0 ]
  echo 99.0.0-beta.2 > "$DK_ROOT/VERSION"; run ws upgrade shop "$UP"; has 已經是; [ "$(cat "$P/.dkbo/VERSION")" = 99.0.0 ]
}
@test "hostlocal: 來源的 settings.local.env 不帶到產品" {
  echo 'DK_RC="0"' > "$DK_ROOT/settings.local.env"; ok init shop; [ ! -e "$P/.dkbo/settings.local.env" ]; clean "$P"
}

@test "hubagents AC2: init 建出的產品沒有 CLAUDE.md（工作樹與第一個 commit），重跑 install.sh 與 upgrade 都不長回來" {
  ok init shop
  [ ! -e "$P/CLAUDE.md" ]; grep -q '^讀 .dkbo/ENTRY.md' "$P/AGENTS.md"
  git -C "$P" ls-files > "$T/ls"; refute_grep -x 'CLAUDE.md' "$T/ls"; grep -qx '.dkbo/settings.env' "$T/ls"
  run bash "$P/.dkbo/install.sh"; [ "$status" -eq 0 ]; [ ! -e "$P/CLAUDE.md" ]; clean "$P"
  newer; ok upgrade shop "$UP"; [ "$(cat "$P/.dkbo/VERSION")" = 99.0.0 ]; [ ! -e "$P/CLAUDE.md" ]; clean "$P"
  [ -z "$(git -C "$P" log --format=%H -- CLAUDE.md)" ]
}
@test "hubagents AC3: upgrade 移除只有 @AGENTS.md 的 CLAUDE.md：看得到那一行、進升級 commit、工作樹乾淨" {
  ok init shop; old_claude; newer; ok upgrade shop "$UP"
  [ ! -e "$P/CLAUDE.md" ]; clean "$P"
  [ "$(claude_lines)" -eq 1 ]; has '移除了 CLAUDE.md'; has '手動執行的話，請自己 commit 這個刪除'
  [[ "$(git -C "$P" log -1 --format=%s)" == "dk-ws upgrade: "* ]]
  git -C "$P" show --name-status --format= HEAD > "$T/st"; grep -qx "$(printf 'D\tCLAUDE.md')" "$T/st"
}
@test "hubagents AC3: upgrade 失敗 → CLAUDE.md 原樣還原（進版控的與未追蹤的）" {
  local h t; ok init shop; old_claude
  printf '#!/bin/sh\nexit 1\n' > "$P/.git/hooks/pre-commit"; chmod +x "$P/.git/hooks/pre-commit"
  h=$(git -C "$P" rev-parse HEAD); t=$(tree "$P"); newer
  code 1 upgrade shop "$UP"; [ "$(tree "$P")" = "$t" ]; [ "$(git -C "$P" rev-parse HEAD)" = "$h" ]; clean "$P"
  rm "$P/.git/hooks/pre-commit"; git -C "$P" rm -q --cached CLAUDE.md; git -C "$P" commit -q -m untrack
  printf '#!/bin/sh\nexit 1\n' > "$P/.git/hooks/pre-commit"; chmod +x "$P/.git/hooks/pre-commit"
  t=$(tree "$P"); code 1 upgrade shop "$UP"; [ "$(tree "$P")" = "$t" ]
}
@test "hubagents AC3: CLAUDE.md 有未 commit 的改動（含只 staged）→ upgrade 與 install.sh 不刪、只提醒" {
  local how sum; ok init shop; old_claude; newer
  for how in unstaged staged cached; do
    case "$how" in
      unstaged) printf '@AGENTS.md\n\n' > "$P/CLAUDE.md";;
      staged) printf '@AGENTS.md\n\n' > "$P/CLAUDE.md"; git -C "$P" add CLAUDE.md; printf '@AGENTS.md\n' > "$P/CLAUDE.md";;
      cached) git -C "$P" rm -q --cached CLAUDE.md;;
    esac
    sum=$(cksum "$P/CLAUDE.md")
    run bash "$P/.dkbo/install.sh"; [ "$status" -eq 0 ]; [ "$(cksum "$P/CLAUDE.md")" = "$sum" ] || { echo "$how：被動了"; false; }
    [ "$(claude_lines)" -eq 1 ]; has '沒有移除 CLAUDE.md'
    if [ "$how" != unstaged ]; then git -C "$P" reset -q HEAD -- CLAUDE.md; git -C "$P" checkout -q HEAD -- CLAUDE.md; fi
  done
  printf '@AGENTS.md\n\n' > "$P/CLAUDE.md"; sum=$(cksum "$P/CLAUDE.md")
  ok upgrade shop "$UP"; [ "$(cksum "$P/CLAUDE.md")" = "$sum" ]; has '沒有移除 CLAUDE.md'
  [ "$(git -C "$P" status --porcelain)" = " M CLAUDE.md" ]
}
@test "hubagents AC3: 手動重跑 install.sh 移除已進版控的 CLAUDE.md → 提醒自己 commit" {
  ok init shop; old_claude
  run bash "$P/.dkbo/install.sh"; [ "$status" -eq 0 ]; [ ! -e "$P/CLAUDE.md" ]
  [ "$(claude_lines)" -eq 1 ]; has '手動執行的話，請自己 commit 這個刪除'
  [ "$(git -C "$P" status --porcelain)" = " D CLAUDE.md" ]
}
@test "hubagents AC4: upgrade 不動有內容的或 symlink 的 CLAUDE.md，輸出看得到提醒" {
  local sum; ok init shop; ok init blog; old_claude $'# 我的\n@AGENTS.md'
  ln -sfn AGENTS.md "$DK_WS/blog/CLAUDE.md"; git -C "$DK_WS/blog" add CLAUDE.md; git -C "$DK_WS/blog" commit -q -m link
  sum=$(cksum "$P/CLAUDE.md"); newer; ok upgrade "$UP"
  [ "$(cksum "$P/CLAUDE.md")" = "$sum" ]; [ "$(readlink "$DK_WS/blog/CLAUDE.md")" = AGENTS.md ]
  [ "$(claude_lines)" -eq 2 ]; has '併進 AGENTS.md'; has '.dkbo/README.md'; clean "$P"; clean "$DK_WS/blog"
}
@test "hubagents AC6: init／add／upgrade／check 不動底下 repo 的 AGENTS.md、CLAUDE.md，沒有的不生出來" {
  local sums; ok init shop; mkrepo web; mkrepo api
  printf '@AGENTS.md\n' > "$SRC/web/CLAUDE.md"; echo '# web rules' > "$SRC/web/AGENTS.md"
  git -C "$SRC/web" add -A; git -C "$SRC/web" commit -q -m rules
  sums=$(cd "$SRC/web" && cksum AGENTS.md CLAUDE.md)
  ok add shop "$SRC/web" --move "$WORDS"; git clone -q --bare "$SRC/api" "$SRC/api.git"; ok add shop "$SRC/api.git"
  newer; ok upgrade shop "$UP"; run ws check shop
  [ "$(cd "$P/web" && cksum AGENTS.md CLAUDE.md)" = "$sums" ]; clean "$P/web"
  [ ! -e "$P/api/AGENTS.md" ]; [ ! -e "$P/api/CLAUDE.md" ]; clean "$P/api"
}
@test "hubagents AC6: repo 自帶 CLAUDE.md，員工首段提示仍指名主樹 .dkbo 的角色檔、PROTOCOL.md、PROJECT.md" {
  ok init shop; mkrepo web; echo '# web 自己的規則' > "$SRC/web/CLAUDE.md"; git -C "$SRC/web" add -A; git -C "$SRC/web" commit -q -m rules
  git clone -q --bare "$SRC/web" "$SRC/web.git"; ok add shop "$SRC/web.git"
  (
    export DK_ROOT="$P/.dkbo" PROJECT="$P" WORKTREE_PATH="$P/.worktrees/login/hub"
    d=$(fixture_task login 登入); wt="$P/.worktrees/login/web"
    git -C "$P/web" worktree add -q -b dk/login "$wt"
    echo "web $P/web $wt $(git -C "$P/web" rev-parse HEAD)" >> "$d/.repos"
    fixture_brief "$d"; sed -i 's#^| backend | src/api/\*\* |#| backend | web:src/api/** |#' "$d/brief.md"
    "$DK_ROOT/bin/dk-spawn" backend
  )
  grep -q -- "--cwd $P/.worktrees/login/web " "$HERDR_STUB_LOG"   # pane 開在 repo，入口檔是 repo 自己的
  p=$(grep '^agent prompt login-backend' "$HERDR_STUB_LOG")
  for f in roles/backend.md PROTOCOL.md PROJECT.md; do [[ "$p" == *"$P/.dkbo/$f"* ]] || { echo "首段提示沒有 $f：$p"; false; }; done
}
@test "hubagents AC7: 產品資料夾與總目錄的三種檔各列一行（完整路徑與原因），exit 3" {
  local f; check_home; ok init shop; ok check shop
  mkdir -p "$P/.claude" "$DK_WS/.claude"
  for f in "$P/CLAUDE.md" "$P/.claude/CLAUDE.md" "$P/CLAUDE.local.md" "$DK_WS/CLAUDE.md" "$DK_WS/.claude/CLAUDE.md" "$DK_WS/CLAUDE.local.md"; do
    echo x > "$f"; code 3 check shop
    grep -F "shop：$f " <<< "$output" | grep -q 'AGENTS.md' || { echo "沒列 $f"; echo "$output"; false; }
    rm "$f"
  done
  echo x > "$DK_WS/CLAUDE.md"; echo x > "$P/CLAUDE.local.md"; code 3 check shop
  [ "$(grep -c '不讀 AGENTS.md' <<< "$output")" -eq 2 ]
}
@test "hubagents AC7: 總目錄恰好是 HOME 時，使用者層的 ~/.claude/CLAUDE.md 不列" {
  check_home; export DK_WS="$HOME"; ok init shop; echo x > "$HOME/.claude/CLAUDE.md"
  ok check shop
  echo x > "$HOME/CLAUDE.md"; code 3 check shop; has "$HOME/CLAUDE.md "; [[ "$output" != *"$HOME/.claude/CLAUDE.md"* ]]
}
@test "hubagents AC7: 使用者層已設 claude-md-and-agents-md（兩個外掛 id 任一）→ 不列" {
  local id; check_home; ok init shop; echo x > "$P/CLAUDE.md"; echo x > "$DK_WS/CLAUDE.local.md"
  for id in cc-plugin-agents-md@builtin agents-md@builtin; do
    printf '{"pluginConfigs":{"%s":{"options":{"instructionFiles":"claude-md-and-agents-md"}}}}\n' "$id" > "$HOME/.claude/settings.json"
    ok check shop
  done
}
@test "hubagents AC7: settings.json 不合法、值不同、放在別的鍵 → 當成沒設" {
  local body; check_home; ok init shop; echo x > "$P/CLAUDE.md"
  code 3 check shop   # 沒有 settings.json
  for body in 'not json' '{"instructionFiles":"claude-md-and-agents-md"}' '{"pluginConfigs":"x"}' \
    '{"pluginConfigs":{"agents-md@builtin":{"options":{"instructionFiles":"claude-md"}}}}' \
    '{"pluginConfigs":{"agents-md@builtin":{"options":{"instructionFiles":"claude-md-and-agents-md"}}}} garbage'; do
    printf '%s\n' "$body" > "$HOME/.claude/settings.json"; code 3 check shop; has "$P/CLAUDE.md "
  done
}
@test "hubagents AC7: DK_REPOS 空的產品不列" {
  check_home; ok init app; sed -i 's/^DK_REPOS="[^"]*"/DK_REPOS=""/; s/^DK_TEST_CMD="[^"]*"/DK_TEST_CMD="true"/' "$DK_WS/app/.dkbo/settings.env"
  git -C "$DK_WS/app" commit -qam x; echo x > "$DK_WS/app/CLAUDE.md"; echo x > "$DK_WS/CLAUDE.md"
  ok check app
}
@test "hubagents AC8: 資料夾 web-admin 手動以 web_admin=web-admin 加進來 → check 沒有問題" {
  check_home; ok init shop; mkrepo web-admin; git clone -q "$SRC/web-admin" "$P/web-admin"
  sed -i 's/^DK_REPOS="[^"]*"/DK_REPOS="hub=. web_admin=web-admin"/' "$P/.dkbo/settings.env"
  echo 'DK_TEST_CMD_web_admin="true"' >> "$P/.dkbo/settings.env"; echo '/web-admin/' >> "$P/.gitignore"
  git -C "$P" commit -qam add; ok check shop; has 'shop：沒有問題'
}
@test "hubagents review: settings.env 有語法錯誤的多 repo 產品，upgrade 不長出 CLAUDE.md 且看得到提醒" {
  ok init shop; sed -i '1i DK_TEST_CMD_x="a "b"' "$P/.dkbo/settings.env"; git -C "$P" commit -qam broken
  newer; ok upgrade shop "$UP"; [ ! -e "$P/CLAUDE.md" ]; [ "$(claude_lines)" -eq 1 ]; has '語法錯誤'; clean "$P"
}
@test "hubagents review: 沒有 HOME（cron、systemd）check 照樣能跑" {
  ok init shop
  run env -u HOME "$DK_ROOT/bin/dk-ws" check shop; [ "$status" -eq 0 ] || { echo "$output"; false; }; has 'shop：沒有問題'
  mkdir -p "$DK_WS/.claude"; echo x > "$DK_WS/.claude/CLAUDE.md"
  run env -u HOME "$DK_ROOT/bin/dk-ws" check shop; [ "$status" -eq 3 ] || { echo "$output"; false; }; has "$DK_WS/.claude/CLAUDE.md "
}
