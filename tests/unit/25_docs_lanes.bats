load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# 流程分級與精簡審查的文件斷言（AC10–AC14）。

has() { # FILE WORD…
  local f="$1" w; shift
  for w in "$@"; do
    grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; return 1; }
  done
}

# 一行（或一段）裡同時要有這幾個詞：免得詞散在別處也算過
line_has() { # FILE ANCHOR WORD…
  local f="$1" a="$2" l w; shift 2
  l=$(grep -F -- "$a" "$f") || { echo "$f 找不到含「$a」的行"; return 1; }
  for w in "$@"; do
    [[ "$l" == *"$w"* ]] || { echo "$f 「$a」那一行缺 $w"; return 1; }
  done
}

@test "lanes AC10: LEADER.md 有唯一一份級別判斷規則（大→小→中，拿不準選高一級）" {
  f="$DK_ROOT/LEADER.md"
  has "$f" '## 流程級別' '由上往下' '拿不準選高一級' 'dk-tier' 'DK_RISK_PATHS'
  line_has "$f" '**大**' '守望' '背景送訊' 'guard' '授權' '關卡' '審查' '合併' '2 波以上' '超過 3 位成員' '難度 L' '方向要人選'
  line_has "$f" '**小**' '原因清楚' '同一模組' '三處以內' '不碰'
  line_has "$f" '**中**' '其餘' '1 波做得完' '風險低'
  [ "$(grep -nF '**大**' "$f" | cut -d: -f1)" -lt "$(grep -nF '**小**' "$f" | cut -d: -f1)" ]
  [ "$(grep -nF '**小**' "$f" | cut -d: -f1)" -lt "$(grep -nF '**中**' "$f" | cut -d: -f1)" ]
  [ "$(wc -l < "$f")" -le 30 ]
  # 只此一份：另兩篇引用、不重寫
  for g in "$DK_ROOT/skills/brain/SKILL.md" "$DK_ROOT/skills/plan/SKILL.md"; do
    has "$g" '流程級別'
    refute_grep -F '拿不準選高一級' "$g"
    refute_grep -F '三處以內' "$g"
  done
}

@test "lanes AC10: plan 篇先判級、講原因、小改走雜務、人改級別的記法、中的簡短計畫" {
  f="$DK_ROOT/skills/plan/SKILL.md"
  has "$f" '先判流程級別' '一句話告訴人級別與原因' '（人指定）' '帶人原話的 `ruling:`'
  line_has "$f" '判成小' '不開任務' 'brain' 'dk-task-new' '至少是中'
  line_has "$f" '簡短計畫' '不 grill' '1 波' '審 1 輪' '8 條' '只留表頭' '名詞' '做法'
}

@test "lanes AC10: LEADER.md 的不跳轉與 plan 篇的不派工都補上判成小的例外" {
  line_has "$DK_ROOT/LEADER.md" '不互相自動跳轉' '佇列任務' '判成小'
  line_has "$DK_ROOT/skills/plan/SKILL.md" 'dkbo 計畫階段' '不派工' '判成小'
}

@test "lanes AC10: brain 篇判成小就講一句直接派雜務，危險類別照原條" {
  f="$DK_ROOT/skills/brain/SKILL.md"
  has "$f" 'LEADER.md「流程級別」'
  line_has "$f" '判成小' '沒撞在線成員' '講一句' '直接派雜務'
  refute_grep -F '三選一' "$f"
  has "$f" '碰到危險類別' '改開任務' '--allow-risk "<人的原話>"'
}

@test "lanes AC11: plan 篇的 grill 規則 9 點" {
  f="$DK_ROOT/skills/plan/SKILL.md"
  g=$(grep -F 'grill（' "$f") || { echo "plan 篇沒有 grill 段"; false; }
  for w in '只有大' '寫 brief 之前' '查程式碼就知道的不問' '一次一題並附建議答案' '最多 5 題' \
    '需求清楚就不問' '照建議' '其餘照建議' '怎樣算做好' '怎麼檢查' '`request.md`' '`## 追問`' '逐字' '領導問的' \
    '佇列' 'BOSS'; do
    [[ "$g" == *"$w"* ]] || { echo "grill 段缺 $w"; false; }
  done
}

@test "lanes AC12: plan 篇第 5、6 步的審查輪數、窄版複查、自行再開與 settled" {
  f="$DK_ROOT/skills/plan/SKILL.md"
  line_has "$f" '6. ' '第 1 輪必改為 0 就過' '中改完可收尾' '大至少審 2 輪' '只複查改過的地方' \
    '自己再開一輪' '目標' '級別' '成員' '波次表' '共用契約' '驗收標準大幅增刪' '不由腳本判' '不採納的必改' 'ruling:'
  # settled 行的寫法照共用契約
  has "$f" 'brief-review settled <N>: <別名>#<i>: <怎麼處理> / <別名>#<j>: …'
}

@test "lanes AC12: 佇列任務仍審到必改為 0；關卡① 交級別與沒複審的必改" {
  f="$DK_ROOT/skills/plan/SKILL.md"
  line_has "$f" '首段提示叫你照本段做' '仍審到必改為 0'
  line_has "$f" '7. 關卡①' '級別' '從哪級改成哪級' '修好了但沒有再複審' '要不要再審'
}

@test "lanes AC14: .dkbo/README.md 講流程級別、收尾、舊任務、與審查等級的差別、未分級" {
  f="$REPO_ROOT/.dkbo/README.md"
  has "$f" '流程級別' '收尾' 'brief-review settled' '只複查改過的地方'
  line_has "$f" '舊任務不受影響' '`級別：`'
  line_has "$f" '審查等級' '流程級別'
  line_has "$f" '未分級' '舊任務' '關卡①'
  # 雜務段：小改直接派，判斷規則指向 LEADER.md，不另抄一份
  refute_grep -F '派一位員工或給你三選一' "$f"
  refute_grep -F '三處以內' "$f"
  grep -F '**測試綠了才合併**' "$f" | grep -qF 'LEADER.md' || { echo "雜務段沒指向 LEADER.md"; false; }
}

@test "lanes AC14: 兩份頂層 README 的開任務與計畫審查段照新規則" {
  has "$REPO_ROOT/README.md" '流程級別' '只複查改過的地方' '中改完可收尾、大至少審 2 輪'
  has "$REPO_ROOT/README.en.md" 'process level' 'only re-check what changed' 'a large one needs at least 2 rounds'
}

@test "lanes AC14: 本任務條目含 feat(plan) 與一條測試行" {
  txt=$(changes_text 2026-12-25-lanes '流程級別') || { echo "讀不到本任務條目"; false; }
  [[ "$txt" == *'- feat(plan): '* ]] || { echo "條目缺 feat(plan)"; false; }
  [[ "$txt" == *'流程級別'* ]] || { echo "條目缺 流程級別"; false; }
  f="$REPO_ROOT/changes/2026-12-25-lanes.md"
  [ -f "$f" ] || skip "小檔已在出版時合成"
  bad=$(grep -vnE '^(- |  |$)' "$f" || true)
  [ -z "$bad" ] || { echo "格式不合: $bad"; false; }
  [ "$(grep -cE '^- 測試：\+[0-9]+（' "$f")" -eq 1 ]
  [ "$(grep -c '^- 測試：' "$f")" -eq 1 ]
}

@test "lanes 複審修正: 三檔沒把仍有效的規則刪掉或改反" {
  # 結案後任務 tab 要人自己關，只有任務結束前不用管
  has "$DK_ROOT/LEADER.md" '任務結束前那個 tab 不用手動關'
  line_has "$DK_ROOT/skills/plan/SKILL.md" '6. ' '審查沒過時**不關 reviewer 的 pane**' '新的一輪照同一套規則'
  # git clean 之後雜務本身還在：--abandon 會清掉分支，先救成果
  line_has "$DK_ROOT/skills/brain/SKILL.md" 'git clean -xdf' '雜務本身（pane、worktree、branch）沒事' '先救出要留的成果' '--abandon'
}

@test "lanes 複審修正: 三份 README 的收尾條件" {
  f="$REPO_ROOT/.dkbo/README.md"
  line_has "$f" '- 流程級別：' '有必改時至少審 2 輪'
  line_has "$f" '**收尾**' '不含人指定' '快照' '也要 2 個' '照抄範例不算' '移出佇列後仍算'
  has "$REPO_ROOT/README.md" '自行由大改中的仍要 2 輪' '含已移出佇列的'
  has "$REPO_ROOT/README.en.md" 'relabels from large to medium' 'even after it is removed from the queue'
}
