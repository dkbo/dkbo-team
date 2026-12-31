load ../helpers
load 28_brief_review
# 28_brief_review.bats 的後半（拆成兩檔讓 CI 能分開同時跑）。
@test "brloop AC4b: 全員 pane 都在時帶 --kinds → 照常送、印警告、不開 pane" {
  round1 claude
  run dk-brief-review --recheck --kinds codex; [ "$status" -eq 0 ]
  [[ "$output" == *"--kinds"* ]]; refute_grep '^agent start' "$HERDR_STUB_LOG"
  grep -q -- '-> login-reviewer-p1 \[TASK\] 第 2 輪複看' "$d/messages.log"
}
@test "brloop AC4b: 已收斂 --recheck → 照常送出、記 round 2、提示這是收斂後的再審" {
  have_request; dk-brief-review --kinds claude >/dev/null; rep p1 1 '可以開工'; bl "verdict p1: 可以開工"; : > "$HERDR_STUB_LOG"
  run dk-brief-review --recheck; [ "$status" -eq 0 ]; [[ "$output" == *"已收斂，這一輪是收斂後的再審"* ]]
  grep -q -- '-> login-reviewer-p1 \[TASK\] 第 2 輪複看' "$d/messages.log"; refute_grep '^agent start' "$HERDR_STUB_LOG"
  [ "$(grep ' brief-review round ' "$d/process.md" | tail -1 | cut -d' ' -f2-)" = "brief-review round 2 p1" ]
}
@test "brloop AC4b: 第 2 輪收斂後 --recheck 送出並記 round 3" {
  round1 claude; bl "round 2 p1"; rep p1 2 '可以開工'; bl "verdict p1: 可以開工"
  run dk-brief-review --recheck; [ "$status" -eq 0 ]; [[ "$output" == *"已收斂，這一輪是收斂後的再審"* ]]
  grep -q -- '-> login-reviewer-p1 \[TASK\] 第 3 輪複看，見 briefs/reviewer-p1.r3.md$' "$d/messages.log"
  [ "$(grep ' brief-review round ' "$d/process.md" | tail -1 | cut -d' ' -f2-)" = "brief-review round 3 p1" ]
}
@test "brloop AC4b: 第 4 輪收斂 → --recheck 不受上限擋，記 round 5；帶 --over-cap 仍擋且沒有新行" {
  local i=1 m
  have_request; dk-brief-review --kinds claude >/dev/null
  for m in 4 4 3 0; do
    [ "$i" = 1 ] || bl "round $i p1"
    if [ "$m" = 0 ]; then rep p1 "$i" '可以開工'; bl "verdict p1: 可以開工"
    else rep p1 "$i" "要改 $m 處"; bl "verdict p1: 要改 $m 處"; fi
    i=$((i+1))
  done
  n=$(lines)
  run dk-brief-review --recheck --over-cap "再審一輪"; [ "$status" -eq 1 ]
  [ "$(lines)" -eq "$n" ]; refute_grep '\[TASK\]' "$d/messages.log"
  run dk-brief-review --recheck; [ "$status" -eq 0 ]
  [ "$(grep ' brief-review round ' "$d/process.md" | tail -1 | cut -d' ' -f2-)" = "brief-review round 5 p1" ]
  refute_grep ' brief-review over-cap' "$d/process.md"
}
@test "brloop AC4b: 4 輪未收斂 --recheck → 擋、不派不送、含走勢與三個選項" {
  four_rounds; n=$(lines)
  run dk-brief-review --recheck; [ "$status" -eq 1 ]
  [[ "$output" == *"必改數走勢：第1輪 4 → 第2輪 4 → 第3輪 3 → 第4輪 2"* ]]; [[ "$output" == *"停下來"* ]]
  [[ "$output" == *"--over-cap"* ]]; [[ "$output" == *"--abandon"* ]]
  [ "$(lines)" -eq "$n" ]; refute_grep '^agent start' "$HERDR_STUB_LOG"; refute_grep '\[TASK\]' "$d/messages.log"
}
@test "brloop AC4d: 4 輪未收斂 --recheck --over-cap → 送出，over-cap 行在 round 5 行之前" {
  four_rounds
  run dk-brief-review --recheck --over-cap "再審一輪"; [ "$status" -eq 0 ]
  grep -q -- '-> login-reviewer-p1 \[TASK\] 第 5 輪複看' "$d/messages.log"
  [ "$(grep ' brief-review \(over-cap\|round 5\)' "$d/process.md" | cut -d' ' -f2-)" = "$(printf 'brief-review over-cap: 再審一輪\nbrief-review round 5 p1')" ]
}
@test "brloop AC4d: 未到上限帶 --over-cap → 擋且沒有任何新行" {
  round1 claude; n=$(lines)
  run dk-brief-review --recheck --over-cap "再審一輪"; [ "$status" -eq 1 ]
  [[ "$output" == *"未到上限，不用 --over-cap，直接 --recheck"* ]]
  [ "$(lines)" -eq "$n" ]; refute_grep '\[TASK\]' "$d/messages.log"
}
@test "brloop AC4d: --over-cap 原話不合法 → 擋且沒有任何新行" {
  four_rounds; n=$(lines)
  run dk-brief-review --recheck --over-cap 'a$b'; [ "$status" -eq 1 ]
  run dk-brief-review --recheck --over-cap ""; [ "$status" -eq 1 ]
  [ "$(lines)" -eq "$n" ]
}
@test "brloop AC4c: 複看範本逐字沿用第 1 輪的報告格式段，並要求整份重讀" {
  t="$DK_ROOT/templates/brief-reviewer-recheck.md"
  diff <(sed -n '/^## 需求覆蓋$/,/^一行，只能是/p' "$DK_ROOT/templates/brief-reviewer-plan.md") \
       <(sed -n '/^## 需求覆蓋$/,/^一行，只能是/p' "$t")
  grep -q '整份' "$t"; grep -q '從頭讀' "$t"; grep -q '{{ROUND}}' "$t"; grep -q '{{PREV}}' "$t"
  grep -q 'status: working' "$t"; grep -qF '[DONE] brief-review r{{ROUND}}' "$t"
  grep -q '替補' "$t"; refute_grep '也不只核對你上一輪的清單' "$t"
}
@test "minorfix3 AC4: 第 1 輪首段提示照舊；--recheck 派的替補拿到 r2 報告路徑，切片一致" {
  have_request; dk-brief-review --kinds claude >/dev/null
  [[ "$(prompt_of p1)" == *"報告檔是 $d/state/reviewer-p1.report.md（"* ]]
  rep p1 1 '要改 2 處'; bl "verdict p1: 要改 2 處"; close_pane p1
  run dk-brief-review --recheck; [ "$status" -eq 0 ]
  [[ "$(prompt_of p2)" == *"報告檔是 $d/state/reviewer-p2.r2.report.md（"* ]]
  grep -qF "$d/state/reviewer-p2.r2.report.md" "$d/briefs/reviewer-p2.md"
  refute_grep -F '也不是首段提示裡的路徑' "$d/briefs/reviewer-p2.md"
  grep -qF '以這裡的路徑為準' "$d/briefs/reviewer-p2.md"
  refute_grep -F -- '--report' "$d/process.md"
}
@test "minorfix3 AC4: 第 2 輪的輪內補派也拿到 r2 報告路徑" {
  round1 "claude codex"
  HERDR_STUB_MISSING="login-reviewer-p2 $(pane_of p2)" run dk-brief-review --recheck; [ "$status" -eq 1 ]
  close_pane p2
  run dk-brief-review --kinds codex; [ "$status" -eq 0 ]
  [[ "$(prompt_of p3)" == *"報告檔是 $d/state/reviewer-p3.r2.report.md（"* ]]
}
@test "lanes AC4: 第 1、2 輪各存一份該輪讀的 brief；輪內補派不覆寫" {
  have_request; cp "$d/brief.md" v1; dk-brief-review --kinds claude >/dev/null; cmp v1 "$(snap 1)"
  echo '補派前改了一句' >> "$d/brief.md"
  dk-brief-review --kinds agy >/dev/null; cmp v1 "$(snap 1)"
  rep p1 1 '要改 1 處'; rep p2 1 '可以開工'; bl "verdict p1: 要改 1 處 / p2: 可以開工"
  echo '第 2 輪的內容' >> "$d/brief.md"; cp "$d/brief.md" v2
  dk-brief-review --recheck >/dev/null 2>&1; cmp v2 "$(snap 2)"; cmp v1 "$(snap 1)"
}
@test "lanes AC4: 派工失敗（沒有 round 行）後改過 brief 再跑，快照更新" {
  have_request; HERDR_STUB_FAIL="agent start" run dk-brief-review; [ "$status" -eq 1 ]
  refute_grep ' brief-review round' "$d/process.md"
  echo '失敗後改的' >> "$d/brief.md"; dk-brief-review --kinds claude >/dev/null; cmp "$d/brief.md" "$(snap 1)"
  rep p1 1 '要改 1 處'; bl "verdict p1: 要改 1 處"
  HERDR_STUB_MISSING="login-reviewer-p1 $(pane_of p1)" run dk-brief-review --recheck; [ "$status" -eq 1 ]
  echo '第 2 輪送不出之後改的' >> "$d/brief.md"; dk-brief-review --recheck >/dev/null 2>&1; cmp "$d/brief.md" "$(snap 2)"
}
@test "lanes AC5: 續看的人第 2 輪拿到窄版：diff 在切片裡、列出前一輪報告、diff 裡的 {{…}} 不被換掉" {
  lv 大; round1 claude
  sed -i 's/空密碼回 400/空密碼回 422 {{REPORT}} {{DIFF}} a\&b/' "$d/brief.md"
  run dk-brief-review --recheck; [ "$status" -eq 0 ]
  s="$d/briefs/reviewer-p1.r2.md"; narrow "$s"; refute_grep '從頭讀' "$s"
  grep -qF -- '-- [ ] POST /login 空密碼回 400（檢查：跑測試）' "$s"
  grep -qF -- '+- [ ] POST /login 空密碼回 422 {{REPORT}} {{DIFF}} a&b（檢查：跑測試）' "$s"
  grep -qF "$d/state/reviewer-p1.report.md" "$s"; grep -qF "$d/state/reviewer-p1.r2.report.md" "$s"
  grep -qF "$d/brief.md" "$s"; grep -qF "$d/request.md" "$s"
}
@test "review b-I2: 窄版切片也附級別那一句，標的是現在的級別" {
  lv 大; round1 claude; sed -i 's/^級別：.*/級別：中/' "$d/brief.md"
  run dk-brief-review --recheck; [ "$status" -eq 0 ]
  s="$d/briefs/reviewer-p1.r2.md"; narrow "$s"; [ "$(grep -c '^流程級別.*這份標的是 `中`.*算必改' "$s")" -eq 1 ]
}
@test "review b-I1: 佇列目錄已移除、.task.env 有佇列記號 → 整份重讀" {
  lv 大; round1 claude; echo 'DK_QUEUED="1"' >> "$d/.task.env"
  run dk-brief-review --recheck; [ "$status" -eq 0 ]; full "$d/briefs/reviewer-p1.r2.md"
}
@test "lanes AC5: 窄版範本的報告格式段（含結論）與第 1 輪範本逐字相同，並要求逐條核對" {
  t="$DK_ROOT/templates/brief-reviewer-diff.md"
  fmt() { sed -n '/^## 需求覆蓋$/,/^一行，只能是/p' "$1"; }
  [ -n "$(fmt "$t")" ]; diff <(fmt "$DK_ROOT/templates/brief-reviewer-plan.md") <(fmt "$t")
  grep -q '引用到' "$t"; grep -q '逐條核對' "$t"; grep -qF '[DONE] brief-review r{{ROUND}}' "$t"
}
@test "lanes AC5: 替補拿整份重讀的切片" {
  lv 大; round1 claude; close_pane p1
  run dk-brief-review --recheck; [ "$status" -eq 0 ]; full "$d/briefs/reviewer-p2.md"; full "$d/briefs/reviewer-p2.r2.md"
}
@test "lanes AC5: 第 1 輪沒交過結論的人續看 → 整份重讀，交過的人照拿窄版" {
  lv 大; round1 "claude codex"; rm "$d/state/reviewer-p2.report.md"
  run dk-brief-review --recheck; [ "$status" -eq 0 ]
  narrow "$d/briefs/reviewer-p1.r2.md"; full "$d/briefs/reviewer-p2.r2.md"
}
@test "lanes AC5: 已有 2 個有效輪 → 整份重讀" {
  lv 大; round1 claude; dk-brief-review --recheck >/dev/null 2>&1; rep p1 2 '要改 1 處'; bl "verdict p1: 要改 1 處"
  run dk-brief-review --recheck; [ "$status" -eq 0 ]; full "$d/briefs/reviewer-p1.r3.md"
}
@test "lanes AC5: 第 1 輪全員 skipped → 整份重讀" {
  lv 大; have_request; dk-brief-review --kinds claude >/dev/null; bl "verdict p1: skipped (逾時)"
  run dk-brief-review --recheck; [ "$status" -eq 0 ]; full "$d/briefs/reviewer-p1.r2.md"
}
@test "lanes AC5: 佇列任務 → 整份重讀" {
  lv 大; round1 claude; mkdir -p "$DK_ROOT/.sessions/queue/login"
  run dk-brief-review --recheck; [ "$status" -eq 0 ]; full "$d/briefs/reviewer-p1.r2.md"
}
@test "lanes AC5: 沒有級別行 → 整份重讀" {
  round1 claude; [ -f "$(snap 1)" ]
  run dk-brief-review --recheck; [ "$status" -eq 0 ]; full "$d/briefs/reviewer-p1.r2.md"
}
@test "lanes AC5: 快照不在 → 整份重讀" {
  lv 大; round1 claude; rm "$(snap 1)"
  run dk-brief-review --recheck; [ "$status" -eq 0 ]; full "$d/briefs/reviewer-p1.r2.md"
}
@test "lanes AC8: 級別：中 → 第 1 輪切片多一句：該是大卻標中算必改、檢查方法沒有分界算必改" {
  lv 中; have_request; dk-brief-review --kinds claude >/dev/null
  l=$(level_line); [ "$(printf '%s\n' "$l" | wc -l)" -eq 1 ]
  for w in '`中`' dk-tier DK_RISK_PATHS 時序 安全閘 合併 範圍大 必改 檢查方法; do [[ "$l" == *"$w"* ]] || { echo "缺 $w"; false; }; done
  [ "$(grep -nF "$(printf '%s' "$l" | cut -c3-)" "$d/briefs/reviewer-p1.md" | cut -d: -f1)" -lt "$(grep -n '^## 報告寫到' "$d/briefs/reviewer-p1.md" | cut -d: -f1)" ]
}
@test "lanes AC8: 級別：中（人指定）→ 那一句寫明只進 Minor" {
  lv '中（人指定）'; have_request; dk-brief-review --kinds claude >/dev/null
  l=$(level_line); [[ "$l" == *'這份標的是 `中（人指定）`'* ]]; [[ "$l" == *'`中（人指定）` 只寫進 Minor'* ]]
}
@test "lanes AC8: 沒有級別行 → 第 1 輪切片沒有這一句" {
  have_request; dk-brief-review --kinds claude >/dev/null
  run level_line; [ -z "$output" ]; refute_grep '流程級別' "$d/briefs/reviewer-p1.md"
}
@test "subworker AC7: 沒有 herdr 時開得了計畫審查；--recheck 在名單上印續傳訊、不在就派替補" {
  sub_plan; run dk-brief-review --kinds "claude claude"; [ "$status" -eq 0 ]; [ "$(grep -c '^subagent_type: ' <<< "$output")" -eq 2 ]
  grep -q ' brief-review spawned login-reviewer-p1(claude) login-reviewer-p2(claude)$' "$d/process.md"; grep -q ' brief-review round 1 p1 p2$' "$d/process.md"
  dk-process "agent-id login-reviewer-p1 a1"; printf '## 結論\n要改 1 處\n' | tee "$d/state/reviewer-p1.report.md" > "$d/state/reviewer-p2.report.md"
  dk-process "brief-review verdict p1: 要改 1 處 / p2: 要改 1 處"; dk-wave-close --agent login-reviewer-p2 2>/dev/null
  run dk-brief-review --recheck; [ "$status" -eq 0 ]
  [[ "$output" == *"to: a1"* ]]; [[ "$output" == *"[TASK] from leader-login: 第 2 輪複看，見 briefs/reviewer-p1.r2.md"* ]]
  [[ "$output" == *"description: login-reviewer-p3"* ]]; grep -q ' brief-review round 2 p1 p3$' "$d/process.md"
  grep -q "$d/state/reviewer-p3.r2.report.md" "$d/briefs/reviewer-p3.dispatch.md"; [ -z "$(stub_calls)" ]
}
@test "subworker AC3(c): 計畫審查的名單含非 claude → exit 1、一位都不派；--recheck 的 --kinds 也是" {
  sub_plan; run dk-brief-review --kinds "claude codex"; [ "$status" -eq 1 ]; [[ "$output" == *"--kinds claude"* ]]
  echo 'DK_REVIEW_KINDS="codex"' >> "$DK_ROOT/settings.env"; run dk-brief-review; [ "$status" -eq 1 ]
  [ ! -s "$d/.panes" ]; refute_grep 'spawn' "$d/process.md"; [ ! -e "$d/briefs/brief.r1.md" ]
  dk-brief-review --kinds claude >/dev/null 2>&1; dk-process "brief-review verdict p1: 要改 1 處"
  run dk-brief-review --recheck --kinds codex; [ "$status" -eq 1 ]; [[ "$output" == *"--kinds claude"* ]]; refute_grep 'round 2' "$d/process.md"; refute_grep TASK "$d/messages.log"
}
@test "subworker fix2: 子代理模式一位都沒派出時不說 check herdr" {
  sub_plan; sed -i 's/^kind: claude/&\ntiers:\n  L: bogus\/medium/' "$DK_ROOT/roles/reviewer.md"
  run dk-brief-review --kinds claude; [ "$status" -eq 1 ]; [[ "$output" == *"no reviewer spawned"* ]]; [[ "$output" != *"check herdr"* ]]
}

# ── lightroute AC9：指定審查的 model／effort ──────────────────────────────────
@test "lightroute AC9: --model／--effort 傳到派工，model 行是指定值；兩種模式都一樣" {
  have_request; run dk-brief-review --kinds claude --model sonnet --effort low; [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep '^agent start login-reviewer-p1 ' "$HERDR_STUB_LOG" | grep -q -- '--model sonnet --effort low'; grep -Eq ' model - login-reviewer-p1 review claude L sonnet/low$' "$d/process.md"
  : > "$d/.panes"; sub_mode; run dk-brief-review --kinds claude --model opus --effort low; [ "$status" -eq 0 ]
  [[ "$output" == *$'model: opus\neffort: low'* ]]; grep -Eq ' model - login-reviewer-p2 review claude L opus/low$' "$d/process.md"
}
@test "lightroute AC9: 名單裡有一個 kind 不收就一位都不派，也不留輪的紀錄" {
  have_request; run dk-brief-review --kinds "claude codex" --model opus; [ "$status" -eq 1 ]; [[ "$output" == *"一位都沒派"* ]]
  refute_grep '^agent start' "$HERDR_STUB_LOG"; refute_grep 'brief-review' "$d/process.md"; [ ! -e "$d/briefs/brief.r1.md" ]
}
@test "lightroute AC9: --recheck 續看的人不換、印警告，替補用指定值；不合法就誰都不送" {
  sub_plan; dk-brief-review --kinds "claude claude" >/dev/null 2>&1; dk-process "agent-id login-reviewer-p1 a1"
  printf '## 結論\n要改 1 處\n' | tee "$d/state/reviewer-p1.report.md" > "$d/state/reviewer-p2.report.md"
  dk-process "brief-review verdict p1: 要改 1 處 / p2: 要改 1 處"; dk-wave-close --agent login-reviewer-p2 2>/dev/null
  run dk-brief-review --recheck --model nope; [ "$status" -eq 1 ]; refute_grep 'round 2' "$d/process.md"; refute_grep TASK "$d/messages.log"
  run dk-brief-review --recheck --model sonnet --effort low; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *"續看同一位時不能換模型"* ]]; [[ "$output" == *"to: a1"* ]]
  grep -Eq ' model - login-reviewer-p3 review claude L sonnet/low$' "$d/process.md"; [ "$(grep -c ' model - login-reviewer-p1 ' "$d/process.md")" -eq 1 ]
}
