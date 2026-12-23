load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

@test "docs/ is out of version control and nothing tracked links into it" {
  grep -qE '^docs/$' "$REPO_ROOT/.gitignore" || { echo ".gitignore does not ignore docs/"; false; }
  [ -z "$(git -C "$REPO_ROOT" ls-files docs)" ] || { echo "docs/ is still tracked"; false; }
  # CHANGELOG 的歷史條目是當時的事實，不改。
  for f in README.md README.en.md .dkbo/README.md .dkbo/decisions.md .dkbo/tasks/BACKLOG.md; do
    refute_grep -q 'docs/design' "$REPO_ROOT/$f" || { echo "$f still points into docs/design"; false; }
  done
}

@test "stage docs reach skills by SKILL.md path, not only by slash command" {
  grep -q '.dkbo/skills/add-role/SKILL.md' "$DK_ROOT/skills/brain/SKILL.md"
  grep -q '.dkbo/skills/init/SKILL.md' "$DK_ROOT/LEADER.md"
}

@test "AC15: 多 repo 的 repo 前綴或交棒在各自對應的文件段落都提到" {
  grep -q 'DK_REPOS' "$DK_ROOT/LEADER.md"
  grep -q '<名>:' "$DK_ROOT/PROTOCOL.md"
  grep -q '<名>:' "$DK_ROOT/roles/reviewer.md"
  for f in README.md README.en.md .dkbo/README.md; do
    grep -qE '交棒|handoff' "$REPO_ROOT/$f" || { echo "$f 沒提到交棒"; false; }
  done
  grep -q 'feat(workspace)' "$REPO_ROOT/CHANGELOG.md"
  grep -q 'feat(repos)' "$REPO_ROOT/CHANGELOG.md"
}

@test "AC7: 交棒改開 tab，三份 README 與 .dkbo/README.md 不再說任務專屬 workspace" {
  for f in README.md README.en.md .dkbo/README.md; do
    grep -q 'tab' "$REPO_ROOT/$f" || { echo "$f 沒提到 tab"; false; }
    refute_grep '任務專屬的 herdr workspace' "$REPO_ROOT/$f"
    refute_grep 'a task-specific herdr workspace' "$REPO_ROOT/$f"
  done
  grep -q 'DK_TASK_TAB' "$DK_ROOT/README.md"
}

@test "Important4（0.16.0 反轉）: --run 的 tab 開在你叫 /dkbo-run 當下所在的 workspace，不再講計畫時記下" {
  # 0.11.0 的語意是「任務所屬的 workspace（計畫時記下）」；人拍板改成當下所在的（bklog AC11）。
  # 歷史紀錄不改寫：任務目錄、decisions.md、CHANGELOG 0.16.0 以前的節。
  while IFS= read -r f; do
    case "$f" in
      .dkbo/tasks/*|.dkbo/decisions.md|CHANGELOG.md) continue ;;
      tests/unit/25_docs_policy.bats) continue ;;
      # dk-metrics 的夾具是任務紀錄的原樣複製（cmp 等於來源），同屬歷史紀錄
      tests/fixtures/*-process.md|tests/fixtures/*-messages.log) continue ;;
    esac
    refute_grep -E '計畫時記下|recorded at plan time' "$REPO_ROOT/$f"
  done < <(git -C "$REPO_ROOT" ls-files)
  sec=$(awk '/^## [0-9]/{n++} n==1' "$REPO_ROOT/CHANGELOG.md")
  refute_grep -E '計畫時記下|recorded at plan time' <<< "$sec"
  for f in README.md .dkbo/README.md .dkbo/LEADER.md .dkbo/PROJECT.md .dkbo/skills/run/SKILL.md; do
    grep -qF '你叫 `/dkbo-run` 當下所在的 workspace' "$REPO_ROOT/$f" || { echo "$f 缺新說法"; false; }
    refute_grep -F '任務所屬的 workspace' "$REPO_ROOT/$f"
  done
  grep -qF 'the workspace you invoke `/dkbo-run` from' "$REPO_ROOT/README.en.md"
  refute_grep -F "task's workspace" "$REPO_ROOT/README.en.md"
}

@test "AC14: PROTOCOL 取紅不動共用 worktree、雜務的 [DONE] 句只出現一次、state 行數不算 touched 清單" {
  f="$DK_ROOT/PROTOCOL.md"
  grep -qF '取紅（證明新測試會紅）一律 cp 到獨立目錄或 `git archive <base>` 解到暫存目錄做，不在共用 worktree 用 `git stash`／`git checkout -- <檔>`' "$f"
  grep -qF '夥伴並跑的測試會讀到舊碼而假紅' "$f"
  [ "$(grep -cF 'dk-msg leader "[DONE] <一句結果>"' "$f")" -eq 1 ] || { echo "雜務 [DONE] 句不是恰好一次"; false; }
  grep -qF 'dk-msg leader "[DONE] review 波 N' "$f"
  grep -qF '`touched:` 底下的清單項以外 ≤20 行' "$f"
  grep -qF 'git archive <base>' "$DK_ROOT/templates/report-employee.md"
  grep -qF '不在共用 worktree 用 `git stash`' "$DK_ROOT/templates/report-employee.md"
}

@test "AC15: 額度耗盡當下 dk-kind down、兩種 [TIMEOUT]、補派 reviewer、領導訊息背景送" {
  grep -qF '任何來源確認某 kind 額度耗盡（畫面、CLI 狀態列、前一個任務的 ruling、人告知），當下 `dk-kind down <k> [--until …]`，不能只寫在 ruling 裡' "$DK_ROOT/LEADER.md"
  grep -qF '派 reviewer 或員工前先 `dk-kind`' "$DK_ROOT/LEADER.md"
  f="$DK_ROOT/skills/run/SKILL.md"
  grep -qF '仍在工作（未熔斷）' "$f"; grep -qF '不關 pane' "$f"
  grep -qF '閒置 N 分鐘未交' "$f"; grep -qF '[UNDELIVERED]' "$f"
  grep -qF 'dk-review --kinds <k>' "$f"; grep -qF '<別名>: skipped (<理由>)' "$f"
  grep -qF '背景送' "$f"
  refute_grep -F '該 kind 已寫進 `.task.env` 的 `DK_KIND_DOWN`' "$f"
  grep -qF 'dk-brief-review --kinds <k>' "$DK_ROOT/skills/plan/SKILL.md"
}

@test "AC16: 三份 README 的 dk-kind 補 down、dk-task-close 補任務 tab 不自動關" {
  for f in README.md README.en.md .dkbo/README.md; do
    grep -qF 'dk-kind down' "$REPO_ROOT/$f" || { echo "$f 缺 dk-kind down"; false; }
    grep -qF 'herdr tab close <id>' "$REPO_ROOT/$f" || { echo "$f 缺 tab close"; false; }
  done
  grep -E '^\| `dk-task-close`' "$REPO_ROOT/README.md" | grep -qF '任務 tab 不自動關'
  grep -E '^\| `dk-task-close`' "$REPO_ROOT/README.en.md" | grep -qF 'herdr tab close <id>'
  # dk-kind down 的簽名照契約原句
  grep -qF -- '`dk-kind down <k> [--until YYYY-MM-DDTHH:MM] [--note <文字>]`' "$REPO_ROOT/README.md"
  grep -qF -- '`dk-kind down <k> [--until YYYY-MM-DDTHH:MM] [--note <文字>]`' "$DK_ROOT/README.md"
  grep -qF -- '`dk-kind down <k> [--until YYYY-MM-DDTHH:MM] [--note <text>]`' "$REPO_ROOT/README.en.md"
}

@test "AC13: skills/run/SKILL.md 帶新規範的五個字串，三份 README 都提到 dk-kind" {
  for w in 'hit:' 'dk-kind up' '未 ack' 'wave-open <N> --refresh' '不等人看畫面'; do
    grep -q -- "$w" "$DK_ROOT/skills/run/SKILL.md" || { echo "SKILL.md 缺 $w"; false; }
  done
  for f in README.md README.en.md .dkbo/README.md; do
    grep -q 'dk-kind' "$REPO_ROOT/$f" || { echo "$f 沒提到 dk-kind"; false; }
  done
}

@test "AC17: 波中改 brief 只請原 dev 重做時要回 [FIXED]，不再回 [DONE]" {
  grep -q -- '回 `\[FIXED\]`' "$DK_ROOT/skills/run/SKILL.md"
}
@test "檔位：S 只給純機械工作，審查後的修復波至少 M" {
  grep -q -- 'S 只給純機械的工作' "$DK_ROOT/skills/plan/SKILL.md"
  grep -q -- '審查後的修復波成員至少 M' "$DK_ROOT/skills/run/SKILL.md"
  grep -q -- 'S 純機械照做' "$DK_ROOT/skills/add-role/SKILL.md"
}
@test "整枝評議判不修時 ruling 要標明前提是實測還是推測" {
  grep -q -- '前提是\*\*實測\*\*還是\*\*推測\*\*' "$DK_ROOT/skills/run/SKILL.md"
}
@test "單波任務與整枝評議後的修復波，同一份 diff 不審兩次" {
  grep -q -- '只有一波的任務' "$DK_ROOT/skills/run/SKILL.md"
  grep -q -- 'review task skipped: 單波' "$DK_ROOT/skills/run/SKILL.md"
  grep -q -- '這一輪就算下一輪整枝評議' "$DK_ROOT/skills/run/SKILL.md"
}
@test "reviewer 出廠檔位是 L（settings、seed、dk_settings 預設一致）" {
  grep -q '^DK_REVIEW_TIER="L"' "$REPO_ROOT/.dkbo/settings.env"
  grep -q '^DK_REVIEW_TIER="L"' "$REPO_ROOT/.dkbo/templates/seed/settings.seed.env"
  grep -q 'DK_REVIEW_TIER="L"$' "$REPO_ROOT/.dkbo/lib/common.sh"
}
@test "晚到的 reviewer 算在它的那一輪：計畫審查等該輪全員，不再達人數就走" {
  f="$DK_ROOT/skills/plan/SKILL.md"
  for w in '晚到' '那一輪' '全員'; do grep -qF -- "$w" "$f" || { echo "plan SKILL 缺 $w"; false; }; done
  refute_grep -F 'skipped (關卡①時未回)' "$f"
  refute_grep -F '不等晚到的 reviewer' "$f"
}
@test "brloop AC5: plan SKILL 第 5、6 步是續看迴圈（必改、--recheck、--over-cap、4 輪），不再說告訴人改了什麼" {
  f="$DK_ROOT/skills/plan/SKILL.md"
  for w in '必改' '--recheck' '--over-cap' '4 輪' '--kinds <k>' '結案方式'; do grep -qF -- "$w" "$f" || { echo "plan SKILL 缺 $w"; false; }; done
  refute_grep -F '告訴人改了什麼' "$f"
  [ "$(wc -l < "$f")" -le 25 ]
}
@test "brloop 修復: plan SKILL 收斂後動到必改等級內容就 --recheck（腳本放行），第 7 步括註提 --gate1 擋未結束的一輪與未收斂" {
  f="$DK_ROOT/skills/plan/SKILL.md"
  for w in '動到必改等級的內容要再 `--recheck`' '未結束的一輪' '未收斂'; do grep -qF -- "$w" "$f" || { echo "plan SKILL 缺 $w"; false; }; done
  grep -qF -- '收斂後動到必改等級' "$REPO_ROOT/.dkbo/README.md"
}
@test "員工的完整測試只在送 DONE／FIXED 前跑一次" {
  grep -q -- '完整測試只在送 `\[DONE\]`／`\[FIXED\]` 前跑一次' "$DK_ROOT/PROTOCOL.md"
}
@test "run 開跑後不停車：自己裁定記 [自主]、熔斷器取代關卡②、審批卡住自己重派" {
  f="$DK_ROOT/skills/run/SKILL.md"
  grep -q -- '## 不停車' "$f"
  grep -q -- 'ruling: \[自主\]' "$f"
  grep -q -- '不用 AskUserQuestion' "$f"
  grep -q -- '## 熔斷器' "$f"
  grep -q -- '不開第二個修復波' "$f"
  grep -q -- '員工 `\[BLOCKED\]`' "$f"
  grep -q -- '不等人看畫面' "$f"
  refute_grep '關卡②' "$f"
  refute_grep '告知人去按審批' "$f"
  refute_grep '不能依 brief 判者升關卡②' "$DK_ROOT/LEADER.md"
  grep -q -- 'ruling: \[自主\]' "$DK_ROOT/LEADER.md"
  grep -q -- '## 自主裁定（待你複核）' "$DK_ROOT/templates/report.md"
  refute_grep '不能判的問你' "$REPO_ROOT/README.md"
  refute_grep 'otherwise it asks you' "$REPO_ROOT/README.en.md"
  refute_grep '員工升報時問你' "$DK_ROOT/README.md"
  grep -q -- '附截圖' "$DK_ROOT/roles/qa.md"
}
@test "dev→qa 的 [DONE] 背景送：PROTOCOL 不再說照常即時送達" {
  refute_grep '（dev→qa）照常即時送達' "$DK_ROOT/PROTOCOL.md"
  grep -q -- 'dev 送給 qa 的 `\[DONE\]` 在背景送' "$DK_ROOT/PROTOCOL.md"
}

@test "noprompt AC7: PROTOCOL 停止條件改成正面指示，不再說 acceptEdits 與等人按" {
  f="$DK_ROOT/PROTOCOL.md"
  refute_grep 'acceptEdits' "$f"
  refute_grep 'Do you want to proceed' "$f"
  grep -qF 'dkbo guard:' "$f"
  grep -qF 'scratchpad' "$f"
  grep -qF '`rm -r <一個寫明的路徑>`' "$f"
  grep -qF '$(…)' "$f"
  # 第一段的語意不變
  grep -qF '不 push、不改寫歷史' "$f"
  [ "$(wc -l < "$f")" -le 120 ]
}

@test "noprompt AC8: run SKILL 的 [BLOCKED] 條講寬限、自解與 guard" {
  f="$DK_ROOT/skills/run/SKILL.md"
  grep -qF 'block self-cleared' "$f"
  grep -qF 'KIND_BLOCK_GRACE_SEC' "$f"
  grep -qF 'dkbo guard' "$f"
  [ "$(wc -l < "$f")" -le 60 ]
}

@test "noprompt AC9: .dkbo/README.md 有員工 guard 一節與新的鍵、變數、函式；CHANGELOG Unreleased 有三條與升級提醒" {
  f="$REPO_ROOT/.dkbo/README.md"
  for w in '員工 guard' 'DK_GUARD_DENY_RE' 'kind_guard_args' 'KIND_BLOCK_GRACE_SEC' 'hooks/dk-guard' 'LICENSE-mattpocock-skills' 'claude-employee.settings.json'; do
    grep -qF -- "$w" "$f" || { echo ".dkbo/README.md 缺 $w"; false; }
  done
  sec=$(awk '/^## Unreleased/{f=1;next} /^## [0-9]/{f=0} f' "$REPO_ROOT/CHANGELOG.md")
  for w in 'feat(guard)' 'feat(watch)' 'docs(protocol)' '升級：' 'chmod' 'KIND_BLOCK_GRACE_SEC' 'DK_GUARD_DENY_RE' '尚未實跑' '--add-dir'; do
    [[ "$sec" == *"$w"* ]] || { echo "CHANGELOG Unreleased 缺 $w"; false; }
  done
  # 測試條數是實跑值，不留 N／M 佔位
  grep -qE '^- 測試：[0-9]+ bats（\+[0-9]+' <<< "$sec" || { echo "CHANGELOG Unreleased 測試條數仍是佔位"; false; }
  # 失敗放行要分兩種：整條放行與只略過自訂樣式；不得併成一句
  line=$(grep -F -- '- 失敗放行：' "$f")
  [[ "$line" == *'整條放行'* ]] || { echo "README 的失敗放行沒寫整條放行"; false; }
  [[ "$line" == *'只略過專案自訂'* ]] || { echo "README 的失敗放行沒寫只略過專案自訂"; false; }
  refute_grep -F 'stdin 不是 JSON、沒有 `jq`、讀不到' "$f"
  # 34_kind_down 改的是過期的寫死日期，不是鍵數
  refute_grep -F '`23_leader_kind`、`34_kind_down` 的 settings 鍵數' "$REPO_ROOT/CHANGELOG.md"
  [[ "$sec" == *'`34_kind_down` 把過期的寫死日期'* ]] || { echo "CHANGELOG 沒寫 34_kind_down 是日期過期"; false; }
}

@test "autofinish AC7: run SKILL 講 --auto 的結案分支、DK_FINISH、退回原因、未達成標記與前綴，且仍 ≤60 行" {
  f="$DK_ROOT/skills/run/SKILL.md"
  for w in 'dk-task-close --auto' 'DK_FINISH' 'auto-declined' '【未達成】' 'merge-close' '`單波`' '`修復波`' '不得自己改 `DK_FINISH`' '不得自己記新的 `ok` verdict'; do
    grep -qF -- "$w" "$f" || { echo "run SKILL 缺 $w"; false; }
  done
  # 不停車段的例外句改成結案方式；舊說法不留
  refute_grep -F '關卡③（合併）' "$f"
  grep -qF '關卡③（結案方式是等人，或 `dk-task-close --auto` 退回時）' "$f"
  refute_grep -F '對應驗收項在 brief 標未達成' "$f"
  refute_grep -F 'park 成未達成' "$f"
  [ "$(wc -l < "$f")" -le 60 ]
}

@test "autofinish AC8: plan SKILL 第 7 步請人決定結案方式、列三個合法值，不留舊說法" {
  f="$DK_ROOT/skills/plan/SKILL.md"
  for w in '結案方式' '等人' '自動合併' '自動合併並關 tab'; do
    grep -qF -- "$w" "$f" || { echo "plan SKILL 缺 $w"; false; }
  done
  refute_grep -F '四種硬條件' "$f"
  [ "$(wc -l < "$f")" -le 25 ]
}

@test "autofinish AC9: .dkbo/README.md 有結案方式一節，頂層 README 與 CHANGELOG Unreleased 同步" {
  f="$REPO_ROOT/.dkbo/README.md"
  for w in '結案方式' 'DK_FINISH' 'dk-task-close --auto' 'git revert -m 1' '退出碼 6' '摘要：' 'auto-declined' '.task.env'; do
    grep -qF -- "$w" "$f" || { echo ".dkbo/README.md 缺 $w"; false; }
  done
  for f in README.md README.en.md; do
    grep -qF -- 'dk-task-close --auto' "$REPO_ROOT/$f" || { echo "$f 缺 dk-task-close --auto"; false; }
  done
  sec=$(awk '/^## Unreleased/{f=1;next} /^## [0-9]/{f=0} f' "$REPO_ROOT/CHANGELOG.md")
  for w in 'feat(finish)' 'DK_FINISH' 'auto-declined' '尚未實跑' 'DK_TEST_CMD' '升級（結案方式）'; do
    [[ "$sec" == *"$w"* ]] || { echo "CHANGELOG Unreleased 缺 $w"; false; }
  done
}

@test "brloop AC6: README 三份與 CHANGELOG Unreleased 講計畫審查收斂迴圈" {
  f="$REPO_ROOT/.dkbo/README.md"
  for w in 'brief-review round' '--recheck' '--over-cap' '4 輪' 'DK_REVIEW_MIN' '--abandon' '--kinds' 'p1–p12' 'dk-wave-close --agent'; do
    grep -qF -- "$w" "$f" || { echo ".dkbo/README.md 缺 $w"; false; }
  done
  grep -qF -- '要等該輪全員交' "$f"
  grep -qF -- '`--recheck` 請同一批續看' "$REPO_ROOT/README.md"
  grep -qF -- '`--recheck` asks the same batch to look again' "$REPO_ROOT/README.en.md"
  grep -qF -- '同一位 reviewer 續看' "$REPO_ROOT/README.md"
  grep -qF -- 'the same reviewers to look again' "$REPO_ROOT/README.en.md"
  sec=$(awk '/^## Unreleased/{f=1;next} /^## [0-9]/{f=0} f' "$REPO_ROOT/CHANGELOG.md")
  for w in 'feat(brief-review)' '升級（計畫審查迴圈）' '尚未實跑' '--over-cap' '必改數走勢'; do
    [[ "$sec" == *"$w"* ]] || { echo "CHANGELOG Unreleased 缺 $w"; false; }
  done
  grep -qE '^- 測試：[0-9]+ bats（\+[0-9]+' <<< "$sec" || { echo "CHANGELOG Unreleased 測試條數仍是佔位"; false; }
  [[ "$sec" == *'收斂後仍可 `--recheck` 再審'* ]] || { echo "CHANGELOG feat 條缺 收斂後仍可 --recheck 再審"; false; }
  line=$(grep -E '^- 測試：[0-9]+ bats' <<< "$sec")
  # 不用 ${line//[^（]/}：LC_ALL=C 下字元類逐位元組比對，會算錯；grep -o 比字串本身，任何 locale 都對
  o=$(grep -o '（' <<< "$line" | wc -l); c=$(grep -o '）' <<< "$line" | wc -l)
  [ "$o" -eq "$c" ] || { echo "CHANGELOG 測試那行全形括號不成對: $o vs $c"; false; }
}

@test "metrics AC5: .dkbo/README.md、兩份頂層 README 的指令表與 run SKILL 講 dk-metrics" {
  f="$REPO_ROOT/.dkbo/README.md"
  for w in 'dk-metrics' 'guard.log' '--all' '## 中斷' '修復波' '自動合併' '送不到' '[UNDELIVERED]' '無紀錄'; do
    grep -qF -- "$w" "$f" || { echo ".dkbo/README.md 缺 $w"; false; }
  done
  for r in README.md README.en.md; do
    grep -qE '^\| `dk-metrics' "$REPO_ROOT/$r" || { echo "$r 指令表缺 dk-metrics 列"; false; }
  done
  # 指令表的順序：dk-metrics 緊接在 dk-timeline 之後
  for r in README.md README.en.md; do
    t=$(grep -nE '^\| `dk-timeline`' "$REPO_ROOT/$r" | cut -d: -f1)
    m=$(grep -nE '^\| `dk-metrics' "$REPO_ROOT/$r" | cut -d: -f1)
    [ "$m" -eq $((t+1)) ] || { echo "$r: dk-metrics 列不在 dk-timeline 之後（$t / $m）"; false; }
  done
  grep -qF -- 'dk-metrics' "$REPO_ROOT/.dkbo/skills/run/SKILL.md"
  # 句子是改寫、不是加行：行數上限由 04_docs 守，這裡確認 dk-timeline 與 dk-metrics 在同一行
  grep -E 'dk-timeline' "$REPO_ROOT/.dkbo/skills/run/SKILL.md" | grep -qF -- 'dk-metrics'
  sec=$(awk '/^## Unreleased/{f=1;next} /^## [0-9]/{f=0} f' "$REPO_ROOT/CHANGELOG.md")
  for w in 'feat(metrics)' '升級（metrics）' '尚未在下游專案實跑' 'guard.log'; do
    [[ "$sec" == *"$w"* ]] || { echo "CHANGELOG Unreleased 缺 $w"; false; }
  done
}
