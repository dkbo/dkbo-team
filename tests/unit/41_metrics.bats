load ../helpers
# dk-metrics：從任務紀錄算統計。數字對夾具（tests/fixtures/README.md 的人手算數），錨定與壞資料用 heredoc 造。
# 夾具任務放在 setup_project 之外另起的 .dkbo/（只有 tasks/），不混進夾具專案裡追蹤的那些任務。
setup() {
  setup_project
  M1="$PROJECT/proj-one/.dkbo"; M2="$PROJECT/proj-two/.dkbo"
  mkdir -p "$M1/tasks" "$M2/tasks"
}
teardown() { teardown_project; }

put() { # FIXTURE 任務資料夾名 [DKBO 目錄] — 夾具的 process.md（與 messages.log，有的話）放進一個任務
  local d="${3:-$M1}/tasks/$2"
  mkdir -p "$d"
  cp "$REPO_ROOT/tests/fixtures/$1-process.md" "$d/process.md"
  [ ! -f "$REPO_ROOT/tests/fixtures/$1-messages.log" ] || cp "$REPO_ROOT/tests/fixtures/$1-messages.log" "$d/messages.log"
}
mk() { # 任務資料夾名 [DKBO 目錄] — stdin 寫成 process.md
  local d="${2:-$M1}/tasks/$1"
  mkdir -p "$d/state"; cat > "$d/process.md"
}
section() { # 標題 — 從 $output 取出「## 標題」那一節（不含標題行）
  printf '%s\n' "$output" | awk -v h="## $1" '$0 == h { f = 1; next } /^## / { f = 0 } f'
}
wave_col() { # 欄號 — 波審查表數字波列的該欄加總（2＝審查輪、3＝Important、5＝測試紅）
  section 波審查 | awk -F' *[|] *' -v c="$(( $1 + 1 ))" '$2 ~ /^[0-9]+$/ { n++; s += $c } END { print n + 0, s + 0 }'
}
metrics() { DK_ROOT="$M1" run dk-metrics "$@"; }

@test "夾具與來源逐位元組相同（原樣複製）" {
  local f src
  for f in tasktab-process.md:2026-09-22-tasktab/process.md autofinish-process.md:2026-12-19-autofinish/process.md \
           flowgap-messages.log:2026-09-19-flowgap/messages.log highfix-messages.log:2026-09-19-highfix/messages.log; do
    src="$REPO_ROOT/.dkbo/tasks/${f#*:}"
    [ -f "$src" ] || skip "來源 ${f#*:} 不在這棵樹"
    cmp "$REPO_ROOT/tests/fixtures/${f%%:*}" "$src"
  done
}

@test "AC1 六節標題逐字、依序；時間節原樣附上 dk-timeline" {
  put highfix 2026-09-19-highfix
  metrics highfix; [ "$status" -eq 0 ]
  [ "$(printf '%s\n' "$output" | grep '^## ' | tr '\n' ',')" = "## 中斷,## 計畫審查,## 波審查,## 結案,## 時間,## 席次," ]
  [[ "$(section 時間)" == *"| 任務 | 2026-09-19T20:39 | 2026-09-19T21:45 | 66m | — | — |"* ]]
}

@test "AC1 highfix：額度 2、送不到 1、波 2 個、逐波 verdict 2 條、整枝評議 1 條" {
  put highfix 2026-09-19-highfix
  metrics highfix; [ "$status" -eq 0 ]
  [[ "$output" == *"| 額度 | 2 |"* ]]
  [[ "$output" == *"| 送不到 | 1 |"* ]]
  [[ "$output" == *"| 大類：額度 | 2 |"* ]]
  [ "$(wave_col 2)" = "2 2" ]
  [[ "$(section 波審查)" == *"| 整枝評議 | 1 | 3 |"* ]]
  [[ "$(section 波審查)" == *"修復波：2"* ]]
  [[ "$output" == *"| guard 擋下 | —（無紀錄） |"* ]]
}

@test "AC1 flowgap：limit 2、整波逾時 1、送不到 2、波 4 個、測試紅 1、逐波 verdict 6 條" {
  put flowgap 2026-09-19-flowgap
  metrics flowgap; [ "$status" -eq 0 ]
  [[ "$output" == *"| 額度 | 2 |"* ]]
  [[ "$output" == *"| 整波逾時 | 1 |"* ]]
  [[ "$output" == *"| 送不到 | 2 |"* ]]
  [[ "$output" == *"| 大類：逾時 | 1 |"* ]]
  [ "$(wave_col 2)" = "4 6" ]
  [ "$(wave_col 5)" = "4 1" ]
  [[ "$(section 波審查)" == *"| 1 | 3 | 1 |"* ]]
  [[ "$(section 波審查)" == *"| 整枝評議 | 1 | 2 |"* ]]
}

@test "AC1 tasktab：limit 1、逾時熔斷 2（含 quota?）、三大類逾時 0、波 4 個" {
  put tasktab 2026-09-22-tasktab
  metrics tasktab; [ "$status" -eq 0 ]
  [[ "$output" == *"| 額度 | 1 |"* ]]
  [[ "$output" == *"| 逾時熔斷 | 2 |"* ]]
  [[ "$output" == *"| 大類：額度 | 3 |"* ]]
  [[ "$output" == *"| 大類：逾時 | 0 |"* ]]
  [ "$(wave_col 2)" = "4 4" ]
  [[ "$(section 波審查)" == *"| 整枝評議 | 2 | 4 |"* ]]
  [[ "$(section 波審查)" == *"修復波：2,3,4"* ]]
}

@test "AC1 autofinish：守望死 1、自主裁定 5、波 1 審查 2 輪 Important 1、自由文字的 auto-declined 不算" {
  put autofinish 2026-12-19-autofinish
  metrics autofinish; [ "$status" -eq 0 ]
  [[ "$output" == *"| 守望死 | 1 |"* ]]
  [ "$(wave_col 2)" = "1 2" ]
  [[ "$(section 波審查)" == *"| 1 | 2 | 1 | 0 | 0 | — |"* ]]
  [[ "$(section 波審查)" == *"| 整枝評議 | 0 | — | — | — | 有 |"* ]]
  [[ "$(section 結案)" == *"自主裁定：5"* ]]
  [[ "$(section 結案)" == *"結案方式：—"* ]]
  [[ "$(section 結案)" == *"狀態：merged"* ]]
  [[ "$(section 結案)" == *"退回原因：—"* ]]
  [[ "$(section 計畫審查)" == *"必改數走勢："* ]]
}

@test "AC2 錨定：自由文字與式子對不上的行都不計" {
  mk 2026-09-01-anchor <<'EOF'
2026-09-01T10:00 task-new anchor
2026-09-01T10:01 ruling: 先前 blocked x 卡住過
2026-09-01T10:02 note: limit 撞過一次
2026-09-01T10:03 timeout backend-docs 照預期：在等 guard 的 [DONE]
2026-09-01T10:04 timeout wave 1: 卡在 reviewer 複看
2026-09-01T10:05 wave 1 timeout 60m：人在開會
2026-09-01T10:06 block self-cleared a 12s
2026-09-01T10:07 herdr-degraded: tab create
2026-09-01T10:08 blocked anchor-backend extra
2026-09-01T10:09 idle anchor-backend 7min
EOF
  metrics anchor; [ "$status" -eq 0 ]
  [[ "$output" == *"| 卡審批 | 0 |"* ]]
  [[ "$output" == *"| 額度 | 0 |"* ]]
  [[ "$output" == *"| 逾時未熔斷 | 0 |"* ]]
  [[ "$output" == *"| 整波逾時 | 0 |"* ]]
  [[ "$output" == *"| 審批自解 | 1 |"* ]]
  [[ "$output" == *"| herdr 降級 | 1 |"* ]]
  [[ "$output" == *"| 閒置 | 1 |"* ]]
  [[ "$output" == *"| 大類：逾時 | 1 |"* ]]
  [[ "$output" == *"| 逾時熔斷 | 0 |"* ]]
  [[ "$output" == *"| 大類：額度 | 0 |"* ]]
}

@test "AC2 Important 條數：依 / 切段、只看首條 verdict；skipped 不計" {
  mk 2026-09-01-imp <<'EOF'
2026-09-01T10:00 task-new imp
2026-09-01T10:01 wave-open 1 base aaa members x(M)
2026-09-01T10:02 review 1 verdict a: important 2 / b: ok（Important 0）
2026-09-01T10:03 review 1 verdict a: ok
2026-09-01T10:04 wave-open 2 base bbb members x(M)
2026-09-01T10:05 review 2 verdict a: ok — Important 1 已修
2026-09-01T10:06 wave-open 3 base ccc members x(M)
2026-09-01T10:07 review 3 verdict a: skipped (逾時)
2026-09-01T10:08 review 3 skipped: 全滅
2026-09-01T10:09 review-drift 3: x.sh
2026-09-01T10:10 wave-close 3 tests failed (tests/run.sh)
EOF
  metrics imp; [ "$status" -eq 0 ]
  [[ "$(section 波審查)" == *"| 1 | 2 | 2 | 0 | 0 | — |"* ]]
  [[ "$(section 波審查)" == *"| 2 | 1 | 0 | 0 | 0 | — |"* ]]
  [[ "$(section 波審查)" == *"| 3 | 1 | — | 1 | 1 | 有 |"* ]]
  [[ "$(section 波審查)" == *"修復波：—"* ]]
}

@test "AC2 修復波：Important>0 的整枝評議之後開的波才算；自動合併被 auto-declined 擋下" {
  mk 2026-09-01-fix <<'EOF'
2026-09-01T10:00 task-new fix
2026-09-01T10:00 finish merge
2026-09-01T10:01 wave-open 1 base aaa members x(M)
2026-09-01T10:02 review task verdict a: ok (Important 0)
2026-09-01T10:03 wave-open 2 base bbb members x(M)
2026-09-01T10:04 review task verdict a: important 2
2026-09-01T10:05 review task verdict a: ok
2026-09-01T10:06 wave-open 3 base ccc members x(M)
2026-09-01T10:07 task-close merged abc123
EOF
  mk 2026-09-01-declined <<'EOF'
2026-09-01T10:00 task-new declined
2026-09-01T10:00 finish merge-close
2026-09-01T10:01 auto-declined: 波 1 的審查不是全 ok；有驗收項未達成
2026-09-01T10:02 auto-declined: 波 1 的審查不是全 ok
2026-09-01T10:07 task-close merged abc124
EOF
  metrics fix; [ "$status" -eq 0 ]
  [[ "$(section 波審查)" == *"修復波：3"* ]]
  [[ "$(section 波審查)" == *"| 整枝評議 | 3 | 0 |"* ]]
  [[ "$(section 結案)" == *"結案方式：merge"* ]]
  [[ "$(section 結案)" == *"自動合併：是"* ]]
  metrics declined; [ "$status" -eq 0 ]
  [[ "$(section 結案)" == *"自動合併：否"* ]]
  [[ "$(section 結案)" == *"- 有驗收項未達成"* ]]
  [ "$(section 結案 | grep -c '^- 波 1 的審查不是全 ok$')" = 2 ]
  metrics --all; [ "$status" -eq 0 ]
  [[ "$output" == *"選自動合併 2 個任務，自動合併 1 個"* ]]
  [[ "$(section 彙總)" == *"- 有驗收項未達成：1"* ]]
  [ "$(section 彙總 | grep -E '(審查不是全 ok|有驗收項未達成)：' | head -1)" = "- 波 1 的審查不是全 ok：2" ]
}

@test "AC2 沒有 process.md 的任務一列 —；非 UTF-8 位元組與空行不報錯" {
  mkdir -p "$M1/tasks/2026-09-01-bare"
  mkdir -p "$M1/tasks/2026-09-02-bad"
  printf '2026-09-01T10:00 task-new bad\n\n2026-09-01T10:01 note: \377\376 壞位元組\n2026-09-01T10:02 limit bad-x \342\206\222 kind claude down\n\n' > "$M1/tasks/2026-09-02-bad/process.md"
  metrics --all; [ "$status" -eq 0 ]
  printf '%s\n' "$output" | grep -q '^| proj-one | 2026-09-01-bare | — | — |'
  metrics bad; [ "$status" -eq 0 ]
  [[ "$output" == *"| 額度 | 1 |"* ]]
  metrics bare; [ "$status" -eq 0 ]
  [[ "$output" == *"## 中斷"* ]]
}

@test "AC2 計畫審查：逐輪列出 brloop 的輪計算與走勢；沒有 brief-review 行印 —" {
  mk 2026-09-01-plan <<'EOF'
2026-09-01T10:00 task-new plan
2026-09-01T10:01 brief-review round 1 p1
2026-09-01T10:02 brief-review spawned plan-reviewer-p1(claude)
2026-09-01T10:05 brief-review round 2 p1
EOF
  printf '# r\n## 結論\n要改 4 處\n' > "$M1/tasks/2026-09-01-plan/state/reviewer-p1.report.md"
  printf '# r\n## 結論\n可以開工\n' > "$M1/tasks/2026-09-01-plan/state/reviewer-p1.r2.report.md"
  mk 2026-09-01-noplan <<'EOF'
2026-09-01T10:00 task-new noplan
EOF
  metrics plan; [ "$status" -eq 0 ]
  [[ "$(section 計畫審查)" == *"1 4 p1"* ]]
  [[ "$(section 計畫審查)" == *"2 0 p1"* ]]
  section 計畫審查 | grep -qx '必改數走勢：第1輪 4 → 第2輪 0'
  metrics noplan; [ "$status" -eq 0 ]
  [ "$(section 計畫審查 | grep -c .)" = 1 ]
  section 計畫審查 | grep -qx '—'
  metrics --all; [ "$status" -eq 0 ]
  local hdr row
  hdr=$(printf '%s\n' "$output" | grep '^| 專案 |')
  [ "$hdr" = "| 專案 | 任務 | 狀態 | 結案方式 | 任務時長 | 計畫時長 | 波數 | 卡審批 | 審批自解 | guard 擋下 | 額度 | 逾時 | 送不到 | 守望死 | herdr 降級 | 計畫審查輪 | 必改走勢 | 波審查輪 | Important | 修復波 | drift | 測試紅 | 自主裁定 | 自動合併 |" ]
  row=$(printf '%s\n' "$output" | grep '^| proj-one | 2026-09-01-plan |')
  [ "$(printf '%s\n' "$row" | awk -F' [|] ' '{ print $16 "/" $17 }')" = "2/第1輪 4 → 第2輪 0" ]
  row=$(printf '%s\n' "$output" | grep '^| proj-one | 2026-09-01-noplan |')
  [ "$(printf '%s\n' "$row" | awk -F' [|] ' '{ print $16 "/" $17 }')" = "—/—" ]
  [[ "$(section 彙總)" == *"2 輪：1 個任務"* ]]
  [[ "$output" == *"無計畫審查：1 個任務"* ]]
}

@test "AC1 guard.log：存在印行數並逐樣式列次數" {
  mk 2026-09-01-g <<'EOF'
2026-09-01T10:00 task-new g
EOF
  printf '%s\n' "2026-09-01T10:01 g-backend git push" "2026-09-01T10:02 ? rm -rf" "2026-09-01T10:03 g-backend git push" > "$M1/tasks/2026-09-01-g/guard.log"
  metrics g; [ "$status" -eq 0 ]
  [[ "$output" == *"| guard 擋下 | 3 |"* ]]
  [[ "$output" == *"| guard 擋下：git push | 2 |"* ]]
  [[ "$output" == *"| guard 擋下：rm -rf | 1 |"* ]]
}

@test "minorfix AC2 guard.log：空行與 2 欄壞行不算，總數等於各樣式之和" {
  mk 2026-09-01-g2 <<'EOF'
2026-09-01T10:00 task-new g2
EOF
  printf '%s\n' "2026-09-01T10:01 g2-backend git push" "" "2026-09-01T10:02 g2-backend" "2026-09-01T10:03 ? rm -rf" > "$M1/tasks/2026-09-01-g2/guard.log"
  metrics g2; [ "$status" -eq 0 ]
  grep -qxF '| guard 擋下 | 2 |' <<< "$output"
  [ "$(grep -c '^| guard 擋下：' <<< "$output")" = 2 ]
  grep -qxF '| guard 擋下：git push | 1 |' <<< "$output"
  grep -qxF '| guard 擋下：rm -rf | 1 |' <<< "$output"
}

@test "AC3 --all 跨兩個 .dkbo/：列數＝兩邊任務數和、limit 相加、專案欄兩個 basename" {
  put highfix 2026-09-19-highfix
  put flowgap 2026-09-19-flowgap
  put tasktab 2026-09-22-tasktab "$M2"
  metrics --all "$M2"; [ "$status" -eq 0 ]
  [ "$(printf '%s\n' "$output" | grep -c '^| proj-\(one\|two\) | ')" = 3 ]
  [ "$(printf '%s\n' "$output" | grep '^| proj-' | cut -d'|' -f2 | sort -u | tr -d ' ' | tr '\n' ,)" = "proj-one,proj-two," ]
  [[ "$(section 彙總)" == *"| 額度 | 5 |"* ]]
  [[ "$(section 彙總)" == *"| 送不到 | 3 |"* ]]
  printf '%s\n' "$output" | grep -q '^| proj-one | 2026-09-19-highfix | merged | — | 66m | 6m | 2 |'
}

@test "AC3 --all 的波審查輪與 Important 只算逐波、不含整枝評議（flowgap：6 輪，不是 7）" {
  put flowgap 2026-09-19-flowgap
  metrics flowgap; [ "$status" -eq 0 ]
  local per_rounds per_imp
  per_rounds=$(wave_col 2 | cut -d' ' -f2); per_imp=$(wave_col 3 | cut -d' ' -f2)
  [ "$per_rounds" = 6 ]
  [ "$per_imp" = 1 ]   # tests/fixtures/README.md：逐波首條 Important 只有波 1 的 1 條
  metrics --all; [ "$status" -eq 0 ]
  local row
  row=$(printf '%s\n' "$output" | grep '^| proj-one | 2026-09-19-flowgap |')
  [ "$(printf '%s\n' "$row" | awk -F' [|] ' '{ print $18 }')" = 6 ]
  [ "$(printf '%s\n' "$row" | awk -F' [|] ' '{ print $19 }')" = 1 ]
  grep -qxF '波審查 Important 總數：1' <<< "$(section 彙總)"
}

@test "AC3 引數目錄不存在或沒有 tasks/：exit 1 點名、stdout 沒有表頭" {
  local out rc=0
  out=$(DK_ROOT="$M1" dk-metrics --all "$PROJECT/nope/.dkbo" 2>"$PROJECT/err") || rc=$?
  [ "$rc" -eq 1 ]
  grep -qF "$PROJECT/nope/.dkbo" "$PROJECT/err"
  [ -z "$out" ]
  mkdir -p "$PROJECT/empty/.dkbo"
  rc=0; out=$(DK_ROOT="$M1" dk-metrics --all "$PROJECT/empty/.dkbo" 2>"$PROJECT/err") || rc=$?
  [ "$rc" -eq 1 ]
  grep -qF "$PROJECT/empty/.dkbo" "$PROJECT/err"
  [ -z "$out" ]
}

@test "AC3 唯讀：跑完前後 find -newer 標記檔為空" {
  put highfix 2026-09-19-highfix
  put tasktab 2026-09-22-tasktab "$M2"
  mkdir -p "$M1/tasks/2026-09-01-bare"
  mk 2026-09-01-ro <<'EOF'
2026-09-01T10:01 wave-open 1 base aaa members x(M)
2026-09-01T10:02 model 1 ro-x dev claude M sonnet/high
2026-09-01T10:03 rework 1 x qa
2026-09-01T10:04 wave-close 1 tests ok (x) 1 agents closed
EOF
  brief 2026-09-01-ro <<'EOF'
| 1 | 實作 | x | a | M | x |  |
EOF
  touch "$PROJECT/marker"; sleep 1
  metrics --all "$M2"; [ "$status" -eq 0 ]
  [[ "$(section 首次通過率)" == *"| claude | M | sonnet | high | 1 | 0 | 0% |"* ]]
  metrics ro; [ "$status" -eq 0 ]
  [[ "$(section 席次)" == *"沒通過"* ]]
  metrics highfix; [ "$status" -eq 0 ]
  [ -z "$(find "$M1" "$M2" -newer "$PROJECT/marker")" ]
}

@test "用法與引數：找不到任務 exit 1、多餘引數與未知選項 exit 2、dk-timeline 失敗不拖垮" {
  metrics nosuch; [ "$status" -eq 1 ]
  metrics a b; [ "$status" -eq 2 ]
  metrics --bogus; [ "$status" -eq 2 ]
  mk 2026-09-01-tl <<'EOF'
garbage
EOF
  metrics tl; [ "$status" -eq 0 ]
  [ "$(section 時間 | grep -c .)" -ge 1 ]
}

@test "省略任務時取目前綁定的任務（DK_TASK_DIR）" {
  put highfix 2026-09-19-highfix
  DK_ROOT="$M1" DK_TASK_DIR="$M1/tasks/2026-09-19-highfix" run dk-metrics
  [ "$status" -eq 0 ]
  [[ "$output" == *"| 額度 | 2 |"* ]]
}

# ---- 席次與首次通過率 ------------------------------------------------------------------------
SEAT_HEAD='| 波 | 成員 | kind | 檔位 | 模型 | effort | Important | qa | 測試紅 | Minor | 結果 |'
RATE_HEAD='| kind | 檔位 | 模型 | effort | 席次 | 首次通過 | 通過率 | 只改 Minor | 待歸屬 | 備註 |'
seats() { section 席次 | grep '^| [0-9]' || true; }          # 席次表的資料列
rates() { section 首次通過率 | grep -E '^\| [a-z]+ \| [SML] \|' || true; }   # 通過率表的資料列（表頭第二欄是「檔位」，不會中）
eq() { [ "$1" = "$2" ] || { printf '期望：\n%s\n實得：\n%s\n' "$2" "$1"; false; }; }
brief() { # 任務資料夾名 — stdin 是波次表的資料列，寫成該任務的 brief.md
  { printf '# t\n\n## 波次表\n| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |\n|---|---|---|---|---|---|---|\n'; cat; } > "$M1/tasks/$1/brief.md"
}

@test "tierstats AC3 席次表：返工記到人、四種來源各自成欄數行數、只有 minor 算通過、resume 不增列" {
  mk 2026-09-01-seat <<'EOF'
2026-09-01T10:00 task-new seat
2026-09-01T10:01 wave-open 1 base aaa members backend-b(M) backend-a(L) frontend(M) qa(M)
2026-09-01T10:02 spawn seat-backend-b (claude M)
2026-09-01T10:02 model 1 seat-backend-b dev claude M sonnet/high
2026-09-01T10:02 spawn seat-backend-a (claude L)
2026-09-01T10:02 model 1 seat-backend-a dev claude L opus/medium
2026-09-01T10:02 spawn seat-frontend (codex M) override-kind
2026-09-01T10:02 model 1 seat-frontend dev codex M gpt-5.5/medium
2026-09-01T10:02 spawn seat-qa (claude M)
2026-09-01T10:02 model 1 seat-qa review claude M sonnet/high
2026-09-01T10:03 spawn seat-backend-a (claude L) resume
2026-09-01T10:03 model 1 seat-backend-a dev claude L opus/medium resume
2026-09-01T10:10 review 1 verdict a: important 1
2026-09-01T10:11 rework 1 backend-b important
2026-09-01T10:12 rework 1 backend-b qa
2026-09-01T10:13 rework 1 backend-b qa
2026-09-01T10:14 rework 1 backend-b tests
2026-09-01T10:15 rework 1 backend-b minor
2026-09-01T10:16 rework 1 frontend minor
2026-09-01T10:17 ruling: rework 1 backend-a important 這行是自由文字
2026-09-01T10:18 rework 1 backend-a important 多了字
2026-09-01T10:20 wave-close 1 tests ok (tests/run.sh) 4 agents closed
2026-09-01T10:30 review task verdict a: important 2 / b: important 1
2026-09-01T10:31 review task verdict a: ok
EOF
  metrics seat; [ "$status" -eq 0 ]
  [ "$(section 席次 | head -1)" = "$SEAT_HEAD" ]
  eq "$(seats)" '| 1 | backend-b | claude | M | sonnet | high | 1 | 2 | 1 | 1 | 沒通過 |
| 1 | backend-a | claude | L | opus | medium | 0 | 0 | 0 | 0 | 通過 |
| 1 | frontend | codex | M | gpt-5.5 | medium | 0 | 0 | 0 | 1 | 通過 |'
  section 席次 | grep -qxF '整枝評議 Important：3（不歸到席次）'
  refute_grep '對不上席次的返工行' <(printf '%s\n' "$output")
}

@test "tierstats AC3 接手：原席沒通過、接手另列一席，返工行按 handoff 前後分；多次 handoff 只列一席、取最後一條" {
  mk 2026-09-01-hand <<'EOF'
2026-09-01T10:01 wave-open 1 base aaa members backend(M)
2026-09-01T10:02 spawn hand-backend (claude M)
2026-09-01T10:02 model 1 hand-backend dev claude M sonnet/high
2026-09-01T10:03 rework 1 backend important
2026-09-01T10:04 model 1 hand-backend dev claude M sonnet/low resume
2026-09-01T10:05 spawn hand-backend (codex M) handoff override-kind
2026-09-01T10:05 model 1 hand-backend dev codex M gpt-5.5/medium handoff
2026-09-01T10:06 rework 1 backend qa
2026-09-01T10:07 spawn hand-backend (claude L) handoff
2026-09-01T10:07 model 1 hand-backend dev claude L opus/high handoff
2026-09-01T10:20 wave-close 1 tests ok (tests/run.sh) 1 agents closed
2026-09-01T10:21 wave-open 2 base bbb members backend(M)
2026-09-01T10:22 spawn hand-backend (claude M)
2026-09-01T10:22 model 2 hand-backend dev claude M sonnet/high
2026-09-01T10:23 spawn hand-backend (claude M) handoff
2026-09-01T10:23 model 2 hand-backend dev claude M opus/high handoff
2026-09-01T10:40 wave-close 2 tests ok (tests/run.sh) 1 agents closed
EOF
  metrics hand; [ "$status" -eq 0 ]
  eq "$(seats)" '| 1 | backend | claude | M | sonnet | high | 1 | 0 | 0 | 0 | 沒通過 |
| 1 | backend | claude | L | opus | high | 0 | 1 | 0 | 0 | 接手 |
| 2 | backend | claude | M | sonnet | high | 0 | 0 | 0 | 0 | 沒通過 |
| 2 | backend | claude | M | opus | high | 0 | 0 | 0 | 0 | 接手 |'
  metrics --all; [ "$status" -eq 0 ]
  eq "$(rates)" '| claude | M | sonnet | high | 2 | 0 | 0% | 0 | 0 | 樣本不足 |'
}

@test "tierstats 席次的模型：第一條退回之前的最後一條；minor 不是退回" {
  mk 2026-09-01-pick <<'EOF'
2026-09-01T10:01 wave-open 1 base aaa members backend(M)
2026-09-01T10:02 model 1 pick-backend dev claude M haiku/low
2026-09-01T10:03 rework 1 backend minor
2026-09-01T10:04 model 1 pick-backend dev claude M sonnet/medium resume
2026-09-01T10:05 rework 1 backend tests
2026-09-01T10:06 model 1 pick-backend dev claude M opus/high resume
2026-09-01T10:20 wave-close 1 tests ok (x) 1 agents closed
EOF
  metrics pick; [ "$status" -eq 0 ]
  eq "$(seats)" '| 1 | backend | claude | M | sonnet | medium | 0 | 0 | 1 | 1 | 沒通過 |'
}

@test "tierstats AC3 進行中與待歸屬：Important 沒記、tests failed 沒記；none 能解除；--force 關的波也算已結" {
  mk 2026-09-01-pend <<'EOF'
2026-09-01T10:01 wave-open 1 base aaa members a(M) b(M)
2026-09-01T10:02 model 1 pend-a dev claude M sonnet/high
2026-09-01T10:02 model 1 pend-b dev claude M sonnet/high
2026-09-01T10:03 review 1 verdict r: ok
2026-09-01T10:03 review 1 verdict r: important 2
2026-09-01T10:04 rework 1 b qa
2026-09-01T10:05 wave-close 1 tests ok (x) 2 agents closed
2026-09-01T11:01 wave-open 2 base aaa members a(M)
2026-09-01T11:02 model 2 pend-a dev claude M sonnet/high
2026-09-01T11:04 wave-close 2 tests failed (x)
2026-09-01T11:05 wave-close 2 tests ok (x) 1 agents closed
2026-09-01T12:01 wave-open 3 base aaa members a(M)
2026-09-01T12:02 model 3 pend-a dev claude M sonnet/high
2026-09-01T12:03 review 3 verdict r: important 1
2026-09-01T12:04 wave-close 3 tests failed (x)
2026-09-01T12:05 rework 3 none important
2026-09-01T12:05 rework 3 none tests
2026-09-01T12:06 wave-close 3 tests failed (x, forced) 1 agents closed
2026-09-01T13:01 wave-open 4 base aaa members a(M) b(M)
2026-09-01T13:02 model 4 pend-a dev claude M sonnet/high
2026-09-01T13:02 model 4 pend-b dev claude M sonnet/high
2026-09-01T13:03 rework 4 a qa
2026-09-01T13:04 wave-close 4 tests failed (x)
EOF
  metrics pend; [ "$status" -eq 0 ]
  eq "$(seats | awk -F' *[|] *' '{ print $2, $3, $12 }')" '1 a 待歸屬
1 b 沒通過
2 a 待歸屬
3 a 通過
4 a 進行中
4 b 進行中'
  refute_grep '對不上席次的返工行' <(printf '%s\n' "$output")
  section 席次 | grep -qxF '整枝評議 Important：—（不歸到席次）'
  metrics --all; [ "$status" -eq 0 ]
  eq "$(rates)" '| claude | M | sonnet | high | 2 | 1 | 50% | 0 | 2 | 樣本不足 |'
}

@test "tierstats AC3 不成席：待命、pm、波號 -、review；對不上席次的返工行" {
  mk 2026-09-01-excl <<'EOF'
2026-09-01T10:00 model - excl-backend dev claude M sonnet/high
2026-09-01T10:01 wave-open 1 base aaa members backend(M) x(M) pm(M)
2026-09-01T10:02 spawn excl-backend (claude M)
2026-09-01T10:02 model 1 excl-backend dev claude M sonnet/high
2026-09-01T10:02 spawn excl-x (claude M)
2026-09-01T10:02 model 1 excl-x dev claude M sonnet/high
2026-09-01T10:02 spawn excl-pm (claude M)
2026-09-01T10:02 model 1 excl-pm dev claude M sonnet/high
2026-09-01T10:02 model 1 excl-pm-b dev claude M sonnet/high
2026-09-01T10:03 rework 1 x qa
2026-09-01T10:20 wave-close 1 tests ok (x) 3 agents closed
2026-09-01T10:21 spawn excl-late (claude M)
2026-09-01T10:21 model - excl-late dev claude M sonnet/high
EOF
  brief 2026-09-01-excl <<'EOF'
| 1 | 實作 | backend | a \| b | M | x |  |
| 1 | 待命 | x | c | M | x |  |
EOF
  metrics excl; [ "$status" -eq 0 ]
  eq "$(seats)" '| 1 | backend | claude | M | sonnet | high | 0 | 0 | 0 | 0 | 通過 |'
  section 席次 | grep -qxF '對不上席次的返工行：1'
}

@test "tierstats AC3 沒有 brief.md 照常印、stderr 空；沒有席次印一行 —" {
  mk 2026-09-01-nob <<'EOF'
2026-09-01T10:01 wave-open 1 base aaa members x(M)
2026-09-01T10:02 model 1 nob-x dev claude M sonnet/high
EOF
  mk 2026-09-01-none <<'EOF'
2026-09-01T10:00 task-new none
2026-09-01T10:01 rework 1 ghost qa
EOF
  local rc=0
  output=$(DK_ROOT="$M1" dk-metrics nob 2>"$PROJECT/err") || rc=$?
  [ "$rc" -eq 0 ]; [ ! -s "$PROJECT/err" ]
  eq "$(seats)" '| 1 | x | claude | M | sonnet | high | 0 | 0 | 0 | 0 | 進行中 |'
  metrics none; [ "$status" -eq 0 ]
  eq "$(section 席次)" '—
整枝評議 Important：—（不歸到席次）
對不上席次的返工行：1'
}

@test "tierstats AC4 通過率表：跨專案合計、四捨五入、列序、滿 20 席不標樣本不足、固定附註" {
  local i
  { echo "2026-09-01T10:01 wave-open 1 base aaa members x(M)"
    for i in $(seq 20); do echo "2026-09-01T10:02 model 1 many-w$i dev claude M sonnet/high"; done
    for i in $(seq 7); do echo "2026-09-01T10:03 rework 1 w$i qa"; done
    echo "2026-09-01T10:03 rework 1 w20 minor"
    echo "2026-09-01T10:04 wave-close 1 tests ok (x) 20 agents closed"
    echo "2026-09-01T10:05 review task verdict a: important 2"; } | mk 2026-09-01-many
  mk 2026-09-01-other "$M2" <<'EOF'
2026-09-01T10:01 wave-open 1 base aaa members x(M)
2026-09-01T10:02 model 1 other-a dev claude M sonnet/high
2026-09-01T10:02 model 1 other-b dev codex S gpt-5.5/low
2026-09-01T10:02 model 1 other-c dev claude L opus/medium
2026-09-01T10:02 model 1 other-d dev claude S haiku/medium
2026-09-01T10:02 model 1 other-e dev claude M opus/low
2026-09-01T10:04 wave-close 1 tests ok (x) 5 agents closed
2026-09-01T10:05 review task(2nd) verdict a: important 1
2026-09-01T10:06 wave-open 2 base aaa members y(M)
2026-09-01T10:07 model 2 other-y dev agy M gemini-3.1-pro/high
2026-09-01T10:08 review 2 verdict a: important 1
2026-09-01T10:09 wave-close 2 tests ok (x) 1 agents closed
EOF
  metrics --all "$M2"; [ "$status" -eq 0 ]
  section 首次通過率 | grep -qxF "$RATE_HEAD"
  eq "$(rates)" '| agy | M | gemini-3.1-pro | high | 0 | 0 | — | 0 | 1 | 樣本不足 |
| claude | S | haiku | medium | 1 | 1 | 100% | 0 | 0 | 樣本不足 |
| claude | M | opus | low | 1 | 1 | 100% | 0 | 0 | 樣本不足 |
| claude | M | sonnet | high | 21 | 14 | 67% | 1 | 0 |  |
| claude | L | opus | medium | 1 | 1 | 100% | 0 | 0 | 樣本不足 |
| codex | S | gpt-5.5 | low | 1 | 1 | 100% | 0 | 0 | 樣本不足 |'
  eq "$(section 首次通過率 | sed '/^$/d' | tail -2)" '各檔位派的工作難度不同，跨檔位不能直接比；要比模型，看同一檔位的不同模型
整枝評議 Important 總數：3（不歸到席次）'
  # 新節排在彙總全部內容之後
  eq "$(printf '%s\n' "$output" | grep '^## ' | tr '\n' ,)" '## 彙總,## 首次通過率,## 審查等級,'
  section 彙總 | grep -q '^修復波總數：'
}

@test "tierstats AC4 沒有任何席次：通過率表印一行 —" {
  mk 2026-09-01-zero <<'EOF'
2026-09-01T10:00 task-new zero
EOF
  metrics --all; [ "$status" -eq 0 ]
  eq "$(section 首次通過率)" '—
各檔位派的工作難度不同，跨檔位不能直接比；要比模型，看同一檔位的不同模型
整枝評議 Important 總數：0（不歸到席次）'
}

@test "tierstats AC5 舊格式：取最後一條 spawn、濾掉 reviewer／qa／pm 與清單外的人；--all 只數已結波" {
  mk 2026-09-01-old <<'EOF'
2026-09-01T10:00 spawn old-early (claude M)
2026-09-01T10:01 wave-open 1 repo main base aaa
2026-09-01T10:01 wave-open 1 base aaa members backend(M) qa(M)
2026-09-01T10:02 spawn old-backend (claude M)
2026-09-01T10:02 spawn old-typo (claude M)
2026-09-01T10:02 spawn old-qa (claude M)
2026-09-01T10:02 spawn old-pm (claude M)
2026-09-01T10:02 spawn old-reviewer-a (claude M) isolated override-kind
2026-09-01T10:03 wave-refresh 1 members backend(M) docs(M) qa(M)
2026-09-01T10:04 spawn old-docs (claude S) prompt-failed
2026-09-01T10:05 spawn old-backend (claude L) resume override-effort high
2026-09-01T10:05 spawn old-backend failed: pane w:p1 kept for diagnosis
2026-09-01T10:06 rework 1 backend minor
2026-09-01T10:20 wave-close 1 tests ok (x) 4 agents closed
2026-09-01T10:21 wave-open 2 base bbb members backend(M)
2026-09-01T10:22 spawn old-backend (claude M)
EOF
  metrics old; [ "$status" -eq 0 ]
  eq "$(seats)" '| 1 | backend | claude | L | 未記錄 | 未記錄 | 0 | 0 | 0 | 1 | — |
| 1 | docs | claude | S | 未記錄 | 未記錄 | 0 | 0 | 0 | 0 | — |
| 2 | backend | claude | M | 未記錄 | 未記錄 | 0 | 0 | 0 | 0 | — |'
  metrics --all; [ "$status" -eq 0 ]
  eq "$(rates)" '| claude | S | 未記錄 | 未記錄 | 1 | — | — | — | — | 未記錄模型 |
| claude | L | 未記錄 | 未記錄 | 1 | — | — | — | — | 未記錄模型 |'
}

@test "tierstats AC5 升級到一半：有模型行的照新規則、舊的未記錄；舊原席＋handoff 模型行分兩列" {
  mk 2026-09-01-half <<'EOF'
2026-09-01T10:01 wave-open 1 base aaa members a(M) b(M)
2026-09-01T10:02 spawn half-a (claude M)
2026-09-01T10:02 spawn half-b (claude M)
2026-09-01T10:03 spawn half-c (claude M)
2026-09-01T10:03 model 1 half-c dev claude M zeta/high
2026-09-01T10:04 rework 1 a qa
2026-09-01T10:05 spawn half-a (claude L) handoff
2026-09-01T10:05 model 1 half-a dev claude L opus/high handoff
2026-09-01T10:06 spawn half-a (claude L) resume
2026-09-01T10:06 model 1 half-a dev claude L opus/high resume
2026-09-01T10:20 wave-close 1 tests ok (x) 3 agents closed
EOF
  metrics half; [ "$status" -eq 0 ]
  eq "$(seats)" '| 1 | a | claude | M | 未記錄 | 未記錄 | 0 | 1 | 0 | 0 | — |
| 1 | b | claude | M | 未記錄 | 未記錄 | 0 | 0 | 0 | 0 | — |
| 1 | c | claude | M | zeta | high | 0 | 0 | 0 | 0 | 通過 |
| 1 | a | claude | L | opus | high | 0 | 0 | 0 | 0 | 接手 |'
  metrics --all; [ "$status" -eq 0 ]
  eq "$(rates)" '| claude | M | zeta | high | 1 | 1 | 100% | 0 | 0 | 樣本不足 |
| claude | M | 未記錄 | 未記錄 | 2 | — | — | — | — | 未記錄模型 |'
}

@test "tierstats AC6 四份夾具的席次人數＝人手算數，全是未記錄" {
  local t want
  put highfix 2026-09-19-highfix; put flowgap 2026-09-19-flowgap
  put tasktab 2026-09-22-tasktab; put autofinish 2026-12-19-autofinish
  for t in 'highfix claude/L=1,claude/M=1,' 'flowgap claude/L=1,claude/M=3,' 'tasktab claude/M=7,' 'autofinish claude/L=1,claude/M=2,'; do
    want="${t#* }"; metrics "${t%% *}"; [ "$status" -eq 0 ]
    eq "$(seats | awk -F' *[|] *' '{ print $4 "/" $5 }' | LC_ALL=C sort | uniq -c | awk '{ printf "%s=%s,", $2, $1 }')" "$want"
    eq "$(seats | awk -F' *[|] *' '{ print $6 $7 $12 }' | sort -u)" '未記錄未記錄—'
  done
  metrics --all; [ "$status" -eq 0 ]
  eq "$(rates)" '| claude | M | 未記錄 | 未記錄 | 13 | — | — | — | — | 未記錄模型 |
| claude | L | 未記錄 | 未記錄 | 3 | — | — | — | — | 未記錄模型 |'
}

# ---- minorfix --------------------------------------------------------------------------------
@test "minorfix AC1 多 repo 結波：任一 repo failed 就算測試紅；指令含 failed 字樣但全綠不算" {
  local n line
  for n in 1 2 3 4 5 6 7; do
    case "$n" in
      1) line='api failed (./t.sh, forced) web ok (./t.sh)';;
      2) line='api ok (./t.sh) web failed (./t.sh, forced)';;
      3) line='api skipped (no change) web failed (./t.sh, forced)';;
      4) line='api ok ((cd api && ./t.sh)) web failed ((cd web && ./t.sh), forced)';;
      5) line='main ok (run failed-tests.sh)';;
      6) line="main ok (grep -c 'x failed (y)' log)";;
      7) line='api failed (./t.sh, forced)';;
    esac
    printf '2026-09-01T1%s:01 wave-open %s base aaa members a(M)\n' "$n" "$n"
    printf '2026-09-01T1%s:02 model %s mr-a dev claude M sonnet/high\n' "$n" "$n"
    printf '2026-09-01T1%s:03 wave-close %s tests %s 1 agents closed\n' "$n" "$n" "$line"
    [ "$n" != 7 ] || echo "2026-09-01T17:04 rework 7 none tests"
  done > "$PROJECT/mr.process"
  mk 2026-09-01-mr < "$PROJECT/mr.process"
  metrics mr; [ "$status" -eq 0 ]
  eq "$(section 波審查 | awk -F' *[|] *' '$2 ~ /^[0-9]+$/ { print $2, $6 }')" '1 1
2 1
3 1
4 1
5 0
6 0
7 1'
  eq "$(seats | awk -F' *[|] *' '{ print $2, $12 }')" '1 待歸屬
2 待歸屬
3 待歸屬
4 待歸屬
5 通過
6 通過
7 通過'
}

@test "minorfix AC3 時間節：dk-timeline 成功時的 stderr 不混進去" {
  printf '%s\n' '#!/usr/bin/env bash' 'echo "警告-STDERR" >&2' 'echo "| 任務 | stdout-only |"' > "$PROJECT/.dkbo/bin/dk-timeline"
  mk 2026-09-01-warn <<'EOF'
2026-09-01T10:00 task-new warn
EOF
  metrics warn; [ "$status" -eq 0 ]
  eq "$(section 時間 | grep .)" '| 任務 | stdout-only |'
  refute_grep -F '警告-STDERR' <<< "$output"
}

@test "minorfix AC3 時間節：dk-timeline 失敗時印錯誤的第一行" {
  printf '%s\n' '#!/usr/bin/env bash' 'echo "壞掉-第一行" >&2' 'echo "壞掉-第二行" >&2' 'exit 1' > "$PROJECT/.dkbo/bin/dk-timeline"
  mk 2026-09-01-bad <<'EOF'
2026-09-01T10:00 task-new bad
EOF
  metrics bad; [ "$status" -eq 0 ]
  eq "$(section 時間 | grep .)" 'dk-timeline 失敗：壞掉-第一行'
}

@test "minorfix3 AC1 repo 名以 failed 開頭的全綠結波行不算測試紅" {
  mk 2026-09-01-name <<'EOF'
2026-09-01T10:00 wave-open 1 base aaa members a(M)
2026-09-01T10:01 wave-close 1 tests failedjobs ok (t.sh) api ok (t.sh) 2 agents closed
EOF
  metrics name; [ "$status" -eq 0 ]
  eq "$(section 波審查 | awk -F' *[|] *' '$2 ~ /^[0-9]+$/ { print $2, $6 }')" '1 0'
}

# ---- 審查等級 --------------------------------------------------------------------------------
@test "tier: 單一任務列出每波等級；舊任務印未記錄；自由文字提到不算" {
  mk 2026-09-01-lv <<'P'
2026-09-01T10:01 wave-open 1 base aaa members x(M)
2026-09-01T10:02 tier 1 small lines 12 files 1: 程式 130 行以內；危險類別：無
2026-09-01T10:03 tier 1 heavy lines ? files ?: 判不出等級，當 heavy；危險類別：x
2026-09-01T10:04 wave-open 2 base bbb members x(M)
2026-09-01T10:05 tier 2 medium lines 200 files 3: 程式超過 130 行；危險類別：無
2026-09-01T10:06 ruling: tier 9 heavy lines 1 files 1: 隨口提到
P
  metrics lv; section 波審查 | grep -qx '審查等級：波 1 heavy（? 行）、波 2 medium（200 行）'
  put highfix 2026-09-19-highfix; metrics highfix; section 波審查 | grep -qx '審查等級：未記錄'
}
@test "tier: --all 按等級列任務數、審查抓到的 Important、審後才發現的；只算已合併，樣本不足標明" {
  mk 2026-09-01-hv <<'P'
2026-09-01T10:01 wave-open 1 base aaa members x(M)
2026-09-01T10:02 tier 1 small lines 5 files 1: a
2026-09-01T10:02 rework 1 x qa
2026-09-01T10:03 review 1 verdict a: important 2 / b: important 1
2026-09-01T10:04 rework 1 x qa
2026-09-01T10:05 wave-close 1 tests failed (t)
2026-09-01T10:06 wave-open 2 base bbb members x(M)
2026-09-01T10:07 tier 2 heavy lines 900 files 1: a
2026-09-01T10:08 review 2 verdict a: ok
2026-09-01T10:09 review task verdict a: important 1
2026-09-01T10:10 task-close merged abc
P
  mk 2026-09-02-run <<'P'
2026-09-01T10:02 tier 1 small lines 5 files 1: a
P
  mk 2026-09-03-old <<'P'
2026-09-01T10:01 wave-open 1 base aaa members x(M)
2026-09-01T10:03 review 1 verdict a: important 4
2026-09-01T10:10 task-close merged abc
P
  metrics --all; [ "$status" -eq 0 ]; local t; t=$(section 審查等級)
  for l in '| small | 0 | 0 | 0 | 樣本不足 |' '| medium | 0 | 0 | 0 | 樣本不足 |' '| heavy | 1 | 3 | 3 | 樣本不足 |' '| 未記錄 | 1 | 4 | 0 | 樣本不足 |'; do grep -qxF "$l" <<< "$t" || { echo "$t"; false; }; done
}
@test "tier: 滿 20 個任務就不標樣本不足" {
  local i; for i in $(seq 10 29); do printf '2026-09-01T10:02 tier 1 small lines 5 files 1: a\n2026-09-01T10:10 task-close merged abc\n' | mk "2026-09-$i-t$i"; done
  metrics --all; section 審查等級 | grep -qxF '| small | 20 | 0 | 0 |  |'
}
@test "dk-timeline 輸出很長時不會中途死掉（awk 提早離開 → SIGPIPE）" {
  printf '2026-09-01T10:02 tier 1 small lines 5 files 1: a\n2026-09-01T10:10 task-close merged abc\n' | mk 2026-09-01-long
  printf '#!/usr/bin/env bash\necho "| 任務 | a | b | 7m | — | — |"\necho "| 計畫 | a | b | 3m | — | — |"\nseq 60000\n' > "$DK_ROOT/bin/dk-timeline"
  metrics --all; [ "$status" -eq 0 ]; grep -qF '| merged | — | 7m | 3m |' <<< "$output"
}

# ── 流程級別（lanes AC3）────────────────────────────────────────────────────────
planned() { # 任務資料夾名 級別值（空字串＝不記 level 行） 必改數… — 每個必改數一輪；skip＝該輪全員略過
  local name="$1" level="$2" n=0 m; shift 2
  { echo "2026-09-01T10:00 task-new x"
    for m in "$@"; do
      n=$((n + 1)); echo "2026-09-01T10:01 brief-review round $n p1"
      if [ "$m" = skip ]; then echo "2026-09-01T10:02 brief-review skipped: 逾時"
      else echo "2026-09-01T10:02 brief-review verdict p1: 要改 $m 處"; fi
    done
    [ -z "$level" ] || echo "2026-09-01T10:05 level $level"
  } | mk "$name"
}
flows() { section 彙總 | grep '^流程級別' ; }

@test "lanes AC3: 單一任務多印流程級別；取最後一條 level 行、自由文字不算" {
  planned 2026-09-01-mid "中（人指定）" 2
  metrics mid; [ "$status" -eq 0 ]
  section 計畫審查 | grep -qx '流程級別：中（人指定）'
  printf '%s\n' "2026-09-01T10:06 level 大" "2026-09-01T10:07 ruling: level 中 是先前的判斷" >> "$M1/tasks/2026-09-01-mid/process.md"
  metrics mid; [ "$(section 計畫審查 | grep '^流程級別')" = "流程級別：大" ]
  planned 2026-09-01-bare 中
  metrics bare; [ "$(section 計畫審查 | grep -c .)" = 2 ]
  section 計畫審查 | grep -qx '—'; section 計畫審查 | grep -qx '流程級別：中'
}

@test "lanes AC3: --all 中／大／未分級 的任務數與有效輪平均（人指定併入、沒有有效輪不進平均）" {
  planned 2026-09-01-m1 中 2
  planned 2026-09-02-m2 "中（人指定）" 3 0
  planned 2026-09-03-m3 中 0
  planned 2026-09-04-b1 大 4 skip 0
  planned 2026-09-05-b2 "大（人指定）"
  planned 2026-09-06-old "" 2 1 0
  mkdir -p "$M1/tasks/2026-09-07-noproc"
  metrics --all; [ "$status" -eq 0 ]
  eq "$(flows)" "流程級別 中：3 個任務，計畫審查有效輪平均 1.3
流程級別 大：2 個任務，計畫審查有效輪平均 2.0
流程級別 未分級：2 個任務，計畫審查有效輪平均 3.0"
}

@test "lanes AC3: 某一級沒有任何有效輪 → —" {
  planned 2026-09-01-m1 中 skip
  metrics --all
  eq "$(flows)" "流程級別 中：1 個任務，計畫審查有效輪平均 —
流程級別 大：0 個任務，計畫審查有效輪平均 —
流程級別 未分級：0 個任務，計畫審查有效輪平均 —"
}

@test "lanes AC3: 收尾任務（settled 行）輪數與走勢照實算，不多算一輪" {
  planned 2026-09-01-settle 中 2
  printf '%s\n' "2026-09-01T10:06 brief-review settled 1: p1#1: 已改 / p1#2: 已改" >> "$M1/tasks/2026-09-01-settle/process.md"
  metrics settle; [ "$status" -eq 0 ]
  [ "$(section 計畫審查 | grep -c '^- ')" = 1 ]
  section 計畫審查 | grep -qx '必改數走勢：第1輪 2'
  metrics --all
  flows | grep -qx '流程級別 中：1 個任務，計畫審查有效輪平均 1.0'
}

@test "lanes AC3: 全無 level 行時不印流程級別" {
  planned 2026-09-01-old "" 2 0
  metrics old; [ "$status" -eq 0 ]; refute_grep '流程級別' <<< "$output"
  metrics --all; [ "$status" -eq 0 ]; refute_grep '流程級別' <<< "$output"
  [ "$(section 彙總 | tail -n 4 | grep -c .)" -ge 3 ]
  section 彙總 | grep -qx '修復波總數：0'
}

@test "lanes AC3: tier 與 level 行並存，審查等級與流程級別各算各的" {
  mk 2026-09-01-both <<'P'
2026-09-01T10:00 level 中
2026-09-01T10:01 wave-open 1 base aaa members x(M)
2026-09-01T10:02 tier 1 heavy lines 900 files 1: a
2026-09-01T10:10 task-close merged abc
P
  metrics both; [ "$status" -eq 0 ]
  section 計畫審查 | grep -qx '流程級別：中'
  section 波審查 | grep -qx '審查等級：波 1 heavy（900 行）'
  metrics --all
  section 審查等級 | grep -qxF '| heavy | 1 | 0 | 0 | 樣本不足 |'
  section 審查等級 | grep -qxF '| 未記錄 | 0 | 0 | 0 | 樣本不足 |'
  flows | grep -qx '流程級別 中：1 個任務，計畫審查有效輪平均 —'
}
