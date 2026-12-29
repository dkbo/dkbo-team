load ../helpers
setup() { setup_project; d=$(fixture_task login 使用者登入); . "$DK_ROOT/lib/common.sh"; }
teardown() { teardown_project; }

use_fixture() { # $1=fixture 短名 $2=任務短名 — 把真 log 放進一個任務資料夾，再用 dk-timeline <task> 讀
  mkdir -p "$DK_ROOT/tasks/2026-09-19-$2"
  cp "$REPO_ROOT/tests/fixtures/$1-process.md" "$DK_ROOT/tasks/2026-09-19-$2/process.md"
}

@test "dk_ts_minutes 純算術換算，跨月跨年閏年都對" {
  [ "$(dk_ts_minutes 1970-01-01T00:00)" = 0 ]
  [ "$(( $(dk_ts_minutes 2026-09-20T00:00) - $(dk_ts_minutes 2026-09-19T00:00) ))" = 1440 ]
  [ "$(( $(dk_ts_minutes 2026-02-01T01:00) - $(dk_ts_minutes 2026-01-31T23:00) ))" = 120 ]      # 跨月
  [ "$(( $(dk_ts_minutes 2026-01-01T00:00) - $(dk_ts_minutes 2025-12-31T23:59) ))" = 1 ]        # 跨年
  [ "$(( $(dk_ts_minutes 2024-03-01T00:00) - $(dk_ts_minutes 2024-02-28T00:00) ))" = 2880 ]     # 閏年多一天
  [ "$(( $(dk_ts_minutes 2026-03-01T00:00) - $(dk_ts_minutes 2026-02-28T00:00) ))" = 1440 ]
  [ "$(( $(dk_ts_minutes 2000-03-01T00:00) - $(dk_ts_minutes 2000-02-28T00:00) ))" = 2880 ]     # 400 的倍數是閏年
  [ "$(( $(dk_ts_minutes 1900-03-01T00:00) - $(dk_ts_minutes 1900-02-28T00:00) ))" = 1440 ]     # 100 的倍數不是
  [ "$(dk_ts_minutes 2026-09-08T08:09)" = "$(( $(dk_ts_minutes 2026-09-08T00:00) + 489 ))" ]    # 08/09 不可當八進位
  run dk_ts_minutes 2026-09-19; [ "$status" -ne 0 ]; [ -z "$output" ]
  run dk_ts_minutes "2026-13-01T00:00"; [ "$status" -ne 0 ]
}

@test "AC8 highfix：與人手算的數字逐列一致" {
  use_fixture highfix highfix
  run dk-timeline highfix; [ "$status" -eq 0 ]
  [[ "$output" == *"| 任務 | 2026-09-19T20:39 | 2026-09-19T21:45 | 66m | — | — |"* ]]
  [[ "$output" == *"| 計畫 | 2026-09-19T20:39 | 2026-09-19T20:45 | 6m | — | — |"* ]]
  [[ "$output" == *"| 波 1 | 2026-09-19T20:45 | 2026-09-19T21:12 | 27m | 19m | 7m |"* ]]
  [[ "$output" == *"| 波 2 | 2026-09-19T21:23 | 2026-09-19T21:39 | 16m | 1m | 3m |"* ]]
  [[ "$output" == *"| 結案 | 2026-09-19T21:39 | 2026-09-19T21:45 | 6m | — | — |"* ]]
}

@test "AC8 flowgap：四波、審查取最後一則 verdict、關波取最後一次 wave-close" {
  use_fixture flowgap flowgap
  run dk-timeline flowgap; [ "$status" -eq 0 ]
  [[ "$output" == *"| 任務 | 2026-09-19T14:32 | 2026-09-19T19:11 | 279m | — | — |"* ]]
  [[ "$output" == *"| 計畫 | 2026-09-19T14:32 | 2026-09-19T14:47 | 15m | — | — |"* ]]
  [[ "$output" == *"| 波 1 | 2026-09-19T14:47 | 2026-09-19T17:15 | 148m | 22m | 125m |"* ]]   # 15:37 那次 wave-close 是失敗的，取最後一次
  [[ "$output" == *"| 波 2 | 2026-09-19T17:15 | 2026-09-19T17:31 | 16m | 1m | 4m |"* ]]
  [[ "$output" == *"| 波 3 | 2026-09-19T17:31 | 2026-09-19T17:52 | 21m | 0m | 5m |"* ]]
  [[ "$output" == *"| 波 4 | 2026-09-19T18:06 | 2026-09-19T18:29 | 23m | 0m | 6m |"* ]]
  [[ "$output" == *"| 結案 | 2026-09-19T18:29 | 2026-09-19T19:11 | 42m | — | — |"* ]]
}

@test "AC8 跨日樣本：日期進位，時長與 highfix 逐欄相同" {
  use_fixture crossday crossday
  run dk-timeline crossday; [ "$status" -eq 0 ]
  [[ "$output" == *"| 任務 | 2026-09-19T23:39 | 2026-09-20T00:45 | 66m | — | — |"* ]]
  [[ "$output" == *"| 波 1 | 2026-09-19T23:45 | 2026-09-20T00:12 | 27m | 19m | 7m |"* ]]
  [[ "$output" == *"| 波 2 | 2026-09-20T00:23 | 2026-09-20T00:39 | 16m | 1m | 3m |"* ]]
}

@test "dk_dev_done_at：取第一次派審查前最後一次交件；沒派審查取最後一次；重開波重算" {
  p="$BATS_TEST_TMPDIR/p.md"
  printf '%s\n' '2026-01-01T00:00 wave-open 1 base a' '2026-01-01T00:10 dev-done wave 1 (1: a)' '2026-01-01T00:14 dev-done wave 1 (1: a)' \
    '2026-01-01T00:14 review 1 spawned x-reviewer-a(claude)' '2026-01-01T00:25 dev-done wave 1 (1: a)' '2026-01-01T00:26 review 1 spawned x-reviewer-b(claude)' > "$p"
  [ "$(dk_dev_done_at "$p" 1)" = 2026-01-01T00:14 ]
  sed -i '/ review /d' "$p"; [ "$(dk_dev_done_at "$p" 1)" = 2026-01-01T00:25 ]
  # 交件前就先派了審查：取派審查之後第一次交件
  printf '%s\n' '2026-01-01T01:00 wave-open 1 base b' '2026-01-01T01:01 review 1 spawned x-reviewer-a(claude)' '2026-01-01T01:09 dev-done wave 1 (1: a)' '2026-01-01T01:20 dev-done wave 1 (1: a)' '2026-01-01T01:30 dev-done wave 2 (1: a)' >> "$p"
  [ "$(dk_dev_done_at "$p" 1)" = 2026-01-01T01:09 ]
  [ -z "$(dk_dev_done_at "$p" 3)" ]
}

@test "AC7 未結案的任務算到現在並標進行中；缺來源印 —" {
  use_fixture highfix live
  sed -i '/ task-close /d' "$DK_ROOT/tasks/2026-09-19-live/process.md"
  sed -i '/ dev-done wave 2 /d; / review 2 spawned /d; / review 2 verdict /d' "$DK_ROOT/tasks/2026-09-19-live/process.md"
  run dk-timeline live; [ "$status" -eq 0 ]
  [[ "$output" == *"（進行中）"* ]]
  [[ "$output" == *"| 波 2 | 2026-09-19T21:23 | 2026-09-19T21:39 | 16m | — | — |"* ]]
  [[ "$output" == *"| 結案 | 2026-09-19T21:39 | — | — | — | — |"* ]]
}

@test "AC7 只讀：零 token、不寫任何檔，沒帶參數就讀綁定的任務" {
  use_fixture highfix highfix
  before=$(find "$DK_ROOT" -type f | sort); : > "$HERDR_STUB_LOG"
  run dk-timeline highfix; [ "$status" -eq 0 ]
  [ ! -s "$HERDR_STUB_LOG" ]                       # 一次 herdr 都沒呼叫
  [ "$(find "$DK_ROOT" -type f | sort)" = "$before" ]
  echo "2026-09-19T10:00 task-new login" > "$d/process.md"
  run dk-timeline; [ "$status" -eq 0 ]; [[ "$output" == *"| 任務 | 2026-09-19T10:00 |"* ]]
  run dk-timeline nosuchtask; [ "$status" -eq 1 ]
}

@test "AC10 文件：dk-timeline 在 SKILL 與三份 README 都有一句" {
  grep -q 'dk-timeline' "$REPO_ROOT/.dkbo/skills/run/SKILL.md"
  for f in .dkbo/MANUAL.md README.md README.en.md; do grep -q 'dk-timeline' "$REPO_ROOT/$f"; done
}
@test "AC7: wave-refresh 不影響 dk-timeline 的波起訖（仍以 wave-open N 為準）" {
  use_fixture highfix refreshed
  echo "2026-09-19T21:00 wave-refresh 1 members backend qa" >> "$DK_ROOT/tasks/2026-09-19-refreshed/process.md"
  run dk-timeline refreshed; [ "$status" -eq 0 ]
  [[ "$output" == *"| 波 1 | 2026-09-19T20:45 | 2026-09-19T21:12 | 27m | 19m | 7m |"* ]]
}
@test "AC14 文件：解除熔斷那條寫明標記檔不要刪" {
  grep -q '同任務內解除熔斷' "$REPO_ROOT/.dkbo/skills/run/SKILL.md"
  grep -q '標記檔不要刪' "$REPO_ROOT/.dkbo/skills/run/SKILL.md"
}

# ---- 花在哪（分段表）
split_task() { # 行… → 在任務 split 放一份 process.md 並跑 dk-timeline
  mkdir -p "$DK_ROOT/tasks/2026-09-19-split"
  printf '%s\n' "$@" > "$DK_ROOT/tasks/2026-09-19-split/process.md"
  run dk-timeline split; [ "$status" -eq 0 ]
}
has_line() { grep -qxF "$1" <<< "$output" || { echo "缺這行：$1"; echo "$output"; return 1; }; }
T=2026-01-01T

@test "分段：計畫、寫程式、審查（含修必改）、等測試、其他、合計，加起來等於任務時長" {
  split_task "${T}00:00 task-new split" "${T}00:10 gate1 approved" "${T}00:11 wave-open 1 base a" \
    "${T}00:41 dev-done wave 1 (1: a)" "${T}00:42 review 1 spawned x-reviewer-a(claude)" "${T}00:50 review 1 verdict a: important 1" \
    "${T}01:00 dev-done wave 1 (1: a)" "${T}01:05 review 1 verdict a: ok" "${T}01:10 wave-close 1 tests failed (x)" \
    "${T}01:20 wave-close 1 tests ok (x) 1 agents closed" "${T}01:21 review task spawned x-reviewer-b(claude)" \
    "${T}01:31 review task verdict b: ok" "${T}01:35 task-close merged abc"
  has_line '| 計畫與審計畫 | 10m |'
  has_line '| 寫程式 | 30m |'
  has_line '| 審查來回（含修必改） | 34m |'
  has_line '| 等測試與結波 | 15m |'
  has_line '| 其他（結案與空檔） | 6m |'
  has_line '| 合計 | 95m |'
}

@test "分段：沒有 review N spawned 就用派工的 model 行；r3: 複看算 verdict；dev 不含返工" {
  split_task "${T}00:00 task-new split" "${T}00:10 gate1 approved" "${T}00:11 wave-open 1 base a" \
    "${T}00:41 dev-done wave 1 (1: a)" "${T}00:43 model - x-reviewer-p1 review claude L" "${T}00:43 model 1 x-reviewer-a review claude L opus/low" \
    "${T}00:50 review 1 verdict a: important 1" "${T}01:00 dev-done wave 1 (1: a)" "${T}01:05 review 1 r3: a ok" \
    "${T}01:20 wave-close 1 tests ok (x) 1 agents closed" "${T}01:20 task-close merged abc"
  has_line '| 波 1 | 2026-01-01T00:11 | 2026-01-01T01:20 | 69m | 30m | 22m |'
  has_line '| 寫程式 | 30m |'
  has_line '| 審查來回（含修必改） | 24m |'
  has_line '| 等測試與結波 | 15m |'
}

@test "分段：缺來源印 —，不做部分加總；略過審查的波審查 0 分" {
  split_task "${T}00:00 task-new split" "${T}00:11 wave-open 1 base a" "${T}00:41 dev-done wave 1 (1: a)" \
    "${T}00:41 review 1 skipped: 純文件" "${T}00:45 wave-close 1 tests ok (x) 0 agents closed" "${T}00:46 wave-open 2 base b"
  has_line '| 計畫與審計畫 | — |'
  has_line '| 寫程式 | — |'
  has_line '| 審查來回（含修必改） | — |'
  has_line '| 等測試與結波 | — |'
  has_line '| 其他（結案與空檔） | — |'
  sed -i '/ wave-open 2 /d' "$DK_ROOT/tasks/2026-09-19-split/process.md"
  run dk-timeline split
  has_line '| 寫程式 | 30m |'
  has_line '| 審查來回（含修必改） | 0m |'
  has_line '| 等測試與結波 | 4m |'
}

@test "分段：整枝評議派了沒回 → 審查印 —" {
  split_task "${T}00:00 task-new split" "${T}00:10 gate1 approved" "${T}00:11 wave-open 1 base a" \
    "${T}00:41 dev-done wave 1 (1: a)" "${T}00:42 review 1 verdict a: ok" "${T}00:45 wave-close 1 tests ok (x) 1 agents closed" \
    "${T}00:46 review task spawned x-reviewer-b(claude)"
  has_line '| 審查來回（含修必改） | — |'
  has_line '| 寫程式 | 30m |'
}

@test "分段：--force 關波算關成；紅了之後的複看算等測試；qa 的派工行不是派審查" {
  split_task "${T}00:00 task-new split" "${T}00:10 gate1 approved" "${T}00:11 wave-open 1 base a" \
    "${T}00:11 model 1 x-qa review claude M" "${T}00:41 dev-done wave 1 (1: a)" "${T}00:42 review 1 spawned b" "${T}00:50 review 1 verdict a: important 1" \
    "${T}00:55 wave-close 1 tests failed (x)" "${T}01:05 dev-done wave 1 (1: a)" "${T}01:10 review 1 verdict a: ok" \
    "${T}01:20 wave-close 1 tests failed (x, forced) 3 agents closed" "${T}01:20 task-close merged abc"
  has_line '| 審查來回（含修必改） | 9m |'
  has_line '| 等測試與結波 | 30m |'
  split_task "${T}00:00 task-new split" "${T}00:11 wave-open 1 base a" "${T}00:11 model 1 x-qa review claude M" \
    "${T}00:41 dev-done wave 1 (1: a)" "${T}01:41 dev-done wave 1 (1: a)" "${T}01:42 review 1 skipped: docs" \
    "${T}01:45 wave-close 1 tests ok (x) 1 agents closed"
  has_line '| 寫程式 | 90m |'
  # 有裁定、沒有任何派審查的紀錄、裁定後又交件：寫程式與審查都算不出來
  split_task "${T}00:00 task-new split" "${T}00:11 wave-open 1 base a" "${T}00:41 dev-done wave 1 (1: a)" \
    "${T}00:50 review 1 verdict a: important 1" "${T}01:05 dev-done wave 1 (1: a)" "${T}01:20 wave-close 1 tests ok (x) 1 agents closed"
  has_line '| 寫程式 | — |'
  has_line '| 審查來回（含修必改） | — |'
}

@test "分段：交件前就派審查、dev-done 比第一則裁定晚 → 寫程式與審查都印 —" {
  split_task "${T}00:00 task-new split" "${T}00:11 wave-open 1 base a" "${T}00:40 review 1 spawned b" \
    "${T}00:50 review 1 verdict a: important 1" "${T}02:00 review 1 verdict a: ok" "${T}02:05 dev-done wave 1 (1: a)" \
    "${T}02:10 wave-close 1 tests ok (x) 1 agents closed"
  has_line '| 寫程式 | — |'
  has_line '| 審查來回（含修必改） | — |'
  has_line '| 等測試與結波 | 10m |'
}

@test "分段：波還沒關、整枝評議重派還沒回 → 審查印 —" {
  split_task "${T}00:00 task-new split" "${T}00:11 wave-open 1 base a" "${T}00:41 dev-done wave 1 (1: a)" \
    "${T}00:50 review 1 verdict a: important 1"
  has_line '| 審查來回（含修必改） | — |'
  split_task "${T}00:00 task-new split" "${T}00:11 wave-open 1 base a" "${T}00:41 dev-done wave 1 (1: a)" \
    "${T}00:42 review 1 verdict a: ok" "${T}00:45 wave-close 1 tests ok (x) 1 agents closed" "${T}00:46 review task spawned b" \
    "${T}00:56 review task verdict b: important 1" "${T}01:10 review task spawned b"
  has_line '| 審查來回（含修必改） | — |'
}

@test "分段：整枝評議在波還開著時派出，重疊的時間只算一次" {
  split_task "${T}00:00 task-new split" "${T}00:10 gate1 approved" "${T}00:11 wave-open 1 base a" \
    "${T}00:41 dev-done wave 1 (1: a)" "${T}00:42 review task spawned b" "${T}00:50 review 1 verdict a: ok" \
    "${T}01:00 wave-close 1 tests ok (x) 1 agents closed" "${T}01:07 review task(2nd) verdict b: ok" "${T}01:10 task-close merged abc"
  has_line '| 審查來回（含修必改） | 16m |'
  has_line '| 其他（結案與空檔） | 4m |'
}
