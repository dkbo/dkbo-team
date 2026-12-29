load ../helpers
load 16_brief_check
# 16_brief_check.bats 的後半（拆成兩檔讓 CI 能分開同時跑）。
@test "bklog Minor②: 欄數閘走 dk_brief_ncols，不再內聯一份切欄 awk" {
  grep -q 'dk_brief_ncols' "$DK_ROOT/bin/dk-brief-check"
  refute_grep -q 'print nf' "$DK_ROOT/bin/dk-brief-check"
}

@test "rest AC6: 「做什麼」欄含 \| 時取波次成員照常（dev 計數與獨佔資源）" {
  # 回歸守護，不要求取紅：舊碼只取第 1、3 欄，「做什麼」（第 4 欄）的 \| 本來就不影響；
  # 136／143 行改走跳脫感知切欄只為一致，這條守的是改完成員照樣取得到。
  sed -i 's#^| 1 | 實作 | backend | POST /login | M |#| 1 | 實作 | backend | 拆 a\\|b | M |#' "$b"
  sed -i 's#^| 1 | 實作 | qa | 驗 API | S |#| 1 | 實作 | qa | 驗 x\\|y | S |#' "$b"
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | src/api/** | src/web/** | db |#' "$b"
  sed -i 's#^| qa | tests/\*\* | — |$#| qa | tests/** | — | db |#' "$b"
  printf '| backend-b | db/b/** | — |\n' | sed -i '/^| qa | tests/r /dev/stdin' "$b"
  printf '| 1 | 實作 | backend-b | 表 c\\|d | S | 過 | |\n' | sed -i '/^| 1 | 實作 | qa/r /dev/stdin' "$b"
  grep -qF '| 拆 a\|b |' "$b"; grep -qF '| 驗 x\|y |' "$b"; grep -qF '| 表 c\|d |' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]
  [[ "$output" == *"獨佔資源 db 同時被 backend 與 qa 宣告"* ]] || { echo "$output"; false; }
  echo 'DK_TAB1_SLOTS="1"' >> "$DK_ROOT/settings.env"
  run dk-brief-check
  [[ "$output" == *"WARN 波次表 1: dev 成員 2 位超過 tab 1 的 1 格"* ]] || { echo "$output"; false; }
}

# --- 占位所有權與 qa 的 — ---------------------------------------------------

@test "qa（group: review）的可改欄可以寫 —；dev 不行" {
  sed -i 's#^| qa | tests/\*\* | — |#| qa | — | src/** |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  fixture_brief "$d"; sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |#| backend | — | src/web/** |#' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 所有權 backend: 可改欄為空（只有 qa 這類 group: review 的成員可以寫 —）"* ]]
}
@test "可改欄的 glob 在 brief 別處被寫成占位／不得寫入 → FAIL 指出行號" {
  sed -i 's#^| qa | tests/\*\* | — |#| qa | tests/**, scripts/qa/login/** | — |#' "$b"
  sed -i 's#^bash 3.2+；不得使用 bash 4 語法$#&\nqa 的探測腳本一律放 scratchpad，`scripts/qa/login/**` 只是占位、不得寫入。#' "$b"
  ln=$(grep -n '只是占位' "$b" | cut -d: -f1)
  run dk-brief-check; [ "$status" -eq 1 ]
  [[ "$output" == *"FAIL 所有權 qa: 可改欄的 scripts/qa/login/** 在第 $ln 行被寫成占位／不得寫入"* ]]
  [[ "$output" != *"tests/**"*"占位"* ]]
}

# --- 同一波 dev 的負載（只 WARN） --------------------------------------------

@test "同一波 dev 檔位不同且 AC 數差 1.5 倍以上 → WARN 工作量不均，列出每位的檔位與 AC 數" {
  sed -i 's#^| 1 | 實作 | qa | 驗 API | S | 全過 | |$#| 1 | 實作 | frontend-cart | 主題換皮（AC4）、摘要卡（AC5）、活動欄（AC6） | L | AC4–AC8 綠 | |\n&#' "$b"
  sed -i 's#^| 1 | 實作 | backend | POST /login | M | 測試過 | 預設 |$#| 1 | 實作 | backend | API（AC1）、fixture（AC3） | M | AC1–AC3 綠 | 預設 |#' "$b"
  sed -i 's#^| 2 | 實作 | frontend-cart | 表單 | S | 可用 | kinds: claude codex |$#| 2 | 實作 | backend | 收尾 | S | 可用 | kinds: claude codex |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 波次表 1: dev 工作量不均（backend M AC×3、frontend-cart L AC×5）"* ]]
}
@test "檔位相同、AC 差不多的同一波不吵；型態「待命」的不算" {
  sed -i 's#^| 1 | 實作 | qa | 驗 API | S | 全過 | |$#| 1 | 實作 | frontend-cart | AC4、AC5 | M | 綠 | |\n&#' "$b"
  sed -i 's#^| 1 | 實作 | backend | POST /login | M | 測試過 | 預設 |$#| 1 | 實作 | backend | AC1–AC3 | M | 綠 | 預設 |#' "$b"
  sed -i 's#^| 2 | 實作 | frontend-cart | 表單 | S | 可用 | kinds: claude codex |$#| 2 | 實作 | backend | 收尾 | M | 可用 | kinds: claude codex |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  sed -i 's#^| 1 | 實作 | frontend-cart | AC4、AC5 | M |#| 1 | 待命 | frontend-cart | 只修 qa 的 BUG | S |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}
@test "同一個角色在同一波拆成兩位、彼此之間沒有共用契約 → WARN；補上契約就不吵" {
  sed -i 's#^| frontend-cart | src/web/\*\* | src/api/types.ts |$#| frontend-cart | src/web/cart/** | src/api/types.ts |\n| frontend-shell | src/web/shell/** | src/api/types.ts |#' "$b"
  sed -i 's#^| 2 | 實作 | frontend-cart | 表單 | S | 可用 | kinds: claude codex |$#&\n| 2 | 實作 | frontend-shell | 殼層 | S | 可用 | |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 波次表 2: frontend-cart 與 frontend-shell 是同一個角色拆成的兩位，共用契約裡沒有它們之間的契約"* ]]
  sed -i 's#^| login API | backend | frontend-cart, qa |.*$#&\n| 殼層 hooks | frontend-shell@波2 | frontend-cart@波2 | useCart() | 動它要先 ESCALATE |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}

@test "結案方式: 三個合法值各過（有無尾註皆可）、非法值 FAIL 並列出三個合法值、沒有這一行照過" {
  for v in 等人 自動合併 "自動合併並關 tab"; do
    fixture_brief "$d"; sed -i "3a 結案方式：$v   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）" "$b"
    run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
    fixture_brief "$d"; sed -i "3a 結案方式：$v" "$b"
    run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  done
  fixture_brief "$d"; sed -i "3a 結案方式：自動合併 並關 tab   （尾註）" "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 結案方式"* ]]
  [[ "$output" == *"等人"* && "$output" == *"自動合併"* && "$output" == *"自動合併並關 tab"* ]]; [[ "$output" == *"1 FAIL"* ]]
  fixture_brief "$d"; sed -i "3a 結案方式：" "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 結案方式"* ]]
  fixture_brief "$d"   # 舊 brief：沒有這一行，不 FAIL 也不 WARN
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}
@test "並跑: 兩個任務同一個非熱點檔 → WARN 列出那一對，exit 0，不印 OK 也不印「並跑：可」" {
  other_task rival 對手任務 running 'src/api/types.ts'
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | src/api/types.ts | src/web/** |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 並跑 rival（進行中）: 與本任務重疊：src/api/types.ts↔src/api/types.ts"* ]]
  [ "$output" != OK ]; refute_grep -q '並跑：可' <<< "$output"; refute_grep -q FAIL <<< "$output"
}
@test "並跑: 我方 dir/** 包住對方的檔 → WARN；對方 dir/** 包住我方的檔也是；一對一行、多對用、串起" {
  other_task rival 對手任務 running 'src/api/x.ts, src/web/**'
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 並跑 rival（進行中）: 與本任務重疊：src/api/**↔src/api/x.ts、src/web/**↔src/web/**"* ]]
  [ "$(grep -c '^WARN 並跑 rival' <<< "$output")" -eq 1 ]
  other_task wide 寬任務 running 'tests/**'
  run dk-brief-check; [[ "$output" == *"WARN 並跑 wide（進行中）: 與本任務重疊：tests/**↔tests/**"* ]]
}
@test "並跑: 熱點字面相等 → INFO（不計 WARN）、仍以 OK 收尾、印「並跑：可」" {
  echo 'DK_HOTSPOTS="CHANGELOG.md README.md"' >> "$DK_ROOT/settings.env"
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | src/api/**, CHANGELOG.md | src/web/** |#' "$b"
  other_task rival 對手任務 running 'CHANGELOG.md'
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"INFO 並跑 rival（進行中）: 只重疊熱點 CHANGELOG.md（可並跑，合併時預期機械式衝突）"* ]]
  [[ "$output" == *"並跑：可（rival（進行中））"* ]]
  refute_grep -q '^WARN' <<< "$output"
  [ "${lines[$((${#lines[@]}-1))]}" = OK ]
}
@test "並跑: 熱點被 dir/** 包住不算熱點 → WARN" {
  echo 'DK_HOTSPOTS="docs/CHANGELOG.md"' >> "$DK_ROOT/settings.env"
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | docs/**, src/api/** | src/web/** |#' "$b"
  other_task rival 對手任務 running 'docs/CHANGELOG.md'
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 並跑 rival（進行中）: 與本任務重疊：docs/**↔docs/CHANGELOG.md"* ]]
  refute_grep -q '^INFO' <<< "$output"
}
@test "並跑: 同一個對手一對是熱點、一對不是 → 只印 WARN（每一對都列，含熱點那對），不另印 INFO" {
  echo 'DK_HOTSPOTS="CHANGELOG.md"' >> "$DK_ROOT/settings.env"
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | src/api/**, CHANGELOG.md | src/web/** |#' "$b"
  other_task rival 對手任務 running 'CHANGELOG.md, src/api/x.ts'
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 並跑 rival（進行中）: 與本任務重疊：src/api/**↔src/api/x.ts、CHANGELOG.md↔CHANGELOG.md"* ]]
  refute_grep -q '^INFO 並跑 rival' <<< "$output"
}
@test "並跑: 對方是 planning → 標「計畫中」" {
  other_task later 之後的任務 planning 'src/web/**'
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 並跑 later（計畫中）: 與本任務重疊：src/web/**↔src/web/**"* ]]
}
@test "並跑: 沒有重疊 → 「並跑：可（…）」列出每個進行中任務與狀態，最後仍是 OK" {
  other_task a 任務甲 running 'lib/a/**'; other_task b 任務乙 planning 'lib/b/**'
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"並跑：可（a（進行中）、b（計畫中））"* ]]
  [ "${lines[$((${#lines[@]}-1))]}" = OK ]
}
@test "並跑: 對方 INDEX 狀態是 done／abandoned 不比；INDEX 沒有那一列也不比" {
  other_task old1 舊任務一 done 'src/api/**'; other_task old2 舊任務二 abandoned 'src/api/**'
  mkdir -p "$DK_ROOT/tasks/2026-12-01-ghost"; printf 'DK_SHORT="ghost"\nDK_DISPLAY="沒列的任務"\n' > "$DK_ROOT/tasks/2026-12-01-ghost/.task.env"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}
@test "並跑: 資料夾沒有 .task.env 不算任務" {
  other_task noenv 無環境檔 running 'src/api/**'; rm "$DK_ROOT/tasks/2026-12-01-noenv/.task.env"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}
@test "並跑: 自己不跟自己比（自己的 INDEX 列是 running 也一樣）" {
  printf '| 2026-12-01 | 使用者登入 | task | running | — |\n' >> "$DK_ROOT/tasks/INDEX.md"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  run dk-brief-check "$b"; [ "$output" = OK ]
}
@test "並跑: 對方 brief 缺檔或沒有所有權列 → 「讀不到所有權表」WARN（無短名括號）" {
  other_task gone 不見的任務 running 'src/api/**'; rm "$DK_ROOT/tasks/2026-12-01-gone/brief.md"
  other_task bare 空殼任務 planning 'src/api/**'; printf '# 空殼\n' > "$DK_ROOT/tasks/2026-12-01-bare/brief.md"
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 並跑 gone: 讀不到所有權表，無法比對"* ]]
  [[ "$output" == *"WARN 並跑 bare: 讀不到所有權表，無法比對"* ]]
  refute_grep -q '並跑：可' <<< "$output"
}
@test "並跑: 不 source 對方的 .task.env（裡頭的指令不會被執行）、不寫任何檔" {
  other_task rival 對手任務 running 'lib/z/**'
  echo "touch $PROJECT/pwned" >> "$DK_ROOT/tasks/2026-12-01-rival/.task.env"
  before=$(find "$DK_ROOT/tasks" -type f -exec md5sum {} + | sort | md5sum)
  run dk-brief-check; [ "$status" -eq 0 ]
  [ ! -e "$PROJECT/pwned" ]
  [ "$(find "$DK_ROOT/tasks" -type f -exec md5sum {} + | sort | md5sum)" = "$before" ]
}
@test "並跑: DK_DISPLAY 含 | 時 INDEX 那一列寫成 ／ 也對得到" {
  other_task pipe 'A|B任務' running 'src/api/**'
  run dk-brief-check; [ "$status" -eq 0 ]; [[ "$output" == *"WARN 並跑 pipe（進行中）"* ]]
}
@test "並跑: settings.env 沒有 DK_HOTSPOTS 這個鍵 → 視為空（全部算 WARN）" {
  sed -i '/^DK_HOTSPOTS=/d' "$DK_ROOT/settings.env"
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | CHANGELOG.md | src/web/** |#' "$b"
  other_task rival 對手任務 running 'CHANGELOG.md'
  run dk-brief-check; [ "$status" -eq 0 ]; [[ "$output" == *"WARN 並跑 rival（進行中）: 與本任務重疊：CHANGELOG.md↔CHANGELOG.md"* ]]
}
@test "並跑: 多 repo 前綴不同不算重疊，前綴相同才算" {
  setup_multirepo; rm "$d/.repos"   # 計畫階段（還沒有 .repos）：repo 名字取自 DK_REPOS
  sed -i -e 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | api:src/x.ts | api:src/web/** |#' \
         -e 's#^| frontend-cart | src/web/\*\* | src/api/types.ts |$#| frontend-cart | shared:lib/** | api:src/api/types.ts |#' \
         -e 's#^| qa | tests/\*\* | — |$#| qa | shared:tests/** | — |#' "$b"
  other_task rival 對手任務 running 'shared:src/x.ts, main:lib/a/**'
  run dk-brief-check; [ "$status" -eq 0 ]
  refute_grep -q '^WARN 並跑' <<< "$output"; [[ "$output" == *"並跑：可（rival（進行中））"* ]]
  other_task rival2 對手二 running 'api:src/x.ts'
  run dk-brief-check; [ "$status" -eq 0 ]; [[ "$output" == *"WARN 並跑 rival2（進行中）: 與本任務重疊：api:src/x.ts↔api:src/x.ts"* ]]
}
@test "夾具: 來源 repo 的 HEAD 裡 commit 了一個 running 的任務，setup_project 之後 dk-brief-check 仍是 OK" {
  src=$(mktemp -d)
  cp -r "$REPO_ROOT/.dkbo" "$src/.dkbo"; rm -rf "$src"/.dkbo/tasks/2026-*; : > "$src/.dkbo/.sessions/.gitkeep"
  mkdir -p "$src/tests"; cp -r "$REPO_ROOT/tests/stub" "$src/tests/stub"
  printf '| 日期 | 名稱 | 型態 | 狀態 | 一句結論 |\n|---|---|---|---|---|\n| 2026-12-01 | 進行中的任務 | task | running | — |\n| 2026-12-02 | 規劃中的任務 | task | planning | — |\n| 2026-12-03 | 沒有資料夾的任務 | task | running | — |\n' > "$src/.dkbo/tasks/INDEX.md"
  for t in 2026-12-01-live:進行中的任務 2026-12-02-plan:規劃中的任務; do
    mkdir -p "$src/.dkbo/tasks/${t%%:*}"
    printf 'DK_SHORT="x"\nDK_DISPLAY="%s"\n' "${t#*:}" > "$src/.dkbo/tasks/${t%%:*}/.task.env"
    printf '## 檔案所有權\n| 成員 | 可改 | 只讀 |\n|---|---|---|\n| backend | src/api/** | — |\n' > "$src/.dkbo/tasks/${t%%:*}/brief.md"
  done
  git -C "$src" init -q; git -C "$src" add -A; git -C "$src" -c user.name=t -c user.email=t@t commit -q -m base
  teardown_project
  REPO_ROOT="$src" setup_project
  [ ! -e "$DK_ROOT/tasks/2026-12-01-live" ]; [ ! -e "$DK_ROOT/tasks/2026-12-02-plan" ]
  grep -q '進行中的任務' "$DK_ROOT/tasks/INDEX.md"      # INDEX 列不動：夾具的 INDEX 可能有沒有資料夾的 planning／running 列
  d=$(fixture_task login 使用者登入); fixture_brief "$d"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  rm -rf "$src"
}
@test "夾具: 已完成（done）的任務資料夾照樣帶進夾具" {
  src=$(mktemp -d)
  cp -r "$REPO_ROOT/.dkbo" "$src/.dkbo"; rm -rf "$src"/.dkbo/tasks/2026-*
  mkdir -p "$src/tests"; cp -r "$REPO_ROOT/tests/stub" "$src/tests/stub"
  printf '| 日期 | 名稱 | 型態 | 狀態 | 一句結論 |\n|---|---|---|---|---|\n| 2026-12-01 | 做完的任務 | task | done | merged abc |\n' > "$src/.dkbo/tasks/INDEX.md"
  mkdir -p "$src/.dkbo/tasks/2026-12-01-fin"; printf 'DK_SHORT="fin"\nDK_DISPLAY="做完的任務"\n' > "$src/.dkbo/tasks/2026-12-01-fin/.task.env"
  git -C "$src" init -q; git -C "$src" add -A; git -C "$src" -c user.name=t -c user.email=t@t commit -q -m base
  teardown_project
  REPO_ROOT="$src" setup_project
  [ -f "$DK_ROOT/tasks/2026-12-01-fin/.task.env" ]
  rm -rf "$src"
}

@test "lanes AC1: 四個合法值各過（有無尾註皆可）" {
  local v
  for v in 中 大 "中（人指定）" "大（人指定）"; do
    level_brief "$v"; run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
    level_brief "$v   （預設取高的一級）"; run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  done
}

@test "lanes AC1: 非法值與空值 FAIL 並列出四個值" {
  local v
  for v in 小 "" "中 （人指定）" "大（人指定）（說明）"; do
    level_brief "$v"; run dk-brief-check; [ "$status" -eq 1 ]
    [[ "$output" == *"FAIL 級別: 值須為 中、大、中（人指定）、大（人指定）"* ]]; [[ "$output" == *"1 FAIL"* ]]
  done
}

@test "lanes AC1: 中 超過 1 波／超過 3 位成員／有 L 各 FAIL 並寫明哪一條、改成 大" {
  local c
  for c in "waves:波次表有 2 波" "members:成員有 4 位" "tier:難度 L"; do
    level_brief 中; "break_${c%%:*}"
    run dk-brief-check; [ "$status" -eq 1 ]
    [[ "$output" == *"FAIL 級別: "*"${c#*:}"*"改成 大"* ]]; [[ "$output" == *"1 FAIL"* ]]
  done
}

@test "lanes AC1: 中（人指定）同樣三種情況只 WARN；大 不檢查" {
  local c
  for c in "waves:波次表有 2 波" "members:成員有 4 位" "tier:難度 L"; do
    level_brief "中（人指定）"; "break_${c%%:*}"
    run dk-brief-check; [ "$status" -eq 0 ]; [[ "$output" == *"WARN 級別: "*"${c#*:}"* ]]; refute_grep FAIL <<< "$output"
    level_brief 大; "break_${c%%:*}"
    run dk-brief-check; [ "$status" -eq 0 ]; refute_grep 級別 <<< "$output"
  done
}

@test "lanes AC1: 沒有級別行的舊 brief，2 波加 L 也照過、輸出不變" {
  fixture_brief "$d"; break_tier
  run dk-brief-check; [ "$status" -eq 0 ]; refute_grep -e 級別 -e '檢查' <<< "$output"
  fixture_brief "$d"; run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}

@test "lanes AC2: 缺 0 條檢查方法 → OK（含整句裡另外提到「檢查：」）" {
  level_brief 大; sed -i 's/^- \[ \] renderLogin.*$/- [x] 缺「檢查：」會擋（檢查：跑 16）/' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}

@test "lanes AC2: 缺 2 條 → 逐條點出第幾條" {
  level_brief 大
  sed -i 's/^\(- \[ \] POST.*\)（檢查：bats 綠）$/\1/' "$b"
  sed -i '/^- \[ \] renderLogin/a - [ ] 第三條（檢查：bats 綠）\n- [ ] 第四條' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]
  [[ "$output" == *"FAIL 驗收標準 第 1 條"* ]]; [[ "$output" == *"FAIL 驗收標準 第 4 條"* ]]; [[ "$output" == *"2 FAIL"* ]]
  refute_grep -e '第 2 條' -e '第 3 條' <<< "$output"
}

@test "lanes AC2: 「檢查：」後面是空白 → FAIL" {
  local tail
  for tail in "（檢查：）" "（檢查：  ）" "（檢查：　）" "檢查： " "要有「檢查：」（檢查：）"; do
    level_brief 大; sed -i "s/^\(- \[ \] POST.*\)（檢查：bats 綠）\$/\1$tail/" "$b"
    run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 驗收標準 第 1 條"* ]]; [[ "$output" == *"1 FAIL"* ]]
  done
}

@test "lanes AC2: 沒有級別行的舊 brief 不檢查" {
  fixture_brief "$d"   # AC 兩條都沒有檢查方法
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}

@test "lanes AC2: 範本的 AC 範例帶檢查方法，沒填就 FAIL" {
  local t="$DK_ROOT/templates/brief.md"
  grep -q '能用數字就用數字' "$t"; grep -q '^- \[ \] AC1.*（檢查：）' "$t"
  level_brief 大; sed -i 's/^- \[ \] POST.*$/'"$(grep '^- \[ \] AC1' "$t")"'/' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 驗收標準 第 1 條"* ]]
}

# --- subworker AC3(d) ------------------------------------------------------------------
@test "subworker: 子代理任務的 brief 有非 claude 的成員或審查欄 → 各印 WARN，仍 exit 0；多窗格任務不印" {
  sed -i 's/^kind: claude/kind: codex/' "$DK_ROOT/roles/backend.md"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ] || { echo "$output"; false; }
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "${#lines[@]}" -eq 2 ] || { echo "$output"; false; }
  [[ "${lines[0]}" == "WARN 波次表 1 backend: "*codex*"--kind claude"*"--workers panes"* ]]
  [[ "${lines[1]}" == "WARN 波次表 2: 審查欄"*codex*"--kinds claude"* ]]
}
@test "subworker: 審查欄是預設時看專案的 DK_REVIEW_KINDS" {
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"; sed -i 's/kinds: claude codex/預設/' "$b"
  run dk-brief-check; [ "$output" = OK ]
  echo 'DK_REVIEW_KINDS="claude agy"' >> "$DK_ROOT/settings.env"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$(grep -c '^WARN 波次表 [12]: 審查欄.*agy' <<< "$output")" -eq 2 ]
}
