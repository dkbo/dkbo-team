# shellcheck shell=bash
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

setup_project() {
  # 繼承來的 DK_* 一律洗掉，再設 harness 自己要的那兩個。
  # common.sh 幾乎每個變數都寫成 ${DK_X:-<預設>}，繼承值優先 —— 只覆寫 DK_ROOT 不夠：
  # DK_PROJECT_ROOT 會留著指向呼叫者的 repo，而 dk-task-new 是 git -C "$DK_PROJECT_ROOT"
  # worktree add。2026-09-19 領導在自己 session 跑 gate c，就這樣在真 repo 建了 7 個
  # worktree 與 8 個分支；員工手動跑全綠，因為員工的 shell 沒 source 過 common.sh。
  # 逐一列舉會隨新變數再度過時，所以整片清 —— 回歸測試在 tests/unit/30_isolation.bats。
  local v
  for v in ${!DK_@}; do unset "$v"; done
  # 子代理模式看的是這幾個：測試結果不能取決於是不是在 Claude Code 裡跑
  unset CLAUDECODE CLAUDE_CODE_REMOTE CLAUDE_CODE_SESSION_ID CLAUDE_CODE_SUBAGENT_MODEL_FORCE CLAUDE_CODE_EFFORT_LEVEL CLAUDE_PROJECT_DIR
  PROJECT="$(mktemp -d)"
  fixture_copy_dkbo "$REPO_ROOT" "$PROJECT/.dkbo"
  chmod +x "$PROJECT"/.dkbo/bin/* 2>/dev/null || true
  # 源碼倉自己的 settings.env 是 dogfood 任務在用的（DK_TEST_CMD=tests/run.sh 給 gate c），
  # fixture 不能原樣繼承：gate c 會在假 worktree 裡跑一個不存在的指令，每條「閘全過」的
  # wave-close 測試都紅。要測 gate c 的測試自己往 settings.env append 一行蓋掉即可。
  # DK_PR_BASE 同理：本倉走 PR 交付，夾具一律當成沒有這回事；要測的自己 append 一行。
  sed -i 's/^DK_TEST_CMD=.*/DK_TEST_CMD=""/; s/^DK_PR_BASE=.*/DK_PR_BASE=""/' "$PROJECT/.dkbo/settings.env"
  git -C "$PROJECT" init -q
  git -C "$PROJECT" config user.name t; git -C "$PROJECT" config user.email t@t
  git -C "$PROJECT" commit -q --allow-empty -m init
  git -C "$PROJECT" branch -M main
  HERDR_STUB_LOG="$PROJECT/.herdr-calls.log"; : > "$HERDR_STUB_LOG"
  HERDR_STUB_RESPONSES="$PROJECT/.herdr-responses"
  cp -r "$REPO_ROOT/tests/stub/responses" "$HERDR_STUB_RESPONSES"
  WORKTREE_PATH="$PROJECT/.worktrees/login"
  sed -i "s#__WORKTREE__#$WORKTREE_PATH#; s#__PROJECT__#$PROJECT#" "$HERDR_STUB_RESPONSES"/*.json
  export HERDR_STUB_LOG HERDR_STUB_RESPONSES PROJECT WORKTREE_PATH
  export PATH="$REPO_ROOT/tests/stub:$REPO_ROOT/tests/stub/cli:$PROJECT/.dkbo/bin:$PATH"
  export HERDR_ENV=1 HERDR_PANE_ID=wB:p1 HERDR_WORKSPACE_ID=wB HERDR_TAB_ID=wB:t1
  export DK_ROOT="$PROJECT/.dkbo"
  # 帳號層 kinds-down（lib/kinds.sh）預設在 $XDG_STATE_HOME/dkbo：測試不得讀寫開發機那一份。
  # XDG_STATE_HOME 也一併指進夾具 —— gate c 會剝掉 DK_*，剝掉之後還是落在夾具裡。
  export DK_ACCOUNT_DIR="$PROJECT/.account-state" XDG_STATE_HOME="$PROJECT/.xdg-state"
  export DK_NO_WATCH=1   # unit tests do not launch the background watcher (Task 9 has one test that unsets this)
  cd "$PROJECT"
}
# 把 SRC_REPO/.dkbo 複製成 DEST_DKBO。tasks/<任務>/ 的 waves/、briefs/、state/ 不帶：那是歷史紀錄，
# 沒有測試讀，卻占大半體積，每條測試都複製的話任務越多越慢。其餘整份複製：worktree 裡未 commit 的 .dkbo/ 改動（含未追蹤的
# 新 bin）照樣進夾具，員工才測得到自己正在寫的東西。複製完再丟掉三類主樹的執行期狀態：
# - .sessions/（gitignore，只追蹤 .gitkeep）：原樣帶進來的話，開發機上一筆未過期的 kinds-down 就讓
#   10_resume 兩條紅 —— 測試結果不能取決於誰的機器、哪一天跑。
# - SRC_REPO 是 git 倉時，.dkbo/tasks/ 底下未追蹤的項目（領導正在跑的任務資料夾，帶 .panes、
#   .task.env）刪掉，追蹤中但與 HEAD 不同（含被刪）的檔還原成 HEAD 版（INDEX.md 多出的那一列等）。
#   例外：tasks/ 底下（含 BACKLOG.md）worktree 未 commit 的改動因此不會進夾具；目前沒有測試讀夾具裡
#   的 BACKLOG 內容，要讀的話得改這裡。
# - 最後一步（git 倉與否都做，在 INDEX 還原成 HEAD 版之後）：凡是夾具裡的進行中任務——tasks/ 底下有 .task.env、其 DK_DISPLAY
#   （`|` 換成 `／`）在夾具 INDEX.md 的狀態欄是 planning 或 running——整個資料夾丟掉。任務資料夾（含
#   .task.env、brief.md）會被記憶 commit 進版控，所以「只丟未追蹤的」擋不住：本倉每個夾具都會帶著
#   一個進行中任務，dk-brief-check 的並跑段就會對它 WARN。INDEX 列不動：夾具的 INDEX 可能有沒有
#   資料夾的 planning／running 列（那一列沒有資料夾，並跑檢查本來就讀不到它）。done／abandoned 的任務照帶。
# 雜務紀錄（tasks/_chores/，留 .gitkeep）不論有沒有進版控都不帶：收尾會把它們 commit，測試卻從零筆雜務算起。
# git 只用不刷新 index 的 plumbing 加 --no-optional-locks：每條測試的 setup 都跑這裡、同波數人並跑，
# 會刷新 index 的 git status／git diff 會搶 .git/index.lock。不是 git 倉就只做複製、清 .sessions/ 與最後一步、不報錯。
fixture_copy_dkbo() { # SRC_REPO DEST_DKBO
  local src="$1" dest="$2" p
  local g=(git --no-optional-locks -C "$src")
  mkdir -p "$dest"
  tar -C "$src/.dkbo" --exclude='./tasks/*/waves' --exclude='./tasks/*/briefs' --exclude='./tasks/*/state' -cf - . | tar -C "$dest" -xmf -
  find "$dest/.sessions" -mindepth 1 -maxdepth 1 -not -name .gitkeep -exec rm -rf {} +
  rm -f "$dest/settings.local.env"   # 這台主機專用的設定：測試結果不能取決於誰的機器
  if "${g[@]}" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    while IFS= read -r -d '' p; do
      rm -rf "${dest:?}/${p#.dkbo/}"
    done < <("${g[@]}" ls-files -z --others --exclude-standard --directory -- .dkbo/tasks)
    while IFS= read -r -d '' p; do
      if "${g[@]}" cat-file -e "HEAD:./$p" 2>/dev/null; then
        mkdir -p "$(dirname "$dest/${p#.dkbo/}")"
        "${g[@]}" show "HEAD:./$p" > "$dest/${p#.dkbo/}"
      else
        rm -f "$dest/${p#.dkbo/}"   # 只加進 index、HEAD 沒有的檔：跟未追蹤一樣丟掉
      fi
    done < <("${g[@]}" diff-index -z --name-only --relative HEAD -- .dkbo/tasks 2>/dev/null)
  fi
  if [ -d "$dest/tasks/_chores" ]; then find "$dest/tasks/_chores" -mindepth 1 -maxdepth 1 -not -name .gitkeep -exec rm -rf {} +; fi
  fixture_drop_active_tasks "$dest"
}
# fixture_copy_dkbo 的最後一步：DEST_DKBO/tasks/ 底下有 .task.env、且 DK_DISPLAY（`|` 換成 `／`）在
# DEST_DKBO/tasks/INDEX.md 的狀態欄是 planning 或 running 的資料夾，整個丟掉。判定與 dk-brief-check 的
# 並跑段同一個定義（讀 .task.env 用 sed、不 source）。INDEX 列不動。
fixture_drop_active_tasks() { # DEST_DKBO
  local dest="$1" f
  [ -f "$dest/tasks/INDEX.md" ] || return 0
  set -- "$dest"/tasks/*/.task.env
  [ -f "$1" ] || return 0
  # 一支 awk 讀完全部任務：每條測試的 setup 都跑這裡，逐任務起 sed、awk 會隨歷史任務數越來越慢
  while IFS= read -r f; do rm -rf "$(dirname "$f")"; done < <(awk -F'|' '
    FNR == NR { n = $3; s = $5; gsub(/^ +| +$/, "", n); gsub(/^ +| +$/, "", s); st[n] = s; next }
    !(FILENAME in seen) && /^DK_DISPLAY=".*"$/ {
      seen[FILENAME] = 1; d = $0; sub(/^DK_DISPLAY="/, "", d); sub(/"$/, "", d); gsub(/[|]/, "／", d)
      if (st[d] == "planning" || st[d] == "running") print FILENAME }' "$dest/tasks/INDEX.md" "$@")
}
# 只殺這個夾具自己起的行程（命令列帶 $PROJECT/）。夾具會帶進歷史任務的 .task.env，裡面是當年開發機的 PID；
# 不認人就殺，同號的無關行程會被殺掉——CI 上是 bats 自己（偶發的 Terminated），開發機上可能是任何程式。
fixture_kill_own() { # PID
  local a
  [[ "${1:-}" =~ ^[0-9]+$ ]] || return 0
  a=$(ps -p "$1" -o args= 2>/dev/null) || return 0
  case "$a" in *"$PROJECT/"*) kill "$1" 2>/dev/null || true;; esac
}
teardown_project() {
  # --ensure 起的是背景常駐行程（輪詢一條、訂閱一條）。留著的話它們會在後面的測試裡
  # 繼續消耗 pid 並寫檔 —— 兩個認 pid 的 --ensure 測試就是這樣間歇性紅的。
  local f p v
  for f in "$DK_ROOT"/tasks/*/.task.env; do
    [ -f "$f" ] || continue
    for v in DK_WATCH_PID DK_EVENTS_PID; do
      p=$(sed -n "s/^$v=\"\([0-9]*\)\"$/\1/p" "$f")
      fixture_kill_own "$p"
    done
  done
  fixture_kill_own "$(cat "$DK_ROOT/.sessions/chores.watch.pid" 2>/dev/null || true)"
  # setup_multirepo 的兩個 repo 是 $PROJECT 的兄弟目錄（多 repo 的路徑必須在主樹之外，
  # 否則 git 會把它們當成主 repo 的子目錄）—— 沒呼叫過 setup_multirepo 時這兩行是 no-op。
  rm -rf "$PROJECT" "$PROJECT-api" "$PROJECT-shared"
}
# 多 repo fixture：在 $PROJECT 之外另建 api 與 shared 兩個 git repo，並把 DK_REPOS 追加進
# settings.env。旗標用 MULTIREPO 而不是 DK_MULTIREPO：setup_project 會整片洗掉 DK_*，
# 而這個旗標要活過 setup_project 之後的每一個 helper 呼叫。
setup_multirepo() {
  REPO_API="$PROJECT-api"; REPO_SHARED="$PROJECT-shared"
  local r
  for r in "$REPO_API" "$REPO_SHARED"; do
    mkdir -p "$r"
    git -C "$r" init -q
    git -C "$r" config user.name t; git -C "$r" config user.email t@t
    git -C "$r" commit -q --allow-empty -m init
    git -C "$r" branch -M main
  done
  printf 'DK_REPOS="main=. api=%s shared=%s"\n' "$REPO_API" "$REPO_SHARED" >> "$DK_ROOT/settings.env"
  printf 'DK_TEST_CMD_api="true"\n' >> "$DK_ROOT/settings.env"
  MULTIREPO=1
  export REPO_API REPO_SHARED MULTIREPO
}
stub_calls() { cat "$HERDR_STUB_LOG"; }
# 演「沒裝 herdr」：HERDR_* 全 unset，PATH 裡含 herdr 的資料夾換成少了它的替身（開發機可能裝了真的 herdr）。
# HERDR_STUB_* 留著，stub_calls 照樣讀得到（應該是空的）。
no_herdr() {
  local d f out="" i=0 shadow
  local -a ds
  unset HERDR_ENV HERDR_PANE_ID HERDR_WORKSPACE_ID HERDR_TAB_ID HERDR_BIN_PATH HERDR_SOCKET_PATH
  IFS=: read -r -a ds <<< "$PATH"
  for d in "${ds[@]}"; do
    if [ -e "$d/herdr" ]; then
      i=$((i + 1)); shadow="$PROJECT/.hostbin/$i"; mkdir -p "$shadow"
      for f in "$d"/*; do [ "${f##*/}" = herdr ] || ln -sfn "$f" "$shadow/${f##*/}"; done
      d="$shadow"
    fi
    out="$out${out:+:}$d"
  done
  export PATH="$out"; hash -r
  if command -v herdr >/dev/null 2>&1; then echo "no_herdr: PATH 裡還有 herdr" >&2; return 1; fi
}
# 演「在 Claude Code 裡跑、子代理模式的前置都齊」：claude --version 回 FAKE_CLAUDE_VERSION，其他照舊假的 claude。
claude_host() { # [SESSION_ID]
  local b="$PROJECT/.hostbin/claude"
  mkdir -p "$b" "$PROJECT/.claude/agents"
  cat > "$b/claude" <<'S'
#!/usr/bin/env bash
if [ "${1:-}" = --version ]; then echo "${FAKE_CLAUDE_VERSION-2.1.358 (Claude Code)}"; exit 0; fi
case "${1:-} ${2:-}" in "mcp list") echo "${FAKE_MCP_LIST:-No MCP servers configured.}";; esac
S
  chmod +x "$b/claude"
  export PATH="$b:$PATH" CLAUDECODE=1 CLAUDE_CODE_SESSION_ID="${1:-sess-a}"
  [ -e "$PROJECT/.claude/agents/dkbo-worker.md" ] || cp "$DK_ROOT/agents/dkbo-worker.md" "$PROJECT/.claude/agents/dkbo-worker.md"
}
# 把一個 repo 弄成「已追蹤檔有未 commit 的改動」。dk_repos_check 的乾淨檢查只看已追蹤檔
# （領導 2026-09-20T09:41 ruling：.dkbo/ 不進版控的專案不該每次 --run 都被自己擋下），
# 所以要測「不乾淨」就不能只丟一個未追蹤檔進去。
repo_dirty_tracked() { # [REPO]（預設 $PROJECT）
  local r="${1:-$PROJECT}"
  echo v1 > "$r/tracked.txt"
  git -C "$r" add tracked.txt
  git -C "$r" -c user.name=t -c user.email=t@t commit -q -m tracked
  echo v2 > "$r/tracked.txt"        # 已追蹤、已修改、未 commit
}
# 雜務檔住在 _chores/<日期>/ 底下；0.5.0 之前開的 legacy 檔還在根層。兩層都算。
# || true：兩個 glob 通常只有一個命中，ls 對另一個回非零，而 bats 在 set -e 下跑。
chore_files() { ls "$DK_ROOT/tasks/_chores/"*/*.md "$DK_ROOT/tasks/_chores/"*.md 2>/dev/null || true; }
# Make a bound task quickly without dk-task-new (for tests of later scripts).
# FIXTURE_WORKERS=subagents 開子代理模式的任務；綁定的檔名同 lib/common.sh 的 dk_session_key。
fixture_task() { # $1=short $2=display —— setup_multirepo 跑過的話，照 DK_REPOS 逐 repo 切 worktree
  local d="$DK_ROOT/tasks/$(date +%Y-%m-%d)-$1"
  mkdir -p "$d/state"
  # 多 repo 的主 repo worktree 在 .worktrees/<short>/main（決策⑥）。fixture_task 跑在
  # 命令替換的子 shell 裡，所以這個覆寫只影響它自己寫出去的 .task.env 與 .repos —— 呼叫端的
  # $WORKTREE_PATH 不會跟著變，要拿多 repo 的 worktree 路徑請用 dk_repo_field "$d" <名> wt。
  [ -n "${MULTIREPO:-}" ] && WORKTREE_PATH="$PROJECT/.worktrees/$1/main"
  sed -e "s#{{DISPLAY}}#$2#g; s#{{SHORT}}#$1#g; s#{{BRANCH}}#dk/$1#g; s#{{WORKTREE}}#$WORKTREE_PATH#g; s#{{SOURCE}}#test#g" \
    "$DK_ROOT/templates/brief.md" > "$d/brief.md"
  : > "$d/process.md"; : > "$d/messages.log"; : > "$d/.panes"
  # .task.env 跟 dk-task-new 走同一條路：套 templates/task.env、用 common.sh 的 dk_render。
  # 手寫 heredoc 的舊版跟模板漂移過（缺 DK_TASK_TAB 與 DK_LEADER_PANE，改那一行的 sed 靜默
  # 變成空操作）。子 shell 裡 source：呼叫端多半沒載 common.sh，也不能被它塞進函式與變數。
  # LEADER_PANE 刻意給空字串 —— 舊版根本沒有這個鍵，照 dk-task-new 填根 pane 會改掉既有測試的語意。
  ( . "$DK_ROOT/lib/common.sh"
    dk_render "$DK_ROOT/templates/task.env" "SHORT=$1" "DISPLAY=$2" "BRANCH=dk/$1" \
      "WORKTREE=$WORKTREE_PATH" "WORKSPACE=wB" "TASK_TAB=" "ROOT_PANE=wB:p1" "LEADER_PANE=" \
      "BASE=$(git -C "$PROJECT" rev-parse HEAD)" "NO_WORKTREE=" "WORKERS=${FIXTURE_WORKERS:-panes}" ) > "$d/.task.env" || return 1
  fixture_env_check "$DK_ROOT/templates/task.env" "$d/.task.env" || return 1
  # .repos 在真實流程裡是 dk-leader --run 寫的；fixture 直接落一份，單 repo 模式也有（一列，
  # 名字固定 main），這樣每個讀 .repos 的呼叫端只有一條路。
  local e n p wt
  : > "$d/.repos"
  for e in $(fixture_repos); do
    n=${e%%=*}; p=${e#*=}
    wt="$WORKTREE_PATH"; [ -n "${MULTIREPO:-}" ] && wt="$PROJECT/.worktrees/$1/$n"
    rm -rf "$wt"; mkdir -p "$(dirname "$wt")"
    git -C "$p" worktree add -q -b "dk/$1" "$wt" main >/dev/null 2>&1
    printf '%s %s %s %s\n' "$n" "$p" "$wt" "$(git -C "$p" rev-parse HEAD)" >> "$d/.repos"
  done
  echo "$(basename "$d")" > "$DK_ROOT/.sessions/${HERDR_PANE_ID:-cc-${CLAUDE_CODE_SESSION_ID:-}}"
  echo "$d"
}
# fixture_task 的自檢：套完仍含 {{（{{FOO}、{{FOO 這種半截的也算），或少了模板裡的任一 DK_* 鍵，
# 就印到 stderr 並回 1：能抽出佔位符名字的印名字，抽不出的印整行。
# fixture 多半跑在 d=$(…) 裡，那裡沒有 set -e —— 不自己回非零，壞掉的 .task.env 會一路綠下去。
fixture_env_check() { # TEMPLATE ENV_FILE
  local k miss="" left="" line names
  for k in $(sed -n 's/^\(DK_[A-Z_]*\)=.*/\1/p' "$1"); do
    grep -q "^$k=" "$2" || miss="$miss $k"
  done
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    names=$(printf '%s\n' "$line" | grep -oE '[{][{][A-Za-z_][A-Za-z0-9_]*' | sed 's/^{{//' | tr '\n' ' ' || true)
    left="$left${names:-$line }"
  done <<< "$(grep '{{' "$2" || true)"
  [ -z "$miss" ] || echo "fixture_task: $2 缺鍵:$miss" >&2
  [ -z "$left" ] || echo "fixture_task: $2 殘留佔位符: $left" >&2
  [ -z "$miss$left" ]
}
# fixture 用的 <名>=<repo 根> 清單（單 repo 一項）。路徑不含空白，所以可以用空白分隔的字串傳。
fixture_repos() {
  if [ -n "${MULTIREPO:-}" ]; then echo "main=$PROJECT api=$REPO_API shared=$REPO_SHARED"
  else echo "main=$PROJECT"; fi
}
fixture_brief() { # $1=task dir — a brief that passes dk-brief-check
  cat > "$1/brief.md" <<'B'
# 使用者登入
來源：test
分支：dk/login   worktree：/tmp/x

## 目標（≤3 行）
登入 API 與表單。

## 全域約束
bash 3.2+；不得使用 bash 4 語法

## 驗收標準
- [ ] POST /login 空密碼回 400
- [ ] renderLogin 產出 user/pass 欄位

## 檔案所有權
| 成員 | 可改 | 只讀 |
|---|---|---|
| （範例）backend | src/api/**, db/** | src/web/** |
| backend | src/api/** | src/web/** |
| frontend-cart | src/web/** | src/api/types.ts |
| qa | tests/** | — |

## 共用契約
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| login API | backend | frontend-cart, qa | POST /login {user,pw} → {token} | 動它要先 ESCALATE |

## 波次表
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| （範例）1 | 實作 | backend | API | M | 測試過 | 預設 |
| 1 | 實作 | backend | POST /login | M | 測試過 | 預設 |
| 1 | 實作 | qa | 驗 API | S | 全過 | |
| 2 | 實作 | frontend-cart | 表單 | S | 可用 | kinds: claude codex |
B
}

# bats 跑在 set -e 下，而 POSIX 規定 `! cmd` 這種形式要豁免 set -e —— 所以
# `! grep -q x file` 這樣寫的否定斷言永遠不會讓測試變紅，命中了也照樣 ok。
# 用一個普通函式回非零，set -e 才抓得到。
refute_grep() { # 用法同 grep；命中即失敗
  if grep -q "$@"; then echo "refute_grep: 不該命中卻命中了: $*" >&2; return 1; fi
}
# 非 grep 的否定斷言用這個：`! cmd` 同樣豁免 set -e。指令成功就把指令印到 stderr 並回 1。
# 不改用 run 再查 $status：run 會覆寫呼叫端的 $status 與 $output。
refute() { # CMD [ARGS…]；指令成功即失敗
  if "$@"; then echo "refute: 不該成功卻成功了: $*" >&2; return 1; fi
}

# changes_text <任務資料夾名> <錨字> —— 取「這個任務的 CHANGELOG 條目」全文，給文件斷言用。
# 小檔 $REPO_ROOT/changes/<任務資料夾名>.md 存在就印它的全文；不存在（出版之後小檔被合成進版本節、
# 刪掉了）就印 CHANGELOG.md 裡含 <錨字> 的 `## <x.y.z>` 版本節中最舊（檔案裡最下面）的那一節 —— 之後
# 的任務可能沿用同一個前綴，最舊的才是出版當時合成進去的那一節。`## Unreleased` 不算版本節。都沒有
# 就回非零、不印。<錨字> 照字面比（不是 regex），由呼叫端挑本任務獨有的字串。
changes_text() { # TASK_DIR_NAME ANCHOR
  local f="$REPO_ROOT/changes/$1.md"
  if [ -f "$f" ]; then cat "$f"; return 0; fi
  [ -f "$REPO_ROOT/CHANGELOG.md" ] || return 1
  A="$2" awk '
    function flush() { if (sec != "" && index(sec, ENVIRON["A"]) > 0) { best = sec; found = 1 } sec = "" }
    /^## / { flush(); ver = ($0 ~ /^## [0-9]+\.[0-9]+\.[0-9]+/); if (!ver) next }
    ver { sec = sec $0 "\n" }
    END { flush(); if (!found) exit 1; printf "%s", best }
  ' "$REPO_ROOT/CHANGELOG.md"
}
