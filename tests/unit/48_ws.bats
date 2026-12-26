load ../helpers
# dk-ws：產品資料夾。ws 根、來源 repo 與 remote 全在 $BATS_TEST_TMPDIR，不碰家目錄、不連網。
# 來源不能放在 $PROJECT 底下：那裡有 .dkbo/，會被當成「在別的產品底下」。
setup() {
  setup_project
  T=$(cd "$BATS_TEST_TMPDIR" && pwd -P)
  export DK_WS="$T/ws" GIT_CONFIG_GLOBAL="$T/gitconfig" GIT_CONFIG_NOSYSTEM=1
  git config --global user.name t; git config --global user.email t@t; git config --global init.defaultBranch main
  P="$DK_WS/shop"; SRC="$T/src"; mkdir -p "$SRC"
  WORDS="把它搬進去吧"
  agents_at "$T/elsewhere"
}
teardown() {
  if [ -n "${BG:-}" ]; then kill "$BG" 2>/dev/null || true; fi
  teardown_project
}
agents_at() { # CWD — 假 herdr 的 agent list 只有一個在這個 cwd 的 agent
  jq -n --arg c "$1" '{id: "x", result: {agents: [{agent: "claude", name: "someone", agent_status: "idle", pane_id: "wB:p9", cwd: $c}]}}' \
    > "$HERDR_STUB_RESPONSES/agent_list.json"
}
ws() { "$DK_ROOT/bin/dk-ws" "$@"; }
ok() { run ws "$@"; [ "$status" -eq 0 ] || { echo "dk-ws $* → $status"; echo "$output"; return 1; }; }
code() { local want="$1"; shift; run ws "$@"; [ "$status" -eq "$want" ] || { echo "dk-ws $* → $status（要 $want）"; echo "$output"; return 1; }; }
has() { [[ "$output" == *"$1"* ]] || { echo "輸出沒有「$1」："; echo "$output"; return 1; }; }
mkrepo() { # NAME — $SRC/NAME，一個有 commit 的 git 倉
  git init -q "$SRC/$1"; echo v1 > "$SRC/$1/a.txt"; echo 'ign/' > "$SRC/$1/.gitignore"
  git -C "$SRC/$1" add -A; git -C "$SRC/$1" commit -q -m base
}
setting() { ( unset "${!DK_@}"; . "$1/.dkbo/settings.env"; eval "printf '%s' \"\${$2:-}\"" ); }
clean() { [ -z "$(git -C "$1" status --porcelain)" ] || { git -C "$1" status --porcelain; return 1; }; }
running_task() { # PRODUCT_DIR
  mkdir -p "$1/.dkbo/tasks/2026-01-01-cart"
  echo 'DK_DISPLAY="購物車"' > "$1/.dkbo/tasks/2026-01-01-cart/.task.env"
  echo '| 2026-01-01 | 購物車 | task | running | - |' >> "$1/.dkbo/tasks/INDEX.md"
}
tree() { ( cd "$1" && find . -path ./.git -prune -o -type f -print | LC_ALL=C sort | xargs -d '\n' cksum ); }

# --- AC4：init ------------------------------------------------------------------
@test "AC4: init 建出主 repo：只有發佈內容、設定寫好、做了第一個 commit、git status 是空的" {
  echo '- 機密決策' >> "$DK_ROOT/decisions.md"; echo '- 機密事實' >> "$DK_ROOT/PROJECT.md"
  echo 'DK_TEST_CMD="secret"' >> "$DK_ROOT/settings.env"; mkdir -p "$DK_ROOT/tasks/2026-01-01-old"; echo x > "$DK_ROOT/tasks/2026-01-01-old/brief.md"
  echo x > "$DK_ROOT/.sessions/pending.log"
  ok init shop --display "我的 商店"
  [ "$(setting "$P" DK_PRODUCT)" = "我的 商店" ]; [ "$(setting "$P" DK_REPOS)" = "hub=." ]; [ -z "$(setting "$P" DK_TEST_CMD)" ]
  clean "$P"; [ "$(git -C "$P" rev-list --count HEAD)" -eq 1 ]
  [[ "$(git -C "$P" log -1 --format=%s)" == "dk-ws init: "* ]]
  [ -f "$P/README.md" ]; [ -x "$P/.dkbo/bin/dk-ws" ]; [ -L "$P/.claude/skills/dkbo-run" ]
  grep -qx '.claude/skills/' "$P/.gitignore"; grep -qx '.agents/' "$P/.gitignore"
  cmp "$P/.dkbo/decisions.md" "$DK_ROOT/templates/seed/decisions.seed.md"
  cmp "$P/.dkbo/PROJECT.md" "$DK_ROOT/templates/seed/PROJECT.seed.md"
  [ ! -e "$P/.dkbo/tasks/2026-01-01-old" ]; [ ! -e "$P/.dkbo/.sessions/pending.log" ]
  git -C "$P" ls-files > "$T/ls"; grep -qx '.dkbo/settings.env' "$T/ls"; refute_grep '^\.claude/' "$T/ls"
  [ "$(ls -A "$DK_WS")" = shop ]   # 沒留下暫存
  # 建出來的產品，多 repo 的既有檢查要認得
  ( unset "${!DK_@}"; . "$P/.dkbo/lib/common.sh"; . "$DK_ROOT/lib/repos.sh"; dk_settings; dk_repos_check )
}
@test "AC4: init 沒給顯示名就用產品名；已存在、名字不合、顯示名有引號、員工、ws 根含空白 → exit 2 不動" {
  ok init shop; [ "$(setting "$P" DK_PRODUCT)" = shop ]
  local before; before=$(tree "$P"); code 2 init shop; [ "$(tree "$P")" = "$before" ]
  mkdir "$DK_WS/taken"; code 2 init taken; [ -z "$(ls -A "$DK_WS/taken")" ]
  ln -s /nonexistent "$DK_WS/dangling"; code 2 init dangling
  for n in Shop 1a a_b ../x a/b '' "$(printf 'a%.0s' {1..32})"; do code 2 init "$n"; done
  code 2 init web --display 'a"b'; code 2 init web --display '$(id)'; code 2 init web --display ' '; code 2 init web --bogus
  DK_AGENT=x-backend code 2 init web
  DK_WS="$T/w s" code 2 init web; [ ! -e "$T/w s" ]
  [ ! -e "$DK_WS/web" ]
}
@test "AC4: init 失敗（herdr 太舊、commit 不成）→ exit 1，不留下半個產品" {
  HERDR_STUB_VERSION=0.8.0 code 1 init shop; [ ! -e "$P" ]
  git config --global --unset user.name; git config --global --unset user.email; git config --global user.useConfigOnly true
  code 1 init shop; [ ! -e "$P" ]; [ -z "$(ls -A "$DK_WS")" ]
}

# --- AC5：add -------------------------------------------------------------------
@test "AC5: add 本機 bare 倉與 file:// → clone，寫 DK_REPOS 與 .gitignore、commit、印要補的鍵" {
  ok init shop; mkrepo web; git clone -q --bare "$SRC/web" "$SRC/web.git"; git clone -q --bare "$SRC/web" "$SRC/my-api.git"
  ok add shop "$SRC/web.git"; has DK_TEST_CMD_web; has DK_SETUP_CMD_web
  [ "$(setting "$P" DK_REPOS)" = "hub=. web=web" ]; grep -qx '/web/' "$P/.gitignore"; [ "$(cat "$P/web/a.txt")" = v1 ]; clean "$P"
  [ -d "$SRC/web.git" ]
  code 2 add shop "file://$SRC/my-api.git"; has --name; [ ! -e "$P/my-api" ]
  ok add shop "file://$SRC/my-api.git" --name api
  [ "$(setting "$P" DK_REPOS)" = "hub=. web=web api=api" ]; clean "$P"
  ( unset "${!DK_@}"; . "$P/.dkbo/lib/common.sh"; . "$DK_ROOT/lib/repos.sh"; dk_settings; dk_repos_check )
}
@test "AC5: add 的名字與目的地：hub、重複、含 -、已存在、來源不存在 → exit 2，什麼都不變" {
  ok init shop; mkrepo web; git clone -q --bare "$SRC/web" "$SRC/web.git"; ok add shop "$SRC/web.git"
  mkdir "$P/docs"; echo mine > "$P/docs/x"; local before; before=$(git -C "$P" rev-parse HEAD)
  code 2 add shop "$SRC/web.git"; code 2 add shop "$SRC/web.git" --name hub; code 2 add shop "$SRC/web.git" --name a-b
  code 2 add shop "$SRC/web.git" --name docs; [ "$(cat "$P/docs/x")" = mine ]
  code 2 add shop "$SRC/nope"; code 2 add nope "$SRC/web.git" --name b; code 2 add shop; code 2 add shop "$SRC/web.git" --name
  mkdir "$SRC/a b"; code 2 add shop "$SRC/a b" --name b --move "$WORDS"; has 空白
  DK_AGENT=x-backend code 2 add shop "$SRC/web.git" --name b
  code 1 add shop "file://$SRC/nope.git" --name b; [ ! -e "$P/b" ]
  [ "$(git -C "$P" rev-parse HEAD)" = "$before" ]; [ "$(setting "$P" DK_REPOS)" = "hub=. web=web" ]
}
@test "AC5: 產品有進行中的任務、佇列或雜務 → add exit 2" {
  ok init shop; mkrepo web; git clone -q --bare "$SRC/web" "$SRC/web.git"
  mkdir -p "$P/.dkbo/.sessions/chores"; echo x > "$P/.dkbo/.sessions/chores/chore-it-1"; code 2 add shop "$SRC/web.git"; has 雜務
  rm "$P/.dkbo/.sessions/chores/chore-it-1"
  mkdir -p "$P/.dkbo/.sessions/queue/x"; echo held > "$P/.dkbo/.sessions/queue/x/state"; code 2 add shop "$SRC/web.git"; has 佇列
  rm -r "$P/.dkbo/.sessions/queue"; running_task "$P"; code 2 add shop "$SRC/web.git"; has cart; [ ! -e "$P/web" ]
}
@test "AC5: 本機資料夾沒有 --move 就拒絕；原話不合格拒絕" {
  ok init shop; mkrepo web
  code 2 add shop "$SRC/web"; has --move
  for w in '' '好' '1A 2B' $'搬吧\n全部'; do code 2 add shop "$SRC/web" --move "$w"; done
  [ -d "$SRC/web/.git" ]; [ ! -e "$P/web" ]
}
@test "AC5: --move 原樣保留未 commit、未追蹤、gitignore 的檔與 stash" {
  ok init shop; mkrepo web; local s="$SRC/web" d="$P/web" head
  echo st >> "$s/a.txt"; git -C "$s" stash -q
  echo v2 >> "$s/a.txt"; echo staged > "$s/s.txt"; git -C "$s" add s.txt; echo new > "$s/n.txt"; mkdir "$s/ign" "$s/.dkbo"; echo i > "$s/ign/i"; echo mine > "$s/.dkbo/own"
  git -C "$s" checkout -q -b feat; head=$(git -C "$s" rev-parse HEAD); local st; st=$(git -C "$s" status --porcelain --ignored)
  ok add shop "$s" --move "$WORDS"; has 自己的
  [ ! -e "$s" ]; [ "$(git -C "$d" rev-parse HEAD)" = "$head" ]; [ "$(git -C "$d" symbolic-ref --short HEAD)" = feat ]
  [ "$(git -C "$d" status --porcelain --ignored)" = "$st" ]; [ "$(cat "$d/ign/i")" = i ]; [ "$(cat "$d/.dkbo/own")" = mine ]
  [ "$(git -C "$d" stash list | wc -l)" -eq 1 ]; clean "$P"; [ "$(setting "$P" DK_REPOS)" = "hub=. web=web" ]
}
@test "AC5: --move 帶 linked worktree（裡面與外面各一）→ 搬完都能用" {
  ok init shop; mkrepo web; local s="$SRC/web"
  git -C "$s" worktree add -q -b in "$s/.wt/in"; git -C "$s" worktree add -q -b out "$SRC/web-out"; echo d >> "$SRC/web-out/a.txt"
  ok add shop "$s" --move "$WORDS"
  [ "$(git -C "$P/web/.wt/in" symbolic-ref --short HEAD)" = in ]
  [ "$(git -C "$SRC/web-out" status --porcelain)" = " M a.txt" ]
  [ "$(cd "$(git -C "$SRC/web-out" rev-parse --git-common-dir)" && pwd -P)" = "$P/web/.git" ]
  git -C "$P/web" worktree list > "$T/l"; grep -q "^$P/web/.wt/in " "$T/l"; grep -q "^$SRC/web-out " "$T/l"; refute_grep prunable "$T/l"
}
refused() { # 說明關鍵字 來源 — --move 要 exit 2、來源還在、產品沒變
  code 2 add shop "$2" --name web --move "$WORDS"; has "$1"; [ -e "$2" ]; [ ! -e "$P/web" ]; [ "$(setting "$P" DK_REPOS)" = "hub=." ]
}
@test "AC5: --move 的前置：不是倉根、linked worktree、在別的產品底下、做到一半的 merge／rebase" {
  ok init shop; ok init other; mkrepo web; mkdir "$SRC/plain" "$SRC/web/sub"
  refused 倉根 "$SRC/plain"; refused 倉根 "$SRC/web/sub"
  git -C "$SRC/web" worktree add -q -b wt "$SRC/wt"; refused worktree "$SRC/wt"
  ln -s "$SRC/web" "$SRC/link"; refused 符號連結 "$SRC/link"
  mkrepo inner; mv "$SRC/inner" "$DK_WS/other/inner"; refused 產品 "$DK_WS/other/inner"; refused 產品 "$DK_WS/other"
  local m; for m in MERGE_HEAD CHERRY_PICK_HEAD; do git -C "$SRC/web" rev-parse HEAD > "$SRC/web/.git/$m"; refused 做到一半 "$SRC/web"; rm "$SRC/web/.git/$m"; done
  mkdir "$SRC/web/.git/rebase-merge"; refused 做到一半 "$SRC/web"
}
@test "AC5: --move 的前置：有 agent 或程式在底下、herdr 不在、不同檔案系統" {
  ok init shop; mkrepo web; mkdir "$SRC/web/sub"
  agents_at "$SRC/web/sub"; refused someone "$SRC/web"
  agents_at "$SRC/web-else"   # 只是前綴相同，不算
  HERDR_STUB_FAIL="agent list" refused herdr "$SRC/web"
  echo 'not json' > "$HERDR_STUB_RESPONSES/agent_list.json"; refused herdr "$SRC/web"
  agents_at /
  if [ -d /proc/self/cwd ]; then
    ( cd "$SRC/web/sub" && exec sleep 60 ) 3>&- & BG=$!
    sleep 0.3; refused "$BG" "$SRC/web"; kill "$BG"; wait "$BG" 2>/dev/null || true; BG=""
  fi
  mkdir "$T/bin"; printf '#!/bin/sh\nfor a; do :; done\ncase "$a" in */src/web) echo 1;; *) echo 2;; esac\n' > "$T/bin/stat"; chmod +x "$T/bin/stat"
  PATH="$T/bin:$PATH" refused 檔案系統 "$SRC/web"
  ok add shop "$SRC/web" --move "$WORDS"
}
@test "AC5: 搬了之後對不上或主 repo commit 不成 → 搬回去、exit 1、設定不變" {
  ok init shop; mkrepo web; echo n > "$SRC/web/n.txt"; local st before; st=$(git -C "$SRC/web" status --porcelain); before=$(git -C "$P" rev-parse HEAD)
  printf '#!/bin/sh\nexit 1\n' > "$P/.git/hooks/pre-commit"; chmod +x "$P/.git/hooks/pre-commit"
  code 1 add shop "$SRC/web" --move "$WORDS"
  [ "$(git -C "$SRC/web" status --porcelain)" = "$st" ]; [ ! -e "$P/web" ]; clean "$P"; [ "$(git -C "$P" rev-parse HEAD)" = "$before" ]
  git clone -q --bare "$SRC/web" "$SRC/web.git"; code 1 add shop "$SRC/web.git"; [ ! -e "$P/web" ]; clean "$P"; [ -d "$SRC/web.git" ]
  rm "$P/.git/hooks/pre-commit"
  mkdir "$T/bin"; printf '#!/bin/sh\n/bin/mv "$@" && { [ ! -d "%s" ] || echo x > "%s/extra"; }\n' "$P/web" "$P/web" > "$T/bin/mv"; chmod +x "$T/bin/mv"
  PATH="$T/bin:$PATH" code 1 add shop "$SRC/web" --move "$WORDS"; has 搬回
  [ -f "$SRC/web/n.txt" ]; [ ! -e "$P/web" ]; [ "$(setting "$P" DK_REPOS)" = "hub=." ]; clean "$P"
}
@test "AC5: 主 repo 的設定有未 commit 的改動、或是例外形態（DK_REPOS 空）→ add exit 2" {
  ok init shop; mkrepo web; git clone -q --bare "$SRC/web" "$SRC/web.git"
  echo '# x' >> "$P/.dkbo/settings.env"; code 2 add shop "$SRC/web.git"; has commit; git -C "$P" checkout -q .dkbo/settings.env
  sed -i 's/^DK_REPOS="[^"]*"/DK_REPOS=""/' "$P/.dkbo/settings.env"; git -C "$P" commit -qam x
  code 2 add shop "$SRC/web.git"; has DK_REPOS; [ ! -e "$P/web" ]
}

# --- AC6：list、check -------------------------------------------------------------
@test "AC6: list 一個產品一列：版本、repo 數、進行中任務、待決數、佇列；沒有產品也 exit 0" {
  ok; has 沒有產品; [ ! -e "$DK_WS" ]
  ok init shop --display 商店; ok init blog; mkdir "$DK_WS/junk"
  mkrepo web; git clone -q --bare "$SRC/web" "$SRC/web.git"; ok add shop "$SRC/web.git"
  running_task "$P"
  printf '%s\n' '{"op":"add","n":1,"q":"a"}' '{"op":"add","n":2,"q":"b"}' '{"op":"answer","n":1}' '壞行' > "$P/.dkbo/.sessions/pending.log"
  ok list; local v; v=$(cat "$DK_ROOT/VERSION")
  grep -qx "$(printf 'shop\t商店\t%s\t1\tcart\t1\t否' "$v")" <<< "$output" || { echo "$output"; false; }
  grep -qx "$(printf 'blog\tblog\t%s\t0\t—\t0\t否' "$v")" <<< "$output" || { echo "$output"; false; }
  [ "$(wc -l <<< "$output")" -eq 3 ]
  local a="$output"; ok; [ "$output" = "$a" ]
  DK_AGENT=x ok list
}
@test "BOSS 的 .boss/（就算裡面有 .dkbo）不當成產品" {
  ok init shop; mkdir -p "$DK_WS/.boss/.dkbo/bin"; echo 0.0.1 > "$DK_WS/.boss/.dkbo/VERSION"
  ok list; [ "$(wc -l <<< "$output")" -eq 2 ]; [[ "$output" != *boss* ]]; run ws check; [[ "$output" != *boss* ]]
}
@test "AC6: 佇列執行器活著 → list 印「是」" {
  ok init shop; printf '#!/bin/sh\nsleep 60\n' > "$T/dk-queue"; chmod +x "$T/dk-queue"
  "$T/dk-queue" --runner 3>&- & BG=$!
  echo "$BG" > "$P/.dkbo/.sessions/queue.pid"; ok list; has "$(printf '\t是')"; code 2 upgrade shop; pkill -P "$BG" || true
}
@test "AC6: check 沒問題 exit 0；各種問題都點名、exit 3；全程不寫任何檔" {
  ok init shop; mkrepo web; git clone -q --bare "$SRC/web" "$SRC/web.git"; ok add shop "$SRC/web.git"
  code 3 check shop; has DK_TEST_CMD_web
  echo 'DK_TEST_CMD_web="true"' >> "$P/.dkbo/settings.env"; git -C "$P" commit -qam cmd
  ok check shop; ok check
  # 任務記憶與未追蹤的檔不算不乾淨
  echo x >> "$P/.dkbo/tasks/INDEX.md"; echo x >> "$P/.dkbo/decisions.md"; echo x > "$P/new.txt"; echo x > "$P/web/new.txt"; ok check shop
  echo x >> "$P/README.md"; code 3 check shop; has 不乾淨; git -C "$P" checkout -q README.md
  echo x >> "$P/web/a.txt"; code 3 check shop; has web; has 不乾淨; git -C "$P/web" checkout -q a.txt
  git -C "$P/web" checkout -q --detach; code 3 check shop; has detached; git -C "$P/web" checkout -q main
  sed -i '/^\/web\/$/d' "$P/.gitignore"; git -C "$P" commit -qam i; code 3 check shop; has .gitignore; echo /web/ >> "$P/.gitignore"; git -C "$P" commit -qam i2
  git init -q "$P/api"; code 3 check shop; has api; rm -r "$P/api/.git"; ok check shop
  mv "$P/web" "$T/away"; code 3 check shop; has web; mv "$T/away" "$P/web"
  echo 0.1.0 > "$P/.dkbo/VERSION"; git -C "$P" commit -qam old; code 3 check shop; has 0.1.0
  local before idx; before=$(tree "$DK_WS"); idx=$(cksum "$P/.git/index" "$P/web/.git/index"); code 3 check
  [ "$(tree "$DK_WS")" = "$before" ]; [ "$(cksum "$P/.git/index" "$P/web/.git/index")" = "$idx" ]
  code 2 check nope; code 2 check shop blog
}
@test "AC6: 例外形態（程式 repo 自帶 .dkbo、DK_REPOS 空）→ list 與 check 認得" {
  ok init app; sed -i 's/^DK_REPOS="[^"]*"/DK_REPOS=""/; s/^DK_TEST_CMD="[^"]*"/DK_TEST_CMD="true"/' "$DK_WS/app/.dkbo/settings.env"; git -C "$DK_WS/app" commit -qam x
  git init -q "$DK_WS/app/vendor"
  ok check app; ok list; has "$(printf 'app\tapp\t')"
  code 2 remote app "推上去吧"; has DK_REPOS
}
@test "AC6: 設定裡的萬用字元不展開" {
  ok init shop; sed -i 's/^DK_REPOS="[^"]*"/DK_REPOS="hub=. *=*"/' "$P/.dkbo/settings.env"; code 3 check shop; has '「*」'
}

# --- AC7：upgrade ---------------------------------------------------------------
newer() { # 把執行 dk-ws 的 .dkbo 變成新版：改一支 bin、一個角色、加一個檔與一個鍵、拿掉一個檔
  echo 99.0.0 > "$DK_ROOT/VERSION"; echo '# v99' >> "$DK_ROOT/bin/dk-whoami"; echo v99 >> "$DK_ROOT/roles/qa.md"; echo v99 >> "$DK_ROOT/roles/pm.md"
  echo n > "$DK_ROOT/lib/brandnew.sh"; echo 'DK_BRANDNEW="7"   # 新鍵' >> "$DK_ROOT/templates/seed/settings.seed.env"
  rm "$DK_ROOT/status-schema.md" "$DK_ROOT/methods/debugging.md"
}
UP="全部更新到新版"
@test "AC7: upgrade 換發佈內容、保留專案檔與改過的角色、處理移除的檔、列新鍵、commit" {
  ok init shop
  echo 我的 >> "$P/.dkbo/roles/qa.md"; echo c > "$P/.dkbo/roles/translator.md"; echo 改 >> "$P/.dkbo/methods/debugging.md"; echo d >> "$P/.dkbo/decisions.md"
  git -C "$P" add -A; git -C "$P" commit -qm mine; echo 未commit >> "$P/.dkbo/tasks/BACKLOG.md"; echo s > "$P/.dkbo/.sessions/keep"
  local set; set=$(cat "$P/.dkbo/settings.env")
  echo '# 我改的' >> "$P/.dkbo/lib/title.sh"; git -C "$P" commit -qm lib -- .dkbo/lib/title.sh
  newer; ok upgrade shop "$UP"
  has '改過、已換成新版，舊版在 git：.dkbo/lib/title.sh'; cmp "$P/.dkbo/lib/title.sh" "$DK_ROOT/lib/title.sh"
  [ "$(cat "$P/.dkbo/VERSION")" = 99.0.0 ]; cmp "$P/.dkbo/bin/dk-whoami" "$DK_ROOT/bin/dk-whoami"; [ -f "$P/.dkbo/lib/brandnew.sh" ]; cmp "$P/.dkbo/roles/pm.md" "$DK_ROOT/roles/pm.md"
  [ "$(tail -1 "$P/.dkbo/roles/qa.md")" = 我的 ]; has roles/qa.md; [ -f "$P/.dkbo/roles/translator.md" ]
  [ ! -e "$P/.dkbo/status-schema.md" ]; [ -f "$P/.dkbo/methods/debugging.md" ]; has methods/debugging.md
  has 'DK_BRANDNEW="7"'; [ "$(cat "$P/.dkbo/settings.env")" = "$set" ]; [ "$(tail -1 "$P/.dkbo/decisions.md")" = d ]; [ -f "$P/.dkbo/.sessions/keep" ]
  [ "$(git -C "$P" status --porcelain)" = " M .dkbo/tasks/BACKLOG.md" ]; [[ "$(git -C "$P" log -1 --format=%s)" == "dk-ws upgrade: "* ]]
}
@test "AC7: 連升兩次，上次留下的改過角色、自訂角色與被移除的檔仍然留著" {
  ok init shop; echo 我的 >> "$P/.dkbo/roles/qa.md"; echo c > "$P/.dkbo/roles/translator.md"; echo 改 >> "$P/.dkbo/methods/debugging.md"; git -C "$P" add -A; git -C "$P" commit -qm mine
  newer; ok upgrade shop "$UP"
  echo 99.1.0 > "$DK_ROOT/VERSION"; echo v991 >> "$DK_ROOT/roles/qa.md"; echo v991 >> "$DK_ROOT/roles/pm.md"; ok upgrade shop "$UP"
  [ "$(tail -1 "$P/.dkbo/roles/qa.md")" = 我的 ]; has roles/qa.md; [ -f "$P/.dkbo/roles/translator.md" ]; [ -f "$P/.dkbo/methods/debugging.md" ]
  cmp "$P/.dkbo/roles/pm.md" "$DK_ROOT/roles/pm.md"
}
@test "AC7: 人刪掉的角色不補回來；連升兩次也一樣" {
  ok init shop; git -C "$P" rm -q .dkbo/roles/pm.md; git -C "$P" commit -qm "不用 pm"
  newer; ok upgrade shop "$UP"; [ ! -e "$P/.dkbo/roles/pm.md" ]; has roles/pm.md
  echo 99.1.0 > "$DK_ROOT/VERSION"; ok upgrade shop "$UP"; [ ! -e "$P/.dkbo/roles/pm.md" ]
}
@test "AC7: 用某個產品自己的 dk-ws 去更新別的產品 → 它自訂與改過的角色不會帶過去" {
  ok init shop; ok init blog; echo 我的 >> "$P/.dkbo/roles/qa.md"; echo c > "$P/.dkbo/roles/translator.md"; git -C "$P" add -A; git -C "$P" commit -qm mine
  echo 98.0.0 > "$DK_ROOT/VERSION"; ok upgrade shop "$UP"; echo 98.1.0 > "$P/.dkbo/VERSION"; git -C "$P" commit -qam v
  run "$P/.dkbo/bin/dk-ws" upgrade blog "$UP"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(cat "$DK_WS/blog/.dkbo/VERSION")" = 98.1.0 ]; [ ! -e "$DK_WS/blog/.dkbo/roles/translator.md" ]; cmp "$DK_WS/blog/.dkbo/roles/qa.md" "$DK_ROOT/roles/qa.md"
}
@test "AC7: 找不到基準 → 與新版不同的角色檔當成改過、移除的檔留著，其餘照換" {
  ok init shop; git -C "$P" commit -q --amend -m "手動裝的"; newer; ok upgrade shop "$UP"
  refute cmp -s "$P/.dkbo/roles/pm.md" "$DK_ROOT/roles/pm.md"; has roles/pm.md; has roles/qa.md
  [ -f "$P/.dkbo/status-schema.md" ]; has status-schema.md; [ "$(cat "$P/.dkbo/VERSION")" = 99.0.0 ]; clean "$P"
}
@test "AC7: 目標版本等於或新於來源 → 略過、不降版，檔與 HEAD 都不變" {
  ok init shop; local h t; h=$(git -C "$P" rev-parse HEAD); t=$(tree "$P")
  echo '# x' >> "$DK_ROOT/bin/dk-whoami"; ok upgrade "$UP"; has 略過
  echo 0.0.1 > "$DK_ROOT/VERSION"; ok upgrade shop "$UP"; has 略過
  [ "$(git -C "$P" rev-parse HEAD)" = "$h" ]; [ "$(tree "$P")" = "$t" ]
}
@test "AC7: 有任務在跑、要換的檔有未 commit 改動的產品跳過並列出，其他照升" {
  ok init shop; ok init blog; ok init cms; running_task "$P"; echo x >> "$DK_WS/blog/.dkbo/bin/dk-whoami"
  newer; run ws upgrade "$UP"; [ "$status" -eq 0 ]; has shop; has blog; has dk-whoami
  [ "$(cat "$P/.dkbo/VERSION")" != 99.0.0 ]; [ "$(cat "$DK_WS/blog/.dkbo/VERSION")" != 99.0.0 ]; [ "$(cat "$DK_WS/cms/.dkbo/VERSION")" = 99.0.0 ]
  [ "$(tail -1 "$DK_WS/blog/.dkbo/bin/dk-whoami")" = x ]
}
@test "AC7: 內容與新版不同而沒被 git 追蹤的檔（未追蹤、被 ignore）→ 該產品跳過並列出，檔與 HEAD 不變；內容相同不擋" {
  local f h; ok init shop; newer
  for f in 未追蹤 ignore; do
    echo 我的 > "$P/.dkbo/lib/brandnew.sh"; h=$(git -C "$P" rev-parse HEAD)
    ok upgrade shop "$UP"; has 略過; has lib/brandnew.sh
    [ "$(cat "$P/.dkbo/lib/brandnew.sh")" = 我的 ]; [ "$(git -C "$P" rev-parse HEAD)" = "$h" ]; [ "$(cat "$P/.dkbo/VERSION")" != 99.0.0 ]
    if [ "$f" = 未追蹤 ]; then echo brandnew.sh >> "$P/.gitignore"; git -C "$P" commit -qam ign; fi
  done
  cp "$DK_ROOT/lib/brandnew.sh" "$P/.dkbo/lib/brandnew.sh"; ok upgrade shop "$UP"; [ "$(cat "$P/.dkbo/VERSION")" = 99.0.0 ]
}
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

# --- AC8：remote ----------------------------------------------------------------
gh_setup() { # 假 gh 已登入（帳號 acme）；github.com 的網址轉到本機 bare
  export FAKE_GITHUB="$T/gh" FAKE_GH_AUTH=1; mkdir -p "$FAKE_GITHUB"; ok init shop
  git config --global "url.$FAKE_GITHUB/repos/.insteadOf" https://github.com/
}
rsha() { git --git-dir="$FAKE_GITHUB/repos/$1.git" rev-parse refs/heads/main; }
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

# --- hubagents：多 repo 產品只用 AGENTS.md ------------------------------------------
old_claude() { # [內容] — 舊版 dk-ws 建的產品：CLAUDE.md 已進版控
  printf '%s\n' "${1:-@AGENTS.md}" > "$P/CLAUDE.md"; git -C "$P" add CLAUDE.md; git -C "$P" commit -q --allow-empty -m "old entry"
}
claude_lines() { grep -c 'install\.sh: .*CLAUDE\.md' <<< "$output" || true; }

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

# check 列出擋住 AGENTS.md 的檔；HOME 一律換成暫存目錄
check_home() { export HOME="$T/home"; mkdir -p "$HOME/.claude"; }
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
