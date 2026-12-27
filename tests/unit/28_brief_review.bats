load ../helpers
setup() { setup_project; d=$(fixture_task login 使用者登入); fixture_brief "$d"; }
teardown() { teardown_project; }

@test "roles/reviewer.md 認得計畫審查，且格式以切片為準" {
  grep -q '計畫審查' "$DK_ROOT/roles/reviewer.md"
  grep -q '以切片為準' "$DK_ROOT/roles/reviewer.md"
}
@test "計畫審查範本問的是計畫，不是程式碼" {
  t="$DK_ROOT/templates/brief-reviewer-plan.md"
  for s in '## 需求覆蓋' '## 驗收標準可驗證性' '## 檔案所有權' '## 波次切法' '## Minor' '## 結論'; do
    grep -qF "$s" "$t" || { echo "缺少段落：$s"; false; }
  done
  grep -q '{{REQUEST}}' "$t"; grep -q '{{BRIEF}}' "$t"; grep -q '{{REPORT}}' "$t"; grep -q '{{DISPLAY}}' "$t"
  grep -q '不需要讀專案程式碼' "$t"
  # spec §7：六段順序是刻意的，逐一釘住行號遞增，不是只釘第一段在某一段之前
  prev=0
  for s in '## 需求覆蓋' '## 驗收標準可驗證性' '## 檔案所有權' '## 波次切法' '## Minor' '## 結論'; do
    n=$(grep -n -F "$s" "$t" | head -1 | cut -d: -f1)
    [ "$n" -gt "$prev" ] || { echo "順序錯了：$s 在第 $n 行，前一段在第 $prev 行"; false; }
    prev="$n"
  done
}

have_request() { printf '人要一個登入功能，空密碼要擋掉。\n' > "$d/request.md"; }

@test "沒有 request.md 就拒跑，一個 pane 都不開" {
  run dk-brief-review
  [ "$status" -eq 1 ]; [[ "$output" == *"需求原文"* ]]
  refute_grep '^agent start' "$HERDR_STUB_LOG"
}
@test "request.md 是空的也拒跑" {
  : > "$d/request.md"
  run dk-brief-review; [ "$status" -eq 1 ]; [[ "$output" == *"需求原文"* ]]
  refute_grep '^agent start' "$HERDR_STUB_LOG"
}
@test "request.md 是 dk-task-new 沒填的空殼也拒跑" {
  # dk-task-new 沒給 --from 真檔時就是這份空殼；[ -s ] 對它恆真，靠的是這道 sentinel 檢查。
  cp "$DK_ROOT/templates/request.md" "$d/request.md"
  run dk-brief-review; [ "$status" -eq 1 ]; [[ "$output" == *"空殼"* ]]
  refute_grep '^agent start' "$HERDR_STUB_LOG"
}
@test "dk-brief-check 沒過就不燒 token" {
  have_request
  sed -i '/^- \[ \] /d' "$d/brief.md"          # 拿掉全部驗收標準 → dk-brief-check 必 FAIL
  run dk-brief-review; [ "$status" -eq 1 ]
  [[ "$output" == *"FAIL 驗收標準"* ]]; [[ "$output" == *"dk-brief-check"* ]]
  refute_grep '^agent start' "$HERDR_STUB_LOG"
}
@test "正常路徑：別名 p1/p2、切片指向 request 與 brief、process 記一行" {
  have_request; printf 'DK_REVIEW_KINDS="claude codex"\n' >> "$DK_ROOT/settings.env"
  run dk-brief-review; [ "$status" -eq 0 ]
  [ "$output" = "brief-review: login-reviewer-p1(claude) login-reviewer-p2(codex)" ]
  grep -q '^agent start login-reviewer-p1 --kind claude ' "$HERDR_STUB_LOG"
  grep -q '^agent start login-reviewer-p2 --kind codex ' "$HERDR_STUB_LOG"
  grep -q -- '--env DK_ISOLATED=1' "$HERDR_STUB_LOG"
  grep -q ' brief-review spawned login-reviewer-p1(claude) login-reviewer-p2(codex)$' "$d/process.md"
  grep -qF "$d/request.md" "$d/briefs/reviewer-p1.md"
  grep -qF "$d/brief.md" "$d/briefs/reviewer-p1.md"
  grep -qF "$d/state/reviewer-p1.report.md" "$d/briefs/reviewer-p1.md"
  grep -q '## 需求覆蓋' "$d/briefs/reviewer-p2.md"
  grep -qF "$d/briefs/reviewer-p1.md" "$HERDR_STUB_LOG"   # 首輪提示用的是切片
}
@test "--kinds 與 --tier 覆寫；最多三位" {
  have_request
  run dk-brief-review --kinds "agy"; [ "$status" -eq 0 ]; [ "$output" = "brief-review: login-reviewer-p1(agy)" ]
  : > "$HERDR_STUB_LOG"
  run dk-brief-review --kinds "claude codex agy claude" --tier L; [ "$status" -eq 0 ]
  [ "$(grep -c '^agent start login-reviewer-p' "$HERDR_STUB_LOG")" -eq 3 ]
  grep -q -- '--model opus --effort medium' "$HERDR_STUB_LOG"
  run dk-brief-review --tier S; [ "$status" -eq 1 ]
}
@test "熔斷的 kind 被跳過；全滅回非零並給出該記的 process 行" {
  have_request; sed -i 's/^DK_KIND_DOWN=.*/DK_KIND_DOWN="codex"/' "$d/.task.env"
  run dk-brief-review --kinds "codex claude"; [ "$status" -eq 0 ]
  [[ "$output" == *"login-reviewer-p1(claude)"* ]]; [[ "$output" == *"codex is down"* ]]
  : > "$HERDR_STUB_LOG"
  run dk-brief-review --kinds codex; [ "$status" -eq 1 ]
  [[ "$output" == *'brief-review skipped: all kinds down'* ]]
  refute_grep '^agent start' "$HERDR_STUB_LOG"
}
@test "全數 spawn 失敗時退非零，且不留下 spawned 行" {
  have_request
  HERDR_STUB_FAIL="agent start" run dk-brief-review; [ "$status" -eq 1 ]
  [[ "$output" == *"no reviewer spawned"* ]]
  refute_grep ' brief-review spawned' "$d/process.md"
}
@test "首輪提示失敗的 reviewer 仍算派出，但標 prompt-failed" {
  have_request
  HERDR_STUB_FAIL="agent prompt" run dk-brief-review; [ "$status" -eq 0 ]
  [[ "$output" == *"login-reviewer-p1(claude,prompt-failed)"* ]]
  grep -q ' brief-review spawned login-reviewer-p1(claude,prompt-failed)$' "$d/process.md"
}
@test "不吃位置參數（波號是執行階段的概念）" {
  have_request; run dk-brief-review 1
  [ "$status" -eq 1 ]; [[ "$output" == *"unexpected argument"* ]]
}

@test "plan SKILL 把兩道閘與 pane 收尾都寫清楚" {
  s="$DK_ROOT/skills/plan/SKILL.md"
  grep -q 'request.md' "$s"; grep -q 'dk-brief-check' "$s"; grep -q 'dk-brief-review' "$s"
  grep -q 'dk-wave-close --agent' "$s"          # 裁定後要關掉 reviewer pane
  grep -q '重跑' "$s"                            # 改完 brief 要重跑 dk-brief-check
  # 兩道閘的順序：機械閘在 AI 閘之前。釘編號步驟（第 4、5 步），不是全檔第一次出現 ——
  # frontmatter 的 description 裡兩支指令都提過一次，拿它跟正文比對不出步驟順序。
  [ "$(grep -n '^4\. .*dk-brief-check' "$s" | cut -d: -f1)" -lt "$(grep -n '^5\. .*dk-brief-review' "$s" | cut -d: -f1)" ]
}

# --- 0.16.0 AC4（#26）：計畫審查補派 ------------------------------------------------
@test "AC4: 補派計畫審查 → 別名 p2、spawned 行兩位都在、p1 的 pane 不被關" {
  have_request
  run dk-brief-review --kinds claude; [ "$status" -eq 0 ]; [ "$output" = "brief-review: login-reviewer-p1(claude)" ]
  : > "$HERDR_STUB_LOG"
  run dk-brief-review --kinds agy; [ "$status" -eq 0 ]
  [ "$output" = "brief-review: login-reviewer-p1(claude) login-reviewer-p2(agy)" ]
  grep -q '^agent start login-reviewer-p2 --kind agy ' "$HERDR_STUB_LOG"
  refute_grep '^agent start login-reviewer-p1 ' "$HERDR_STUB_LOG"
  refute_grep '^pane close' "$HERDR_STUB_LOG"
  [ "$(grep ' brief-review spawned ' "$d/process.md" | tail -1 | sed 's/^[^ ]* //')" = "brief-review spawned login-reviewer-p1(claude) login-reviewer-p2(agy)" ]
  grep -qF "$d/request.md" "$d/briefs/reviewer-p2.md"
}
@test "AC4: 計畫審查別名池到 p12 為止（brloop 由 p6 擴到 p12）" {
  have_request
  dk-brief-review --kinds "claude codex agy" >/dev/null
  run dk-brief-review --kinds "claude codex agy"; [ "$status" -eq 0 ]
  [[ "$output" == *"login-reviewer-p4(claude) login-reviewer-p5(codex) login-reviewer-p6(agy)" ]]
  dk-brief-review --kinds "claude codex agy" >/dev/null
  run dk-brief-review --kinds "claude codex agy"; [ "$status" -eq 0 ]
  [[ "$output" == *"login-reviewer-p10(claude) login-reviewer-p11(codex) login-reviewer-p12(agy)" ]]
  : > "$HERDR_STUB_LOG"
  run dk-brief-review --kinds claude; [ "$status" -eq 1 ]; [[ "$output" == *"別名"* ]]
  [[ "$output" == *"--kinds"* ]]; [[ "$output" == *"--abandon"* ]]
  refute_grep '收掉這一輪' <<< "$output"
  refute_grep '^agent start' "$HERDR_STUB_LOG"
}

# --- brloop：計畫審查收斂迴圈 ------------------------------------------------
# 夾具：bl 記一條 brief-review 行；rep 寫某位 reviewer 某一輪的報告（只有結論段）
bl() { dk-process "brief-review $*"; }
rep() { # ALIAS ROUND 結論行
  local f="$d/state/reviewer-$1.report.md"; [ "$2" = 1 ] || f="$d/state/reviewer-$1.r$2.report.md"
  printf '## 需求覆蓋\n無\n\n## 結論\n\n%s\n' "$3" > "$f"
}
rounds() { ( . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/review.sh"; dk_brief_rounds "$d" ); }
trend() { ( . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/review.sh"; dk_brief_trend "$d" ); }

@test "brloop AC1: 同一位 p1 兩輪 4 → 0，走勢逐字相等" {
  bl "round 1 p1"; rep p1 1 '要改 4 處'; bl "verdict p1: 要改 4 處（全部採納）"
  bl "round 2 p1"; rep p1 2 '可以開工'
  [ "$(rounds)" = "$(printf '1 4 p1\n2 0 p1')" ]
  [ "$(trend)" = "必改數走勢：第1輪 4 → 第2輪 0" ]
}
@test "brloop AC1: 只有一個有效輪時走勢只印一項、不印箭頭" {
  bl "round 1 p1"; rep p1 1 '要改 3 處'
  [ "$(trend)" = "必改數走勢：第1輪 3" ]
}
@test "brloop AC1: 輪內補派仍是一輪，別名欄以最後一條同 N 的 round 行為準" {
  bl "round 1 p1"; bl "round 1 p1 p2"
  [ "$(rounds | grep -c '^1 ')" -eq 1 ]
  [ "$(rounds | grep '^1 ' | cut -d' ' -f3-)" = "p1 p2" ]
}
@test "brloop AC1: 舊制要改 2（無 round 行）之後記 round 2 → 第 1 輪不消失" {
  bl "spawned login-reviewer-p1(claude)"; bl "verdict p1: 要改 2"
  bl "round 2 p1"
  [ "$(rounds)" = "$(printf '1 2 p1\n2 skip p1')" ]
}
@test "brloop AC1: 舊制 verdict 後補派、未裁定就 --recheck（全員續看）→ 第 1 輪仍是 p1 p2" {
  bl "spawned login-reviewer-p1(claude)"; rep p1 1 '要改 2 處'; bl "verdict p1: 要改 2"
  bl "spawned login-reviewer-p1(claude) login-reviewer-p2(claude)"; rep p2 1 '要改 3 處'
  bl "round 2 p1 p2"
  [ "$(rounds)" = "$(printf '1 5 p1 p2\n2 skip p1 p2')" ]
}
@test "brloop AC1: 舊制 --recheck 派替補（spawned 行緊接 round 2）→ 替補不算進第 1 輪" {
  bl "spawned login-reviewer-p1(claude) login-reviewer-p2(codex)"; rep p1 1 '要改 2 處'; rep p2 1 '要改 1 處'
  bl "verdict p1: 要改 2 / p2: 要改 1"
  bl "spawned login-reviewer-p1(claude) login-reviewer-p2(codex) login-reviewer-p3(codex)"
  bl "round 2 p1 p3"
  [ "$(rounds)" = "$(printf '1 3 p1 p2\n2 skip p1 p3')" ]
}
@test "brloop AC1: 舊制只有 spawned 行、沒有 round 行算一輪" {
  bl "spawned login-reviewer-p1(claude)"; bl "spawned login-reviewer-p1(claude) login-reviewer-p2(codex,prompt-failed)"
  [ "$(rounds)" = "1 skip p1 p2" ]
}
@test "brloop AC1: 報告有結論就以報告為準，verdict 只能讓必改數變多" {
  bl "round 1 p1"; rep p1 1 '要改 2 處'; bl "verdict p1: ok"
  [ "$(rounds)" = "1 2 p1" ]
}
@test "brloop AC1: 報告不存在時看 verdict 回退值：要改 N → N，ok／可以開工 → skip" {
  bl "round 1 p1"; bl "verdict p1: 要改 3 處（…）"
  [ "$(rounds)" = "1 3 p1" ]
  : > "$d/process.md"; bl "round 1 p1"; bl "verdict p1: ok"
  [ "$(rounds)" = "1 skip p1" ]
  : > "$d/process.md"; bl "round 1 p1"; bl "verdict p1: 可以開工"
  [ "$(rounds)" = "1 skip p1" ]
}
@test "brloop AC1: 結論的反引號與尾巴文字都忽略" {
  bl "round 1 p1 p2"; rep p1 1 '`要改 2 處`'; rep p2 1 '要改 2 處（見上）'
  [ "$(rounds)" = "1 4 p1 p2" ]
}
@test "brloop AC1: 第 2 輪的 verdict 不影響第 1 輪的回退值" {
  bl "round 1 p1"; bl "verdict p1: 要改 2"
  bl "round 2 p1"; bl "verdict p1: 可以開工"
  [ "$(rounds)" = "$(printf '1 2 p1\n2 skip p1')" ]
}
@test "brloop AC1: verdict 錨定在 verdict 之後或斜線之後；自由文字裡的 p2: 不算" {
  bl "round 1 p1 p2"; bl "verdict p1: 可以開工（同 p2: 要改 5 的意見已併入）"
  [ "$(rounds)" = "1 skip p1 p2" ]
  : > "$d/process.md"; bl "round 1 p1 p2"; bl "verdict p1: 要改 4 處（全部採納）/ p2: 要改 1 處"
  [ "$(rounds)" = "1 5 p1 p2" ]
}

# --- brloop AC4：開輪、補派與續看 --------------------------------------------------
lines() { wc -l < "$d/process.md"; }
pane_of() { awk -v n="login-reviewer-$1" '$1==n{print $2}' "$d/.panes"; }
close_pane() { sed -i "/^login-reviewer-$1 /d" "$d/.panes"; }
round1() { # KINDS：第 1 輪派人、每位交「要改 2 處」、記一條交代全員的 verdict
  local a v="" out
  have_request; out=$(dk-brief-review --kinds "$1"); : > "$HERDR_STUB_LOG"
  for a in $(printf '%s\n' "$out" | grep -oE 'reviewer-p[0-9]+' | sed 's/reviewer-//'); do
    rep "$a" 1 '要改 2 處'; v="${v:+$v / }$a: 要改 2 處"
  done
  bl "verdict $v"
  touch "$d/brief.md"   # 領導依意見改過 brief
}
export DK_MSG_RETRY_SEC=0 DK_MSG_TRIES=1

@test "brloop AC4a: 第 1 輪派 p1、p2 後記 round 1 p1 p2（只寫別名）" {
  have_request
  run dk-brief-review --kinds "claude codex"; [ "$status" -eq 0 ]
  [ "$output" = "brief-review: login-reviewer-p1(claude) login-reviewer-p2(codex)" ]
  [ "$(grep ' brief-review round ' "$d/process.md" | cut -d' ' -f2-)" = "brief-review round 1 p1 p2" ]
}
@test "brloop AC4a: 第 1 輪切片與直接 dk_render 範本的產出逐字相同" {
  have_request
  dk-brief-review --kinds claude >/dev/null
  ( . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/brief.sh"
    dk_render "$DK_ROOT/templates/brief-reviewer-plan.md" "DISPLAY=使用者登入" "REQUEST=$d/request.md" \
      "BRIEF=$d/brief.md" "CONSTRAINTS=$(dk_brief_constraints "$d/brief.md")" "REPORT=$d/state/reviewer-p1.report.md" ) > "$BATS_TEST_TMPDIR/expect.md"
  cmp "$BATS_TEST_TMPDIR/expect.md" "$d/briefs/reviewer-p1.md"
}
@test "brloop AC4a: 輪內補派記 round 1 p1 p2" {
  have_request
  dk-brief-review --kinds claude >/dev/null; dk-brief-review --kinds agy >/dev/null
  [ "$(grep ' brief-review round ' "$d/process.md" | tail -1 | cut -d' ' -f2-)" = "brief-review round 1 p1 p2" ]
}
@test "brloop AC4a: 舊制任務（有 spawned 沒 round）補派記 round 1 <舊名單＋新別名>" {
  have_request; bl "spawned login-reviewer-p1(claude)"
  run dk-brief-review --kinds agy; [ "$status" -eq 0 ]
  [ "$(grep ' brief-review round ' "$d/process.md" | cut -d' ' -f2-)" = "brief-review round 1 p1 p2" ]
}
@test "brloop AC4a: 最後一輪已有 verdict，不帶 --recheck → 擋並指向 --recheck" {
  round1 claude; n=$(lines)
  run dk-brief-review --kinds claude; [ "$status" -eq 1 ]; [[ "$output" == *"--recheck"* ]]
  [ "$(lines)" -eq "$n" ]; refute_grep '^agent start' "$HERDR_STUB_LOG"
}
@test "brloop AC4a: 未結束一輪全員都已有結論再補派 → 擋，叫人先記 verdict" {
  have_request; dk-brief-review --kinds claude >/dev/null; rep p1 1 '要改 1 處'; : > "$HERDR_STUB_LOG"
  run dk-brief-review --kinds claude; [ "$status" -eq 1 ]; [[ "$output" == *"verdict"* ]]
  refute_grep '^agent start' "$HERDR_STUB_LOG"
}
@test "brloop AC4b: --recheck 對 pane 還在的 p1 送 [TASK] 續看，不開新 pane" {
  round1 claude
  run dk-brief-review --recheck; [ "$status" -eq 0 ]
  refute_grep '^agent start' "$HERDR_STUB_LOG"
  grep -q -- '-> login-reviewer-p1 \[TASK\] 第 2 輪複看，見 briefs/reviewer-p1.r2.md$' "$d/messages.log"
  refute_grep -F "$d/briefs" "$d/messages.log"
  grep -qF "$d/state/reviewer-p1.r2.report.md" "$d/briefs/reviewer-p1.r2.md"
  grep -qF "$d/state/reviewer-p1.report.md" "$d/briefs/reviewer-p1.r2.md"
  grep -q '第 2 輪' "$d/briefs/reviewer-p1.r2.md"
  [ "$(grep ' brief-review round ' "$d/process.md" | tail -1 | cut -d' ' -f2-)" = "brief-review round 2 p1" ]
  [[ "$output" == *"續看切片是 r2 檔"* ]]
  refute_grep 'dk-wave-open' <<< "$output"
}
@test "brloop AC4b: pane 不在的 p1（claude）→ 派同 kind 替補 p2，round 2 p2" {
  round1 claude; close_pane p1
  run dk-brief-review --recheck; [ "$status" -eq 0 ]
  grep -q '^agent start login-reviewer-p2 --kind claude ' "$HERDR_STUB_LOG"
  [ "$(grep ' brief-review round ' "$d/process.md" | tail -1 | cut -d' ' -f2-)" = "brief-review round 2 p2" ]
  grep -qF "$d/state/reviewer-p2.r2.report.md" "$d/briefs/reviewer-p2.md"
  grep -qF "$d/state/reviewer-p1.report.md" "$d/briefs/reviewer-p2.md"
}
@test "brloop AC4b: 唯一的 p1 被記 skipped 且 pane 已關 → --recheck 仍派得出替補" {
  have_request; dk-brief-review --kinds claude >/dev/null; rep p1 1 '要改 2 處'; bl "verdict p1: 要改 2 處"
  bl "round 2 p1"; bl "verdict p1: skipped (逾時)"; close_pane p1; : > "$HERDR_STUB_LOG"
  run dk-brief-review --recheck; [ "$status" -eq 0 ]
  grep -q '^agent start login-reviewer-p2 --kind claude ' "$HERDR_STUB_LOG"
  [ "$(grep ' brief-review round ' "$d/process.md" | tail -1 | cut -d' ' -f2-)" = "brief-review round 3 p2" ]
}
@test "brloop AC4b: p1 的 kind 熔斷 → 跳過並警告；--recheck --kinds codex 派 codex 替補" {
  round1 claude; close_pane p1; sed -i 's/^DK_KIND_DOWN=.*/DK_KIND_DOWN="claude"/' "$d/.task.env"; n=$(lines)
  run dk-brief-review --recheck; [ "$status" -eq 1 ]; [[ "$output" == *"claude"* ]]
  [ "$(lines)" -eq "$n" ]; refute_grep '^agent start' "$HERDR_STUB_LOG"
  run dk-brief-review --recheck --kinds codex; [ "$status" -eq 0 ]
  grep -q '^agent start login-reviewer-p2 --kind codex ' "$HERDR_STUB_LOG"
  [ "$(grep ' brief-review round ' "$d/process.md" | tail -1 | cut -d' ' -f2-)" = "brief-review round 2 p2" ]
}
@test "brloop AC4b: .panes 有 p1 但 dk-msg 送不出 → exit 1、提示 dk-wave-close --agent、沒有 round 2" {
  round1 claude
  HERDR_STUB_MISSING="login-reviewer-p1 $(pane_of p1)" run dk-brief-review --recheck; [ "$status" -eq 1 ]
  [[ "$output" == *"dk-wave-close --agent"* ]]; [[ "$output" == *"p1"* ]]
  refute_grep ' brief-review round 2' "$d/process.md"; refute_grep '^agent start' "$HERDR_STUB_LOG"
}
@test "brloop AC4b: p1 送出、p2 送不出 → exit 1、round 2 p1；之後輪內補派 → round 2 p1 p3" {
  round1 "claude codex"
  HERDR_STUB_MISSING="login-reviewer-p2 $(pane_of p2)" run dk-brief-review --recheck; [ "$status" -eq 1 ]
  [[ "$output" == *"p2"* ]]; [[ "$output" == *"dk-wave-close --agent"* ]]
  [ "$(grep ' brief-review round ' "$d/process.md" | tail -1 | cut -d' ' -f2-)" = "brief-review round 2 p1" ]
  close_pane p2; : > "$HERDR_STUB_LOG"
  run dk-brief-review --kinds codex; [ "$status" -eq 0 ]
  grep -q '^agent start login-reviewer-p3 --kind codex ' "$HERDR_STUB_LOG"
  [ "$(grep ' brief-review round ' "$d/process.md" | tail -1 | cut -d' ' -f2-)" = "brief-review round 2 p1 p3" ]
  grep -qF "$d/state/reviewer-p3.r2.report.md" "$d/briefs/reviewer-p3.md"
}
@test "brloop AC4b: 兩位 claude 都關了 pane → 派兩位替補" {
  round1 "claude claude"; close_pane p1; close_pane p2
  run dk-brief-review --recheck; [ "$status" -eq 0 ]
  grep -q '^agent start login-reviewer-p3 --kind claude ' "$HERDR_STUB_LOG"
  grep -q '^agent start login-reviewer-p4 --kind claude ' "$HERDR_STUB_LOG"
  [ "$(grep ' brief-review round ' "$d/process.md" | tail -1 | cut -d' ' -f2-)" = "brief-review round 2 p3 p4" ]
}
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
four_rounds() { # 第 1 輪真的派 p1，之後三輪手寫：4 → 4 → 3 → 2
  local i=1 m
  have_request; dk-brief-review --kinds claude >/dev/null; : > "$HERDR_STUB_LOG"
  for m in 4 4 3 2; do
    [ "$i" = 1 ] || bl "round $i p1"
    rep p1 "$i" "要改 $m 處"; bl "verdict p1: 要改 $m 處"; i=$((i+1))
  done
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

# ---- minorfix3 AC4：複看替補的首段提示報告路徑 -------------------------------------------------
prompt_of() { grep "^agent prompt login-reviewer-$1 " "$HERDR_STUB_LOG"; }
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

# ---- lanes：流程級別（快照 AC4、窄版複查 AC5、審查切片的級別句 AC8）----------------------------
lv() { # 級別值 — brief 加上級別行、每條驗收標準補檢查方法、只留第 1 波（中的數量條件才過得了 dk-brief-check）
  sed -i "s/^分支：.*/&\n級別：$1   （說明）/; s/^- \[ \] .*/&（檢查：跑測試）/; /^| 2 | 實作/d" "$d/brief.md"
}
snap() { echo "$d/briefs/brief.r$1.md"; }
narrow() { grep -q '只複查改過的地方' "$1"; }
full() { grep -q '從頭讀' "$1" && refute narrow "$1"; }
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
level_line() { # 切片比範本多出來的內容（只准多、不准少）
  ( . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/brief.sh"
    dk_render "$DK_ROOT/templates/brief-reviewer-plan.md" "DISPLAY=使用者登入" "REQUEST=$d/request.md" \
      "BRIEF=$d/brief.md" "CONSTRAINTS=$(dk_brief_constraints "$d/brief.md")" "REPORT=$d/state/reviewer-p1.report.md" ) > plain.md
  diff plain.md "$d/briefs/reviewer-p1.md" > slice.diff || true
  refute_grep '^<' slice.diff; grep '^> .' slice.diff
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

# ── 子代理模式 ────────────────────────────────────────────────────────────────
sub_mode() { # setup 建好的任務改成子代理模式：沒裝 herdr、HERDR_* 全 unset、在 Claude Code 裡
  no_herdr; claude_host sess-a; echo "$(basename "$d")" > "$DK_ROOT/.sessions/cc-sess-a"
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"
}
sub_plan() { sub_mode; echo '登入要擋空密碼' > "$d/request.md"; }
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
  sub_plan; sed -i 's/^  L: .*/  L: bogus\/medium/' "$DK_ROOT/roles/reviewer.md"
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
