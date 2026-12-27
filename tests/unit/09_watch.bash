# shellcheck shell=bash
# 09_watch.bats 與 09_watch_b.bats 共用的函式與 setup。
setup() { setup_project; d=$(fixture_task login 使用者登入); printf 'login-frontend wC:p2\nlogin-qa wC:p3\n' > "$d/.panes"; export DK_TASK_DIR="$d"; }
teardown() { teardown_project; }
wpid() { sed -n 's/^DK_WATCH_PID="\([0-9]*\)"$/\1/p' "$d/.task.env"; }

# --- AC1/AC2/AC3: agent_status 前提 —— working 時不做畫面判定，狀態未知時照舊判定 ---
# 下游專案 A 的 highfix 任務誤判的根因：正在工作時畫面上的字（自己寫的測試字串、殘留輸出）被
# 當成撞額度或卡審批。agent_status 是比畫面更可信的第一訊號，working 就不必看畫面。

screen() { printf '{"id":"cli:agent:read","result":{"read":{"text":"%s"}}}\n' "$1" > "$HERDR_STUB_RESPONSES/agent_read.json"; }
set_status() { # AGENT STATUS — 改 agent_list.json 裡單一 agent 的 agent_status
  sed -i "s/\"name\":\"$1\",\"agent_status\":\"[a-z]*\"/\"name\":\"$1\",\"agent_status\":\"$2\"/" "$HERDR_STUB_RESPONSES/agent_list.json"
}

chore_rec() { # $1=agent [$2=leader] — 一個執行記錄檔，不跑 dk-chore
  mkdir -p "$DK_ROOT/.sessions/chores" "$DK_ROOT/tasks/_chores"
  { echo "file=$DK_ROOT/tasks/_chores/2026-09-10-$1.md"
    echo "instr=翻譯 README"; echo "branch=-"; echo "workspace=-"; echo "pane=wC:p3"
    echo "leader=${2:-}"
  } > "$DK_ROOT/.sessions/chores/$1"
}
blocked_chore() { sed -i 's/login-qa/chore-frontend-1/' "$HERDR_STUB_RESPONSES/agent_list.json"; }
cmark="$DK_ROOT/.sessions/chores.blocked"

old=$(( $(date +%s) - 1500 ))   # 25 minutes ago
quota_screen() { echo '{"result":{"read":{"text":"You have hit your usage limit. Rate limit reached."}}}' > "$HERDR_STUB_RESPONSES/agent_read.json"; }
reviewer_row() { printf 'login-reviewer-b wC:p4 %s review 1 3\n' "$1" >> "$d/.panes"; echo "2026-09-10T10:00 spawn login-reviewer-b (codex M) override-kind isolated" >> "$d/process.md"; }

# --- dev 波聚合：全員完成才推一則，取代員工逐筆的 [DONE] ---

dev_wave() {   # 兩個 dev、一個 qa，波 1 開著；全員 idle、畫面乾淨
  local now; now=$(date +%s)
  printf 'login-backend wC:p2 %s dev 1 1\nlogin-frontend wC:p5 %s dev 1 2\nlogin-qa wC:p3 %s review 1 3\n' \
    "$now" "$now" "$now" > "$d/.panes"
  sed -i 's/"blocked"/"idle"/' "$HERDR_STUB_RESPONSES/agent_list.json"
  sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"
}
all_dev_done() { printf 'status: done\n' > "$d/state/backend.md"; printf 'status: done\n' > "$d/state/frontend.md"; }

# --- 複看：第一輪留下的 status: done 不該讓第二輪永久靜默（BACKLOG 2026-09-14） ---
# 實跑形狀：reviewer 交完首輪 → 領導派複看 → 它卡住沒動 → 逾時分支看到上一輪的 done 就 continue，
# 三個出口（熔斷、桌面通知、送領導的 [TIMEOUT]）全程空轉。

neutral_screen() { echo '{"result":{"read":{"text":"thinking..."}}}' > "$HERDR_STUB_RESPONSES/agent_read.json"; }
redispatched() { # 領導派了複看，然後過了 25 分鐘
  DK_MSG_BG=1 dk-msg login-reviewer-b "[TASK] 複看第二輪" >/dev/null
  sed -i "s/^login-reviewer-b wC:p4 [0-9]*/login-reviewer-b wC:p4 $old/" "$d/.panes"
}

# --- 開波空窗的假聚合（BACKLOG 2026-09-19，flowgap 波 3／4 實測兩次）---
# state 檔跨波共用而 `.devdone` 標記逐波：波 N 的 `status: done` 還躺在檔裡，領導 dk-wave-open N+1
# 並 dk-spawn 之後、員工尚未動筆之前，守望就把「dev 全員完成」推了出去。誤發之後標記寫成
# delivered，真正完成時永遠不再通知 —— 既靜默放行空波，也讓真交付靜默。
# 判準不能是 state 的 `wave:` 欄（員工漏填就永遠不通知，比誤報更糟），所以沿用 0.8.0 reviewer
# 那套：dk-spawn 當下存 state 內容的 cksum，內容變過才是這一輪的交付。

wave2_spawned() { # 上一波留下 status: done，波 2 開著，員工剛被 spawn、還沒動筆
  printf 'status: done\nwave: 1\n' > "$d/state/backend.md"
  sed -i 's/^DK_WAVE=.*/DK_WAVE="2"/' "$d/.task.env"
  : > "$d/.panes"
  dk-spawn backend >/dev/null
  sed -i 's/"blocked"/"idle"/' "$HERDR_STUB_RESPONSES/agent_list.json"
}

# --- 0.16.0 AC1（#16）：工作中的 reviewer 逾時不熔斷 ------------------------------
# 逾時的原意是「掛了」；agent_status 明說 working 的 reviewer 是在寫長報告，熔斷它等於
# 把唯一還能用的 kind 也關掉。只提醒一次，等它不再 working 且仍未交才走既有熔斷。

list_agent() { # AGENT STATUS — 把 agent 加進（或改寫）假 herdr 的 agent list
  local f="$HERDR_STUB_RESPONSES/agent_list.json"
  jq --arg n "$1" --arg s "$2" '.result.agents = ([.result.agents[] | select(.name != $n)] + [{"agent":"claude","name":$n,"agent_status":$s,"pane_id":"wC:p9"}])' \
    "$f" > "$f.tmp" && mv "$f.tmp" "$f"
}
working_msg='\[TIMEOUT\] from dk-watch: login-reviewer-b 逾時但仍在工作（未熔斷）'

# --- 0.16.0 AC2（#10）：dev／qa 閒置逾時 -------------------------------------------
# idle／done 卻沒交的 dev 與 qa 原本沒有任何出口：它們不在 reviewer 逾時的名單裡，
# 整波逾時又要等到 DK_WAVE_TIMEOUT_MIN。只提醒、永不熔斷 kind。

idle_wave() { # backend(dev)、qa(review) 都 idle，pane 時間戳都是 25 分鐘前
  printf 'login-backend wC:p2 %s dev 1 1\nlogin-qa wC:p3 %s review 1 2\n' "$old" "$old" > "$d/.panes"
  sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"
  neutral_screen; list_agent login-backend idle; list_agent login-qa idle
}
idle_msg() { echo "^agent prompt leader-login \\[TIMEOUT\\] from dk-watch: $1 閒置 $2 分鐘未交（state 不是這一輪的 done）\$"; }

# --- AC5（rest）：守望程序靜默死亡 —— setsid、watch.log、遺言與 --ensure 串行化 ---
wlog() { echo "$DK_ROOT/.sessions/$(basename "$d").watch.log"; }
ensured_pid() { printf '%s\n' "$1" | sed -n 's/^watch: restarted (pid \([0-9]*\))$/\1/p'; }
# fork 之後、exec 之前 args 仍是父行程；輪詢 2 秒等它變成 dk-watch 本身，不寫成「啟動後立刻 alive」
args_end_within() { # PID SUFFIX
  local i; for i in $(seq 1 20); do ps -p "$1" -o args= 2>/dev/null | grep -q -- "$2\$" && return 0; sleep 0.1; done
  echo "args_end_within: pid $1 的 args 不是以 '$2' 結尾: $(ps -p "$1" -o args= 2>/dev/null)" >&2; return 1
}
wait_line() { # FILE ERE [TENTHS] — 等某一行出現（預設 3 秒）
  local i; for i in $(seq 1 "${3:-30}"); do grep -Eq -- "$2" "$1" 2>/dev/null && return 0; sleep 0.1; done
  echo "wait_line: $1 裡等不到 /$2/: $(cat "$1" 2>/dev/null)" >&2; return 1
}
kill_watchers() { pkill -f "$PROJECT/.dkbo/bin/dk-watch" 2>/dev/null || true; }

# --- AC6：claude 員工的審批寬限（KIND_BLOCK_GRACE_SEC）---
# 寬限變數寫在夾具自己的 kinds/claude.sh，不依賴 backend-wire 先交件；時間靠改標記裡的時間戳，不 sleep。
as_claude() { # AGENT — 把 AGENT 在 process.md 登記成 claude，並讓夾具的 claude kind 有 150 秒寬限
  echo "2026-09-10T10:00 spawn $1 (claude M)" >> "$d/process.md"
  printf '\nKIND_BLOCK_GRACE_SEC=150\n' >> "$DK_ROOT/kinds/claude.sh"
}
aged() { echo $(( $(date +%s) - $1 )); } # 距今 N 秒前的 epoch

cm() { echo "$DK_ROOT/.sessions/chores.blocked"; }   # 檔頭的 cmark 在載入時展開，DK_ROOT 還沒設

# --- donelatch：員工真的交件後，領導一定收得到通知；返工後再交一次就再通知一次 -------------
# 三個實際事故：shipci 波 1（推過之後自己改回 working 再交，不再推）、clearchore 波 1（排隊的退回訊息
# 晚到，剛寫好的 done 被當成上一輪的）、wsrepo 波 1（同因，reviewer 被誤報逾時並熔斷 kind）。

pushes() { grep -c '^agent prompt leader-login \[DONE\] from dk-watch: wave 1 dev 全員完成' "$HERDR_STUB_LOG" || true; }
dev_state() { # SNAME STATUS [NOTE] — 一份 dk-msg 收得下的 dev state
  echo x > "$d/state/$1.report.md"
  printf 'status: %s\ntouched: []\nreport: state/%s.report.md\nnotes: %s\n' "$2" "$1" "${3:-}" > "$d/state/$1.md"
}
both_done() { dev_state backend "done" 首交; dev_state frontend "done" 首交; }
from() { local a="$1"; shift; DK_AGENT="$a" dk-msg "$@"; }
hold() { # AGENT — 對 AGENT 的 agent wait 要等 open 檔出現才放行（最多 10 秒）；其他對象不受影響
  mkdir -p "$BATS_TEST_TMPDIR/gate"
  cat > "$BATS_TEST_TMPDIR/gate/herdr" <<SH
#!/usr/bin/env bash
if [ "\$1 \$2 \$3" = "agent wait $1" ]; then
  : > "$BATS_TEST_TMPDIR/waiting"
  for _ in \$(seq 1 100); do [ -f "$BATS_TEST_TMPDIR/open" ] && break; sleep 0.1; done
fi
exec "$REPO_ROOT/tests/stub/herdr" "\$@"
SH
  chmod +x "$BATS_TEST_TMPDIR/gate/herdr"; export PATH="$BATS_TEST_TMPDIR/gate:$PATH"
}
until_ok() { local _; for _ in $(seq 1 50); do "$@" 2>/dev/null && return 0; sleep 0.1; done; return 1; }
release() { : > "$BATS_TEST_TMPDIR/open"; }
landed() { until_ok grep -q "leader-login -> $1 \\[$2\\]" "$d/messages.log"; }   # AGENT TYPE
age_row() { sed -i "s/^\\($1 [^ ]*\\) [0-9]*/\\1 $old/" "$d/.panes"; }            # 指派是 25 分鐘前的事
no_kind_down() { grep -q '^DK_KIND_DOWN=""$' "$d/.task.env" && [ ! -f "$DK_ROOT/.sessions/kinds-down" ]; }

late_to_dev() { # TYPE — clearchore 波 1 的順序：退回排隊 → dev 寫好 done → 才送達；之後過了 25 分鐘
  dev_wave; dev_state backend working; dev_state frontend "done"
  hold login-backend
  dk-msg login-backend "[$1] 錯誤碼沒對齊" >/dev/null
  until_ok test -f "$BATS_TEST_TMPDIR/waiting"
  dev_state backend "done" 做完了
  release; landed login-backend "$1"
  age_row login-backend; list_agent login-backend idle; neutral_screen
}

late_to_reviewer() { # wsrepo 波 1 的順序：[TASK] 排隊 → reviewer 寫好 done → 才送達；之後過了 25 分鐘
  : > "$d/.panes"   # 只留 reviewer：額度畫面不該去判別人
  neutral_screen; reviewer_row "$old"; printf 'status: working\n' > "$d/state/reviewer-b.md"
  list_agent login-reviewer-b idle
  hold login-reviewer-b
  dk-msg login-reviewer-b "[TASK] 複看第二輪" >/dev/null
  until_ok test -f "$BATS_TEST_TMPDIR/waiting"
  printf 'status: done\n' > "$d/state/reviewer-b.md"
  release; landed login-reviewer-b TASK
  age_row login-reviewer-b
}

late_msg='^agent prompt leader-login \[TIMEOUT\] from dk-watch: login-reviewer-b 逾時.*未熔斷，請核對最後一則指派有沒有處理'
