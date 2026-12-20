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

@test "AC1 五節標題逐字、依序；時間節原樣附上 dk-timeline" {
  put highfix 2026-09-19-highfix
  metrics highfix; [ "$status" -eq 0 ]
  [ "$(printf '%s\n' "$output" | grep '^## ' | tr '\n' ',')" = "## 中斷,## 計畫審查,## 波審查,## 結案,## 時間," ]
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
  metrics --all; [ "$status" -eq 0 ]
  local row
  row=$(printf '%s\n' "$output" | grep '^| proj-one | 2026-09-19-flowgap |')
  [ "$(printf '%s\n' "$row" | awk -F' [|] ' '{ print $18 }')" = 6 ]
  [ "$(printf '%s\n' "$row" | awk -F' [|] ' '{ print $19 }')" = "$per_imp" ]
  [[ "$(section 彙總)" == *"波審查 Important 總數：$per_imp"* ]] || [[ "$output" == *"波審查 Important 總數：$per_imp"* ]]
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
  touch "$PROJECT/marker"; sleep 1
  metrics --all "$M2"; [ "$status" -eq 0 ]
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
