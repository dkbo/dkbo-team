load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# 檔位首次通過率統計的文件斷言（AC8）與記錄端接統計端的端到端測試（AC9）。

has() { # FILE WORD…
  local f="$1" w; shift
  for w in "$@"; do
    grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; false; }
  done
}

@test "tierstats AC8: run SKILL 有待歸屬與首次通過率、沒有 trial:，且沒超過 60 行" {
  f="$REPO_ROOT/.dkbo/skills/run/SKILL.md"
  has "$f" '待歸屬' '首次通過率' '實際模型由 `dk-spawn` 自動記' '樣本不足不下結論'
  refute_grep -F 'trial:' "$f"
  [ "$(wc -l < "$f")" -le 60 ]
}

@test "tierstats AC8: run SKILL「跑一波」第 4 步寫返工行的記法與四種來源" {
  line=$(awk '/^## /{s=($0=="## 跑一波")} s && /^4\. /' "$REPO_ROOT/.dkbo/skills/run/SKILL.md")
  [ -n "$line" ] || { echo "找不到第 4 步"; false; }
  for w in 'dk-process "rework <波> <成員> important"' 'none' 'minor' 'qa' 'dk-msg 自動記'; do
    [[ "$line" == *"$w"* ]] || { echo "第 4 步缺 $w"; false; }
  done
}

@test "tierstats AC8: run SKILL「故障」的 wave-close 測試失敗那條記 tests" {
  line=$(awk '/^## /{s=($0=="## 故障")} s && /^- wave-close 測試失敗/' "$REPO_ROOT/.dkbo/skills/run/SKILL.md")
  [ -n "$line" ] || { echo "找不到那一條"; false; }
  [[ "$line" == *'rework'* && "$line" == *'tests'* ]] || { echo "缺 rework／tests: $line"; false; }
}

@test "tierstats AC8: PROTOCOL 的 BUG 列說明 qa 送 dev 會自動記返工" {
  line=$(grep -E '^\| BUG \|' "$DK_ROOT/PROTOCOL.md")
  [[ "$line" == *'自動記'*'返工'* ]] || { echo "BUG 列缺自動記返工: $line"; false; }
  [ "$(wc -l < "$DK_ROOT/PROTOCOL.md")" -le 120 ]
}

@test "tierstats AC8: claude.sh 註解改指首次通過率，KIND_* 的值不動" {
  f="$DK_ROOT/kinds/claude.sh"
  refute_grep -F 'trial:' "$f"
  grep -qF 'dk-metrics --all' "$f"
  has "$f" 'KIND_PROFILES="efficient:lead=opus/medium,work=sonnet/medium,review=opus/medium economy:lead=sonnet/medium,work=sonnet/medium,review=sonnet/medium"' \
    'KIND_MODEL_EFFORTS="opus:low,medium,high,xhigh,max sonnet:low,medium,high,xhigh,max haiku:low,medium,high,xhigh,max"' \
    'KIND_BLOCK_GRACE_SEC=150'
}

@test "tierstats AC8: .dkbo/MANUAL.md 講六節、席次與首次通過率的定義與限制" {
  f="$DK_ROOT/MANUAL.md"
  has "$f" '## 席次' '## 首次通過率' '六節' '首次通過' '待歸屬' '接手' '未記錄' '樣本不足' \
    '跨檔位不能直接比' '待歸屬大於 0 時先補記再看比率' '只漏記其中一位' '寫入順序'
  refute_grep -F '`## 時間` 五節' "$f"
}

@test "tierstats AC8: 兩份頂層 README 的 dk-metrics 列有席次與首次通過率" {
  line=$(grep -E '^\| `dk-metrics' "$REPO_ROOT/README.md")
  [[ "$line" == *'席次'*'首次通過率'* ]] || { echo "README.md: $line"; false; }
  line=$(grep -E '^\| `dk-metrics' "$REPO_ROOT/README.en.md")
  [[ "$line" == *'first-pass rate'* && "$line" == *'seat'* ]] || { echo "README.en.md: $line"; false; }
}

@test "tierstats AC8: 本任務條目（小檔或出版後的版本節）含各條目與升級提醒" {
  txt=$(changes_text 2026-12-22-tierstats '升級（首次通過率）') || { echo "讀不到本任務條目"; false; }
  for w in 'feat(metrics)' 'feat(spawn)' 'docs(run)' 'trial:' 'test:' '升級（首次通過率）' '未記錄' '尚未實跑'; do
    [[ "$txt" == *"$w"* ]] || { echo "條目缺 $w"; false; }
  done
}

@test "tierstats AC8: 小檔還在時格式合規，恰有一條測試行" {
  f="$REPO_ROOT/changes/2026-12-22-tierstats.md"
  [ -f "$f" ] || skip "小檔已在出版時合成"
  bad=$(grep -vnE '^(- |  |$)' "$f" || true)
  [ -z "$bad" ] || { echo "格式不合: $bad"; false; }
  [ "$(grep -cE '^- 測試：\+[0-9]+（' "$f")" -eq 1 ]
  [ "$(grep -c '^- 測試：' "$f")" -eq 1 ]
}

# ── AC9：記錄端接統計端。model／rework 行一律由 dk-spawn、dk-process、dk-msg 產生，不手寫 ──

# 一個任務、第 1 波兩位 dev（backend、frontend-cart）加一位 qa，走真的 dk-wave-open。
# 夾具裡別的任務資料夾整個拿掉：--all 的席次數只能來自這個任務。
e2e_wave() {
  d=$(fixture_task login 使用者登入)
  find "$DK_ROOT/tasks" -mindepth 1 -maxdepth 1 -type d ! -path "$d" -exec rm -rf {} +
  fixture_brief "$d"
  sed -i 's/^| 2 | 實作 | frontend-cart |/| 1 | 實作 | frontend-cart |/' "$d/brief.md"
  dk-wave-open 1 >/dev/null
}
# 結波行：真的 dk-wave-close 要整套 state／report／diff 閘，這裡只補它寫的那一行。
e2e_close() { dk-process "wave-close 1 tests ok (none) 3 agents closed"; }
# dk-metrics 的一節（從節標題到下一個 ## 之前）
sect() { awk -v h="## $1" '$0==h{s=1;next} /^## /{s=0} s'; }
row() { grep -qxF -- "$1" <<< "$2" || { printf '缺列: %s\n實際:\n%s\n' "$1" "$2"; false; }; }

@test "tierstats AC9: 派工、領導記返工、qa 直送 BUG，dk-metrics 的模型、effort、來源欄與結果對得上" {
  e2e_wave
  dk-spawn backend >/dev/null
  dk-spawn frontend cart --model sonnet --effort high >/dev/null
  dk-spawn qa >/dev/null
  dk-process "review 1 verdict a: important 1"
  dk-process "rework 1 backend important"
  DK_AGENT=login-qa dk-msg frontend-cart "[BUG] 表單送空值，見 state/qa.md" >/dev/null
  e2e_close

  run dk-metrics
  [ "$status" -eq 0 ]
  seats=$(sect 席次 <<< "$output")
  row '| 波 | 成員 | kind | 檔位 | 模型 | effort | Important | qa | 測試紅 | Minor | 結果 |' "$seats"
  row '| 1 | backend | claude | M | sonnet | medium | 1 | 0 | 0 | 0 | 沒通過 |' "$seats"
  row '| 1 | frontend-cart | claude | M | sonnet | high | 0 | 1 | 0 | 0 | 沒通過 |' "$seats"
  refute_grep -F '| qa | claude |' <<< "$seats"
  refute_grep -F '對不上席次的返工行' <<< "$seats"

  run dk-metrics --all
  [ "$status" -eq 0 ]
  rate=$(sect 首次通過率 <<< "$output")
  row '| claude | M | sonnet | medium | 1 | 0 | 0% | 0 | 0 | 樣本不足 |' "$rate"
  row '| claude | M | sonnet | high | 1 | 0 | 0% | 0 | 0 | 樣本不足 |' "$rate"
  [ "$(grep -c '^| claude |' <<< "$rate")" -eq 2 ]
}

@test "tierstats AC9: --resume 重派仍是一席" {
  e2e_wave
  dk-spawn backend >/dev/null
  dk-spawn backend --resume >/dev/null
  [ "$(grep -c ' model 1 login-backend ' "$d/process.md")" -eq 2 ]
  e2e_close

  run dk-metrics
  [ "$status" -eq 0 ]
  seats=$(sect 席次 <<< "$output")
  row '| 1 | backend | claude | M | sonnet | medium | 0 | 0 | 0 | 0 | 通過 |' "$seats"
  [ "$(grep -c '| backend |' <<< "$seats")" -eq 1 ]

  run dk-metrics --all
  rate=$(sect 首次通過率 <<< "$output")
  row '| claude | M | sonnet | medium | 1 | 1 | 100% | 0 | 0 | 樣本不足 |' "$rate"
}

@test "tierstats AC9: --handoff 原席沒通過、多一列接手，接手不進通過率" {
  e2e_wave
  dk-spawn backend >/dev/null
  dk-process "rework 1 backend important"
  dk-spawn backend --tier L --handoff "同一個洞修不好" >/dev/null
  e2e_close

  run dk-metrics
  [ "$status" -eq 0 ]
  seats=$(sect 席次 <<< "$output")
  row '| 1 | backend | claude | M | sonnet | medium | 1 | 0 | 0 | 0 | 沒通過 |' "$seats"
  row '| 1 | backend | claude | L | sonnet | medium | 0 | 0 | 0 | 0 | 接手 |' "$seats"

  run dk-metrics --all
  rate=$(sect 首次通過率 <<< "$output")
  row '| claude | M | sonnet | medium | 1 | 0 | 0% | 0 | 0 | 樣本不足 |' "$rate"
  [ "$(grep -c '^| claude |' <<< "$rate")" -eq 1 ]
}
