#!/usr/bin/env bats
load ../helpers
bats_require_minimum_version 1.5.0
# AC5：機器上沒有 herdr 時，子代理任務從 dk-task-new 走到 dk-task-close 合併。
# 測試扮演兩種人：領導（這個 session）跑 dk-*；員工用自己的包裝腳本發訊、寫 state 與 report。
setup() {
  setup_project
  no_herdr sess-e2e
  # 吞掉錯誤的呼叫（herdr … 2>/dev/null || true）從輸出看不出來：bash 找不到指令時留一筆（放主樹外，免得被當成主樹變動）
  export MISSING_LOG="$BATS_TEST_TMPDIR/missing-commands"; : > "$MISSING_LOG"
  command_not_found_handle() { echo "$*" >> "$MISSING_LOG"; return 127; }
  export -f command_not_found_handle
}
teardown() { cd "$REPO_ROOT"; teardown_project; }

step() { # 說明 指令… → 一定要成功；stdout+stderr 留在 $out
  local what="$1" rc=0; shift
  out=$("$@" 2>&1) || rc=$?
  [ "$rc" -eq 0 ] || { echo "步驟失敗（exit $rc）：$what：$*"; echo "$out"; return 1; }
}
has() { [[ "$out" == *"$1"* ]] || { echo "輸出缺：$1"; echo "$out"; return 1; }; }
logged() { grep -Eq "^[^ ]+ $1" "$d/process.md" || { echo "process.md 缺：$1"; cat "$d/process.md"; return 1; }; }
# 員工是另一個行程：除了 PATH、HOME 什麼都沒有，身分全靠包裝腳本。另帶的 MISSING_LOG 與 handler 只給測試抓 herdr 呼叫
as() {
  local who="$1"; shift
  env -i PATH="$PATH" HOME="$HOME" MISSING_LOG="$MISSING_LOG" \
    bash -c "$(declare -f command_not_found_handle); export -f command_not_found_handle; exec \"\$@\"" _ "$d/.workers/$who.sh" "$@"
}
worker_done() { # SNAME WAVE [touched 檔]
  { printf 'status: done\nwave: %s\ncurrent: 做完\n' "$2"
    if [ -n "${3:-}" ]; then printf 'touched:\n  - %s\n' "$3"; else echo 'touched: []'; fi
    echo "report: state/$1.report.md"; } > "$d/state/$1.md"
}
brief() {
  cat > "$d/brief.md" <<'B'
# 登入
來源：test   需求原文：request.md
分支：dk/login   worktree：（關卡①後）
結案方式：等人

## 目標（≤3 行）
登入 API。

## 全域約束
無

## 驗收標準
- [ ] AC1 空密碼回 400（檢查：tests/login.sh）

## 檔案所有權
| 成員 | 可改 | 只讀 |
|---|---|---|
| backend | src/api/** | — |
| qa | tests/** | src/** |

## 共用契約
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|

## 波次表
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend | POST /login | M | AC1 過 | 預設 |
| 1 | 驗收 | qa | 驗 AC1 | S | AC1 過 | |
B
}

@test "AC5 沒有 herdr：子代理任務從 dk-task-new 一路走到 dk-task-close 合併" {
  refute command -v herdr
  [ -z "$(compgen -v HERDR_ | grep -v '^HERDR_STUB_' || true)" ]
  printf 'DK_WORKERS="subagents"\nDK_REVIEW_KINDS="claude"\n' > .dkbo/settings.local.env
  step 安裝 .dkbo/install.sh
  : > "$MISSING_LOG"   # install 會探一次 herdr 版本來決定要不要提醒；任務流程從這裡才開始算
  git add .dkbo .claude .agents .gitignore AGENTS.md; git commit -q -m install

  # ── 計畫階段
  echo '登入：空密碼要回 400' > "$PROJECT/req.md"
  step 開任務 dk-task-new login "登入" --from "$PROJECT/req.md"
  d="$DK_ROOT/tasks/$(date +%Y-%m-%d)-login"
  grep -qx 'DK_TASK_WORKERS="subagents"' "$d/.task.env"
  brief
  step 機械閘 dk-brief-check
  step 計畫審查 dk-brief-review
  has 'Agent(subagent_type="dkbo-worker"'; has "$d/.workers/login-reviewer-p1.prompt.md"
  step 綁定 dk-spawn --bind login-reviewer-p1 id-p1
  printf '## 結論\n可以開工\n' > "$d/state/reviewer-p1.report.md"; worker_done reviewer-p1 0
  step 審查交件 as login-reviewer-p1 dk-msg leader "[DONE] 計畫審查：可以開工"
  step 裁定 dk-process "brief-review verdict p1: 可以開工"
  step 關審查員 dk-wave-close --agent login-reviewer-p1
  has 'TaskStop(task_id="id-p1")'
  step 關卡① dk-task-new login --gate1
  step 實體化 dk-leader login --run
  has '這個 session 就是執行領導'
  wt="$PROJECT/.worktrees/login"; [ -d "$wt" ]

  # ── 波 1
  step 開波 dk-wave-open 1
  step 派backend dk-spawn backend; has 'description="login-backend"'
  step 綁定 dk-spawn --bind login-backend id-be
  step 派qa dk-spawn qa --tier S
  step 綁定 dk-spawn --bind login-qa id-qa
  mkdir -p "$wt/src/api" "$wt/tests"
  echo 'code=200' > "$wt/src/api/login.sh"
  echo '. src/api/login.sh; [ "$code" = 400 ]' > "$wt/tests/login.sh"
  printf '## 測試\n### 紅\nbash tests/login.sh\nexit 1\n### 綠\nbash tests/login.sh\nexit 0\n' > "$d/state/backend.report.md"
  printf '## 測試\nbash tests/login.sh\n' > "$d/state/qa.report.md"
  worker_done backend 1 src/api/login.sh
  step backend交件 as login-backend dk-msg leader "[DONE] 波 1 完成"
  logged 'dev-done wave 1 '
  # qa 退回 → 領導轉送 → backend 修好 → 再轉送
  step qa退回 as login-qa dk-msg backend "[BUG] 空密碼回 200，見 state/qa.report.md"
  logged 'rework 1 backend '
  step 轉送 dk-msg --relay; has 'SendMessage(to="id-be"'; has '空密碼回 200'
  sed -i 's/^status: .*/status: working/' "$d/state/backend.md"
  echo 'code=400' > "$wt/src/api/login.sh"
  worker_done backend 1 src/api/login.sh
  step 修好 as login-backend dk-msg qa "[FIXED] 根因：狀態碼寫錯"
  step 轉送 dk-msg --relay; has 'SendMessage(to="id-qa"'
  (cd "$wt" && bash tests/login.sh)
  worker_done qa 1 tests/login.sh
  step qa交件 as login-qa dk-msg leader "[DONE] AC1 過"
  step 領導發訊 dk-msg backend "[DECISION] 維持現狀"; has 'SendMessage(to="id-be"'

  step 打包 dk-review-pack
  step 審查 dk-review
  revs=$(awk '$1 ~ /-reviewer-/ {print $1}' "$d/.panes"); [ -n "$revs" ]
  verdict=""
  for r in $revs; do
    step 綁定 dk-spawn --bind "$r" "id-${r##*-}"
    printf '## 規格合規\n✅\n## Important\n無\n## Minor\n無\n' > "$d/state/${r#login-}.report.md"; worker_done "${r#login-}" 1
    step 審查交件 as "$r" dk-msg leader "[DONE] review 波 1: Important 0 條"
    verdict="$verdict${verdict:+ / }${r##*-}: ok"
  done
  step 裁定 dk-process "review 1 verdict $verdict"
  step 結波 dk-wave-close
  logged 'commit [0-9a-f]+ wave 1$'; logged 'review-covered 1$'
  [ ! -s "$d/.panes" ]; [ -z "$(git -C "$wt" status --porcelain)" ]

  # ── 整枝評議與結案
  step 整枝打包 dk-review-pack --task
  step 整枝評議 dk-review --task
  revs=$(awk '{print $1}' "$d/.panes"); [ -n "$revs" ]
  verdict=""
  for r in $revs; do
    step 綁定 dk-spawn --bind "$r" "id-task-${r##*-}"
    printf '## 規格合規\n✅\n## Important\n無\n## Minor\n無\n' > "$d/state/${r#login-}.report.md"; worker_done "${r#login-}" 1
    step 評議交件 as "$r" dk-msg leader "[DONE] 整枝評議: Important 0 條"
    verdict="$verdict${verdict:+ / }${r##*-}: ok"
  done
  step 裁定 dk-process "review task verdict $verdict"
  for r in $revs; do step 關審查員 dk-wave-close --agent "$r"; has "TaskStop(task_id=\"id-task-${r##*-}\")"; done
  printf '# 登入\n結果：待合併   分支：dk/login\n\n## 未完成 / 遺留\n' > "$d/report.md"
  step 結案 dk-task-close
  has 'merged '
  logged 'task-close merged '

  # ── 結果：改動進主分支、暫存收乾淨、全程沒有人去找 herdr
  [ "$(git show main:src/api/login.sh)" = 'code=400' ]
  [ ! -e "$wt" ]; [ ! -e "$d/.workers" ]; [ ! -e "$DK_ROOT/.sessions/cc-sess-e2e" ]
  refute_grep '\.workers/' <(git ls-files)
  refute_grep 'sess-e2e\|main-tree-changed\|violation' "$d/process.md"
  refute_grep herdr "$MISSING_LOG"
}

@test "整枝 M2 多 repo 加子代理模式：從 dk-task-new 走到兩個 repo 都合併" {
  setup_multirepo
  printf 'DK_WORKERS="subagents"\nDK_REVIEW_KINDS="claude"\n' > .dkbo/settings.local.env
  step 安裝 .dkbo/install.sh
  : > "$MISSING_LOG"
  git add .dkbo .claude .agents .gitignore AGENTS.md; git commit -q -m install

  step 開任務 dk-task-new login "登入"
  d="$DK_ROOT/tasks/$(date +%Y-%m-%d)-login"
  brief
  sed -i -e 's#^| backend | src/api/.*#| backend | main:src/**, api:src/** | — |#' \
    -e 's#^| qa | tests/.*#| qa | main:tests/** | api:src/** |#' -e '/^| 1 | 驗收 | qa /d' "$d/brief.md"
  step 機械閘 dk-brief-check
  step 略過計畫審查 dk-process "brief-review skipped: 測試"
  step 關卡① dk-task-new login --gate1
  step 實體化 dk-leader login --run
  wt="$PROJECT/.worktrees/login"; [ -d "$wt/main" ]; [ -d "$wt/api" ]

  step 開波 dk-wave-open 1
  step 派backend dk-spawn backend
  grep -qF "$wt/api" "$d/briefs/backend.md"
  step 綁定 dk-spawn --bind login-backend id-be
  mkdir -p "$wt/main/src" "$wt/api/src"
  echo main > "$wt/main/src/a.txt"; echo api > "$wt/api/src/b.txt"
  printf '## 測試\n### 紅\n不適用: 測試扮演\n### 綠\n不適用: 測試扮演\n' > "$d/state/backend.report.md"
  worker_done backend 1 main:src/a.txt
  sed -i 's#^  - main:src/a.txt$#&\n  - api:src/b.txt#' "$d/state/backend.md"
  step backend交件 as login-backend dk-msg leader "[DONE] 波 1 完成"
  logged 'dev-done wave 1 '
  step 略過審查 dk-process "review 1 skipped: 測試"
  step 結波 dk-wave-close
  logged 'commit [0-9a-f]+ wave 1 repo main$'; logged 'commit [0-9a-f]+ wave 1 repo api$'

  step 略過整枝評議 dk-process "review task skipped: 測試"
  printf '# 登入\n結果：待合併   分支：dk/login\n\n## 未完成 / 遺留\n' > "$d/report.md"
  step 結案 dk-task-close
  [ "$(git show main:src/a.txt)" = main ]; [ "$(git -C "$REPO_API" show main:src/b.txt)" = api ]
  [ ! -e "$wt/main" ]; [ ! -e "$wt/api" ]; [ ! -e "$d/.workers" ]
  refute_grep 'main-tree-changed\|violation' "$d/process.md"
  refute_grep herdr "$MISSING_LOG"
}
