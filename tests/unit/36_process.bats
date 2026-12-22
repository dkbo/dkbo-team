load ../helpers
setup() { setup_project; fixture_task login 使用者登入 >/dev/null; }
teardown() { teardown_project; }

proc() { echo "$DK_ROOT/tasks/$(date +%F)-login/process.md"; }
lines() { if [ -f "$(proc)" ]; then wc -l < "$(proc)"; else echo 0; fi; }

# --- AC7（#24）：整枝評議只讀合 DK_MINOR_RE 的 minor 行，格式錯的當場擋回去 ---

@test "AC7: minor task: x 拒收，process.md 沒多一行" {
  before=$(lines)
  run dk-process "minor task: 命名不一致"
  [ "$status" -eq 2 ]
  [[ "$output" == "dk-process: minor 行格式不符"* ]]
  [[ "$output" == *'要 "minor: …" 或 "minor <波號>: …"'* ]]
  [ "$(lines)" -eq "$before" ]
  refute_grep -q 'minor task' "$(proc)"
}

@test "AC7: minor:x（冒號後沒空白）也拒收" {
  run dk-process "minor:x"
  [ "$status" -eq 2 ]
  [[ "$output" == "dk-process: minor 行格式不符"* ]]
}

@test "AC7: minor: x 與 minor 2: x 照收，且整枝評議讀得到" {
  run dk-process "minor: 變數名"; [ "$status" -eq 0 ]
  run dk-process "minor 2: 註解錯字"; [ "$status" -eq 0 ]
  grep -Eq '^[0-9T:-]+ minor: 變數名$' "$(proc)"
  grep -Eq '^[0-9T:-]+ minor 2: 註解錯字$' "$(proc)"
  . "$DK_ROOT/lib/common.sh"
  [ "$(dk_minor_count "$(proc)")" -eq 2 ]
}

@test "AC7: 一般行與 minority report 照收（不以 minor 空白或 minor: 開頭）" {
  run dk-process "brief-review skipped: 單元測試"; [ "$status" -eq 0 ]
  run dk-process "minority report"; [ "$status" -eq 0 ]
  grep -Eq '^[0-9T:-]+ brief-review skipped: 單元測試$' "$(proc)"
  grep -Eq '^[0-9T:-]+ minority report$' "$(proc)"
}

# --- tierstats AC2：返工行驗形狀 ---
usage='要 "rework <波號> <成員|none> important|minor|qa|tests"'

@test "tierstats AC2: 四種來源與 none（important、tests）照收，整行逐字" {
  d="${DK_ROOT}/tasks/$(date +%F)-login"; fixture_brief "$d"
  for l in "rework 1 backend important" "rework 1 backend minor" "rework 1 qa qa" "rework 2 frontend-cart tests" \
           "rework 1 none important" "rework 1 none tests"; do
    run dk-process "$l"; [ "$status" -eq 0 ]
    [ "$(tail -1 "$(proc)" | sed 's/^[^ ]* //')" = "$l" ]
  done
}

@test "tierstats AC2: 形狀不合 → exit 2、印正確寫法、process.md 不多一行" {
  d="${DK_ROOT}/tasks/$(date +%F)-login"; fixture_brief "$d"
  before=$(lines)
  for l in "rework 1 backend" "rework 1 backend major" "rework backend important" "rework 1 backend important 因為命名" \
           "rework: 1 backend important" "rework 1  backend important" $'rework 1 backend important\n第二行'; do
    run dk-process "$l"
    [ "$status" -eq 2 ]
    [[ "$output" == *"$usage"* ]]
  done
  [ "$(lines)" -eq "$before" ]
}

@test "tierstats AC2: none 只配 important、tests" {
  d="${DK_ROOT}/tasks/$(date +%F)-login"; fixture_brief "$d"
  before=$(lines)
  for s in minor qa; do
    run dk-process "rework 1 none $s"
    [ "$status" -eq 2 ]
    [[ "$output" == *"none 只配 important、tests"* ]]
  done
  [ "$(lines)" -eq "$before" ]
}

@test "tierstats AC2: 成員不在該波 → exit 2 並列出該波成員" {
  d="${DK_ROOT}/tasks/$(date +%F)-login"; fixture_brief "$d"
  before=$(lines)
  run dk-process "rework 1 frontend-cart important"
  [ "$status" -eq 2 ]
  [[ "$output" == *"波 1 的成員：backend qa"* ]]
  refute_grep -q '去掉' <<< "$output"
  [ "$(lines)" -eq "$before" ]
}

@test "tierstats AC2: 帶任務前綴的成員名一樣擋下並提示去掉前綴" {
  d="${DK_ROOT}/tasks/$(date +%F)-login"; fixture_brief "$d"
  before=$(lines)
  run dk-process "rework 1 login-backend important"
  [ "$status" -eq 2 ]
  [[ "$output" == *"去掉任務前綴"*"backend"* ]]
  [ "$(lines)" -eq "$before" ]
}

@test "tierstats AC2: 自由文字行裡提到 rework 照收" {
  run dk-process "ruling: rework 1 x important 的寫法改天再議"; [ "$status" -eq 0 ]
  run dk-process "reworked 1 backend"; [ "$status" -eq 0 ]
}
