load ../helpers
# 多 repo 任務的結案（wsrepo AC1–AC3）：逐 repo 接主分支、重測、一起合、中途失敗可續。
# 夾具：主 repo 叫 main（$PROJECT）、子 repo 是 api 與 shared。預設 main 與 api 有變更、shared 沒有。
setup() {
  setup_project; setup_multirepo
  git -C "$PROJECT" -c user.name=t -c user.email=t@t commit -q --allow-empty -m base
  d=$(fixture_task login 使用者登入); : > "$d/.panes"
  printf '| 2026-09-10 | 使用者登入 | task | running | — |\n' >> "$DK_ROOT/tasks/INDEX.md"
  WT="$PROJECT/.worktrees/login"; TL="$BATS_TEST_TMPDIR/tests.log"; : > "$TL"
  commit_in "$WT/main" f.txt main; commit_in "$WT/api" f.txt api
  cmd_for main ok; cmd_for api ok; cmd_for shared ok
  clean_process
}
teardown() { teardown_project; }

commit_in() { # DIR FILE CONTENT
  echo "$3" > "$1/$2"; git -C "$1" add "$2"
  git -C "$1" -c user.name=t -c user.email=t@t commit -q -m "$2"
}
root_of() { case "$1" in main) echo "$PROJECT";; api) echo "$REPO_API";; *) echo "$REPO_SHARED";; esac; }
tip() { git -C "$(root_of "$1")" rev-parse --short=7 dk/login; }
key_of() { if [ "$1" = main ]; then echo DK_TEST_CMD; else echo "DK_TEST_CMD_$1"; fi; }
# 測試指令：在 $TL 記一行 repo 名，然後 ok 或 fail。後寫的蓋前面的。
cmd_for() { # REPO ok|fail
  printf '#!/bin/sh\necho %s >> "%s"\n[ %s = ok ]\n' "$1" "$TL" "$2" > "$BATS_TEST_TMPDIR/$1.$2.sh"
  echo "$(key_of "$1")=\"sh $BATS_TEST_TMPDIR/$1.$2.sh\"" >> "$DK_ROOT/settings.env"
}
no_cmd() { echo "$(key_of "$1")=\"\"" >> "$DK_ROOT/settings.env"; }
ran() { sort "$TL" | tr '\n' ' '; }
# 乾乾淨淨跑完的單波任務：--auto 的十個條件都成立
clean_process() {
  printf 'DK_FINISH="merge"\n' >> "$d/.task.env"
  cat > "$d/process.md" <<P
2026-09-19T10:00 task-new login
2026-09-19T10:01 gate1 approved
2026-09-19T10:02 wave-open 1 repo main base abc1234
2026-09-19T10:02 wave-open 1 base abc1234 members backend
2026-09-19T10:30 review 1 verdict a: ok
2026-09-19T10:31 wave-close 1 tests main ok (x) api ok (x) shared skipped (no change) 1 agents closed
2026-09-19T10:31 commit $(tip main) wave 1 repo main
2026-09-19T10:31 commit $(tip api) wave 1 repo api
2026-09-19T10:32 review task skipped: 單波，波 1 審查即整枝評議
P
  printf '# r 結案\n結果：merged   分支：dk/login   波數：1\n摘要：（由 dk-task-close 填入，不要手填）\n## 完成\nx\n' > "$d/report.md"
}
wave2() { # REPO —— 修復波：在該 repo 補一個 commit 並記結波行
  commit_in "$WT/$1" fix.txt fix
  echo "2026-09-19T12:00 commit $(tip "$1") wave 2 repo $1" >> "$d/process.md"
}
syncs() { grep -cE "^[^ ]+ main-sync repo $1 [0-9a-f]{7,} [0-9a-f]{7,} [0-9a-f]{7,}\$" "$d/process.md" || true; }
tests_rows() { grep -cE "^[^ ]+ main-sync repo $1 tests $2 \(" "$d/process.md" || true; }
is_merged() { git -C "$(root_of "$1")" log --format=%s | grep -c '^task login: 使用者登入$' || true; }
none_merged() { [ "$(is_merged main)$(is_merged api)$(is_merged shared)" = 000 ]; [ -d "$WT/main" ]; [ -d "$WT/api" ]; }
auto_declined() { # REASON
  [ "$status" -eq 6 ]; [[ "$output" == *"auto-declined: "*"$1"* ]]; none_merged
  grep -qF "$1" <<< "$(sed -n 2p "$d/report.md")"
}
block_merge() { # REPO —— 預檢過、真合併炸：只擋合併那一筆 commit
  printf '#!/bin/sh\ngrep -q "^task login" "$1" && exit 1\nexit 0\n' > "$(root_of "$1")/.git/hooks/commit-msg"
  chmod +x "$(root_of "$1")/.git/hooks/commit-msg"
}

# ── AC1：接主分支與重測 ────────────────────────────────────────────────────────
@test "AC1: 只有 api 的主分支動了 → 只接 api，有變更的兩個 repo 都重測，沒變更的不測" {
  commit_in "$REPO_API" other.txt x
  run dk-task-close; [ "$status" -eq 0 ]
  [ "$(syncs api)" = 1 ]; [ "$(syncs main)" = 0 ]; [ "$(syncs shared)" = 0 ]
  [ "$(ran)" = "api main " ]
  [ "$(tests_rows api ok)" = 1 ]; [ "$(tests_rows main ok)" = 1 ]; [ "$(tests_rows shared ok)" = 0 ]
  [ -f "$REPO_API/f.txt" ]; [ -f "$REPO_API/other.txt" ]; [ -f "$PROJECT/f.txt" ]
  [ -f "$d/waves/main-sync.api.test.log" ]
}
@test "AC1: 沒變更的 repo 主分支動了、主 repo 只動任務記憶 → 都不接、不測" {
  commit_in "$REPO_SHARED" other.txt x
  mkdir -p "$DK_ROOT/tasks/x"; echo x > "$DK_ROOT/tasks/x/n.md"; git -C "$PROJECT" add "$DK_ROOT/tasks/x/n.md"
  git -C "$PROJECT" -c user.name=t -c user.email=t@t commit -q -m chore
  run dk-task-close; [ "$status" -eq 0 ]
  refute_grep -q ' main-sync' "$d/process.md"; [ -z "$(ran)" ]
}
@test "AC1: 測試的環境沒有 DK_*／HERDR_*，cwd 是該 repo 的 worktree，讀 stdin 不會吃掉後面的 repo" {
  echo "DK_TEST_CMD_api=\"cat; pwd > $BATS_TEST_TMPDIR/cwd; env > $BATS_TEST_TMPDIR/env\"" >> "$DK_ROOT/settings.env"
  commit_in "$REPO_API" other.txt x
  run dk-task-close; [ "$status" -eq 0 ]
  [ "$(cat "$BATS_TEST_TMPDIR/cwd")" = "$WT/api" ]
  refute_grep -qE '^(DK|HERDR)_' "$BATS_TEST_TMPDIR/env"
  [ "$(tests_rows main ok)" = 1 ]
}
@test "AC1: 一個接成功、一個衝突 → 都還原、exit 3、只寫 conflict 行、列出 repo 與檔" {
  commit_in "$REPO_API" other.txt x; commit_in "$PROJECT" f.txt clash
  a=$(tip api); m=$(tip main)
  run dk-task-close; [ "$status" -eq 3 ]; none_merged
  [[ "$output" == *"main: f.txt"* ]]
  grep -qE '^[^ ]+ main-sync repo main conflict: f.txt$' "$d/process.md"
  [ "$(syncs api)" = 0 ]; [ "$(syncs main)" = 0 ]
  [ "$(tip api)" = "$a" ]; [ "$(tip main)" = "$m" ]
  [ -z "$(git -C "$WT/api" status --porcelain)" ]; [ -z "$(git -C "$WT/main" status --porcelain)" ]
  [ -z "$(ran)" ]
}
@test "AC1: 衝突還原後由修復波解掉，重跑 --auto 能過" {
  commit_in "$REPO_API" other.txt x; commit_in "$PROJECT" f.txt clash
  run dk-task-close --auto; auto_declined '接主分支有衝突'; [[ "$output" == *"main"* ]]
  git -C "$WT/main" -c user.name=t -c user.email=t@t merge -q main >/dev/null 2>&1 || true
  commit_in "$WT/main" f.txt resolved
  echo "2026-09-19T12:00 commit $(tip main) wave 2 repo main" >> "$d/process.md"
  run dk-task-close --auto; [ "$status" -eq 0 ]
  [ "$(cat "$PROJECT/f.txt")" = resolved ]; [ "$(syncs api)" = 1 ]; [ "$(ran)" = "api main " ]
}
@test "AC1: 衝突後手動解完（沒有接入行）→ 每個有變更的 repo 補測，紅就 exit 7" {
  commit_in "$PROJECT" f.txt clash
  run dk-task-close; [ "$status" -eq 3 ]
  git -C "$WT/main" -c user.name=t -c user.email=t@t merge -q main >/dev/null 2>&1 || true
  commit_in "$WT/main" f.txt resolved; cmd_for api fail
  run dk-task-close --no-sync; [ "$status" -eq 7 ]; none_merged; [ "$(ran)" = "api main " ]
  cmd_for api ok
  run dk-task-close; [ "$status" -eq 0 ]; [ "$(cat "$PROJECT/f.txt")" = resolved ]
}
@test "AC1: 一個紅 → 其餘照跑完、exit 7、列出紅的 repo 與 log；不修就重跑擋下（--no-sync 也一樣）" {
  cmd_for api fail; commit_in "$PROJECT" other.txt x
  run dk-task-close; [ "$status" -eq 7 ]; none_merged
  [ "$(ran)" = "api main " ]; [ "$(tests_rows api failed)" = 1 ]; [ "$(tests_rows main ok)" = 1 ]
  [[ "$output" == *"api"*"waves/main-sync.api.test.log"* ]]
  [[ "$output" != *"waves/main-sync.main.test.log"* ]]
  cmd_for api ok
  run dk-task-close; [ "$status" -eq 7 ]; [[ "$output" == *"main-sync blocked"* ]]
  run dk-task-close --no-sync; [ "$status" -eq 7 ]; none_merged
  [ "$(ran)" = "api main " ]
}
@test "AC1: api 紅、修復波只改 main → 重跑時 api 有重測，仍紅 exit 7；綠了才合" {
  cmd_for api fail; commit_in "$PROJECT" other.txt x
  run dk-task-close; [ "$status" -eq 7 ]
  wave2 main; : > "$TL"
  run dk-task-close; [ "$status" -eq 7 ]; none_merged
  [[ "$output" != *"main-sync blocked"* ]]; [ "$(ran)" = "api main " ]
  run dk-task-close; [ "$status" -eq 7 ]; [[ "$output" == *"main-sync blocked"* ]]
  echo x > "$WT/main/fix2.txt"; git -C "$WT/main" add fix2.txt; git -C "$WT/main" -c user.name=t -c user.email=t@t commit -q -m w3
  echo "2026-09-19T13:00 commit $(tip main) wave 3 repo main" >> "$d/process.md"
  cmd_for api ok; : > "$TL"
  run dk-task-close; [ "$status" -eq 0 ]; [ "$(ran)" = "api main " ]
}
@test "AC1: 修復波後的重測只跑了一個就中斷 → 另一個舊的 ok 不算，下次補跑" {
  cmd_for api fail; commit_in "$PROJECT" other.txt x
  run dk-task-close; [ "$status" -eq 7 ]
  wave2 api; echo '2026-09-19T12:01 main-sync repo api tests ok (x)' >> "$d/process.md"
  cmd_for main fail; cmd_for api ok
  run dk-task-close; [ "$status" -eq 7 ]; none_merged; [[ "$output" != *"main-sync blocked"* ]]
}
@test "AC1: 第二個 repo 測試前中斷（只有一個 tests 行）→ 重跑會補測；--auto 綠了就合" {
  commit_in "$REPO_API" other.txt x
  a=$(tip api); m=$(git -C "$REPO_API" rev-parse --short main)
  git -C "$WT/api" -c user.name=t -c user.email=t@t merge -q --no-ff --no-edit main
  { echo "2026-09-19T11:00 main-sync repo api $a $m $(tip api)"
    echo '2026-09-19T11:01 main-sync repo api tests ok (x)'; } >> "$d/process.md"
  cp "$d/process.md" "$BATS_TEST_TMPDIR/p.md"; cmd_for main fail
  run dk-task-close; [ "$status" -eq 7 ]; none_merged; [ "$(tests_rows main failed)" = 1 ]
  [ "$(syncs api)" = 1 ]
  cp "$BATS_TEST_TMPDIR/p.md" "$d/process.md"; cmd_for main ok
  run dk-task-close --auto; [ "$status" -eq 0 ]; [ "$(tests_rows main ok)" = 1 ]
}
@test "AC1: 接好了、三 sha 行還沒寫就中斷 → 重跑補測；--auto 由 ⑩ 退回並點名" {
  commit_in "$REPO_API" other.txt x; cmd_for main fail
  git -C "$WT/api" -c user.name=t -c user.email=t@t merge -q --no-ff --no-edit main
  run dk-task-close --auto; auto_declined 'api: 最後一次結波之後還有 commit'
  run dk-task-close; [ "$status" -eq 7 ]; none_merged; [ "$(ran)" = "api main " ]
}
@test "AC1: --no-sync 不接；沒有測試指令的 repo 警告後照常合併" {
  commit_in "$REPO_API" other.txt x
  run dk-task-close --no-sync; [ "$status" -eq 0 ]
  grep -qE '^[^ ]+ main-sync skipped: --no-sync$' "$d/process.md"; [ "$(syncs api)" = 0 ]
}
@test "AC1: 不帶 --auto，api 沒有測試指令 → 記 skipped、警告、照常合併" {
  no_cmd api; commit_in "$REPO_API" other.txt x
  run dk-task-close; [ "$status" -eq 0 ]
  grep -qE '^[^ ]+ main-sync repo api tests skipped \(no DK_TEST_CMD_api\)$' "$d/process.md"
  [[ "$output" == *"DK_TEST_CMD_api"* ]]
}
@test "AC1: 測試期間某個 repo 的主分支又動 → --auto 退回並點名" {
  cat > "$BATS_TEST_TMPDIR/mv.sh" <<S
cd "$REPO_API" || exit 1
[ -f late.txt ] && exit 0
echo late > late.txt; git add late.txt; git -c user.name=t -c user.email=t@t commit -q -m late
S
  echo "DK_TEST_CMD_api=\"bash $BATS_TEST_TMPDIR/mv.sh\"" >> "$DK_ROOT/settings.env"
  commit_in "$PROJECT" other.txt x
  run dk-task-close --auto; auto_declined '合併結果沒被測過'; [[ "$output" == *"api"* ]]
}
@test "AC1: 查不出要不要接（結波 sha 不存在）→ exit 1、點名 repo、不合併" {
  sed -i "s/ commit $(tip api) / commit deadbee /" "$d/process.md"
  run dk-task-close; [ "$status" -eq 1 ]; none_merged
  [[ "$output" == *"api"* ]]; [[ "$output" == *"deadbee"* ]]
}
@test "前置: 子 repo 是 detached HEAD 或正在 merge → exit 1、點名、一個都不合、人的 merge 還在" {
  git -C "$REPO_API" checkout -q --detach
  run dk-task-close; [ "$status" -eq 1 ]; [[ "$output" == *"api"*"detached HEAD"* ]]; none_merged
  git -C "$REPO_API" checkout -q main; git -C "$REPO_API" checkout -q -b side
  commit_in "$REPO_API" s.txt s; git -C "$REPO_API" checkout -q main
  git -C "$REPO_API" merge -q --no-ff --no-commit side
  run dk-task-close; [ "$status" -eq 1 ]; [[ "$output" == *"api"*"merge"* ]]; none_merged
  git -C "$REPO_API" rev-parse -q --verify MERGE_HEAD >/dev/null
}

# ── AC2：--auto 的十個條件逐 repo 判 ─────────────────────────────────────────────
@test "AC2: 乾淨的多 repo 任務 --auto 直接合併，不接也不測" {
  run dk-task-close --auto; [ "$status" -eq 0 ]
  [ "$(is_merged main)$(is_merged api)$(is_merged shared)" = 110 ]
  refute_grep -q 'auto-declined' "$d/process.md"; [ -z "$(ran)" ]
}
@test "AC2 ⑥: 有變更的 repo 沒有自己的測試指令 → 退回點名（主 repo 也一樣）；沒變更的不要求" {
  no_cmd shared; no_cmd api
  run dk-task-close --auto; auto_declined 'api: 沒有測試'; [[ "$output" != *"shared"* ]]
  cmd_for api ok; no_cmd main
  run dk-task-close --auto; auto_declined 'main: 沒有測試'; [[ "$output" != *"api"* ]]
  cmd_for main ok
  run dk-task-close --auto; [ "$status" -eq 0 ]
}
@test "AC2 ⑥: 結波時 api 沒有測試指令、紅過、強制關波 → 退回點名" {
  cp "$d/process.md" "$BATS_TEST_TMPDIR/p.md"
  sed -i 's/ api ok (x)/ api skipped (no DK_TEST_CMD_api)/' "$d/process.md"
  run dk-task-close --auto; auto_declined 'api: 波 1 測試紅過或沒有測試'
  cp "$BATS_TEST_TMPDIR/p.md" "$d/process.md"; echo '2026-09-19T10:20 wave-close 1 tests failed (api: x)' >> "$d/process.md"
  run dk-task-close --auto; auto_declined 'api: 波 1 測試紅過或沒有測試'
  cp "$BATS_TEST_TMPDIR/p.md" "$d/process.md"; sed -i 's/ main ok (x)/ main failed (x, forced)/' "$d/process.md"
  run dk-task-close --auto; auto_declined 'main: 波 1 測試紅過或沒有測試'
}
@test "AC2 ⑧: 接入後 api 紅 → exit 6；修好也算紅過" {
  cmd_for api fail; commit_in "$PROJECT" other.txt x
  run dk-task-close --auto; auto_declined '接主分支後測試紅'; [[ "$output" == *"api"* ]]
  wave2 api; cmd_for api ok
  run dk-task-close --auto; auto_declined 'api: 接主分支後測試紅過'
}
@test "AC2 ⑩: 結波後手動 commit、或沒 commit 過的 repo 離開 base → 退回點名" {
  cp "$d/process.md" "$BATS_TEST_TMPDIR/p.md"
  commit_in "$WT/shared" g.txt g
  run dk-task-close --auto; auto_declined 'shared: 最後一次結波之後還有 commit'
  [[ "$output" != *"api: 最後"* ]]
  cp "$BATS_TEST_TMPDIR/p.md" "$d/process.md"; commit_in "$WT/api" g.txt g
  run dk-task-close --auto; auto_declined 'api: 最後一次結波之後還有 commit'
}
@test "AC2 ⑨: 一個條件不成立又有衝突 → 不接、兩個原因都列、點名衝突的 repo" {
  commit_in "$REPO_API" f.txt clash; a=$(tip api)
  echo '2026-09-19T10:40 review 1 verdict a: important 2' >> "$d/process.md"
  run dk-task-close --auto; auto_declined '波 1 的審查不是全 ok'
  [[ "$output" == *"合併有衝突"*"api"* ]]; [ "$(tip api)" = "$a" ]
  refute_grep -q ' main-sync' "$d/process.md"
}

# ── AC3：一起合、失敗就停、重跑接著合 ─────────────────────────────────────────────
@test "AC3: 子 repo 先、主 repo 最後；sha 是主 repo 的，輸出與 report 列出每個 repo 的合併 sha" {
  commit_in "$WT/shared" f.txt shared; block_merge main
  run dk-task-close; [ "$status" -eq 4 ]
  [ "$(is_merged main)$(is_merged api)$(is_merged shared)" = 011 ]
  rm "$PROJECT/.git/hooks/commit-msg"
  run dk-task-close; [ "$status" -eq 0 ]
  as=$(git -C "$REPO_API" rev-parse --short HEAD); ss=$(git -C "$REPO_SHARED" rev-parse --short HEAD)
  ms=$(git -C "$PROJECT" log --format='%h %s' | awk '/ task login: /{print $1; exit}')
  grep -q " task-close merged $ms\$" "$d/process.md"; grep -q "merged $ms" "$DK_ROOT/tasks/INDEX.md"
  [[ "$output" == *"合併：api $as・shared $ss・main $ms"* ]]
  grep -q "^結果：merged $ms " <<< "$(sed -n 2p "$d/report.md")"; grep -q '^摘要：merged ' <<< "$(sed -n 3p "$d/report.md")"
  grep -qxF "合併：api $as・shared $ss・main $ms" <<< "$(sed -n 4p "$d/report.md")"
}
@test "AC3: 主 repo 沒變更 → sha 是它當時的 HEAD，不多一個合併 commit" {
  git -C "$WT/main" reset -q --keep "$(dk_base main)"; sed -i '/ repo main$/d' "$d/process.md"
  run dk-task-close --auto; [ "$status" -eq 0 ]
  [ "$(is_merged main)$(is_merged api)" = 01 ]
  s=$(sed -n 's/^[^ ]* task-close merged //p' "$d/process.md")
  git -C "$PROJECT" merge-base --is-ancestor "$s" HEAD
  grep -q '^合併：api [0-9a-f]*・shared 沒有變更・main 沒有變更$' "$d/report.md"
}
dk_base() { awk -v n="$1" '$1==n{print $4}' "$d/.repos"; }
@test "AC3: 中途失敗 → exit 4，列出已合（含 sha）、失敗、還沒碰的；重跑接著合完、已合的不重合" {
  commit_in "$WT/shared" f.txt shared; echo "2026-09-19T10:31 commit $(tip shared) wave 1 repo shared" >> "$d/process.md"
  commit_in "$REPO_API" other.txt x; block_merge shared
  run dk-task-close --auto; [ "$status" -eq 4 ]
  as=$(git -C "$REPO_API" rev-parse --short HEAD)
  [[ "$output" == *"merged: api $as"* ]]; [[ "$output" == *"failed: shared"* ]]; [[ "$output" == *"not attempted: main"* ]]
  grep -qE '^[^ ]+ task-close merge-failed merged: api failed: shared not-attempted: main$' "$d/process.md"
  for n in main api shared; do [ -d "$WT/$n" ]; git -C "$(root_of $n)" rev-parse -q --verify dk/login >/dev/null; done
  # 還沒排除就重跑：先前合的照樣列在已合那一欄
  run dk-task-close --auto; [ "$status" -eq 4 ]; [[ "$output" == *"merged: api $as"* ]]
  rm "$REPO_SHARED/.git/hooks/commit-msg"; commit_in "$REPO_API" later.txt x; : > "$TL"
  run dk-task-close --auto; [ "$status" -eq 0 ]
  [ "$(is_merged main)$(is_merged api)$(is_merged shared)" = 111 ]; [ "$(syncs api)" = 1 ]
  [[ "$output" == *"合併：api $as・"* ]]
  [ ! -d "$WT/api" ]; grep -q '| done | merged ' "$DK_ROOT/tasks/INDEX.md"
}
@test "AC3: 部分已合之後另一個 repo 接主分支衝突 → 訊息講明先前已合的，不說一個都沒合" {
  block_merge main
  run dk-task-close; [ "$status" -eq 4 ]
  rm "$PROJECT/.git/hooks/commit-msg"; commit_in "$PROJECT" f.txt clash
  run dk-task-close; [ "$status" -eq 3 ]
  [[ "$output" == *"先前已合"*"api"* ]]; [[ "$output" != *"一個 repo 都沒有合併"* ]]
}
@test "AC3: 主樹有會被覆蓋的本地變更 → exit 5、點名、一個都不合" {
  echo local > "$PROJECT/f.txt"
  run dk-task-close; [ "$status" -eq 5 ]; [[ "$output" == *"main"* ]]; none_merged
}

# ── 波 1 審查後補（reviewer-a Minor 1、7）──────────────────────────────────────────
# 接入衝突後由修復波在 main 解掉並結波；api 不用接，也沒被那一波改到。
conflict_then_fixed() {
  commit_in "$PROJECT" f.txt clash
  run dk-task-close; [ "$status" -eq 3 ]; [ -z "$(ran)" ]
  git -C "$WT/main" -c user.name=t -c user.email=t@t merge -q main >/dev/null 2>&1 || true
  commit_in "$WT/main" f.txt resolved
  echo "2026-09-19T12:00 commit $(tip main) wave 2 repo main" >> "$d/process.md"
}
@test "審後 Minor 1: 接入衝突由修復波解掉、這次不用再接 → 有變更的 repo 全部重測，api 紅就 exit 7" {
  conflict_then_fixed; cmd_for api fail
  run dk-task-close; [ "$status" -eq 7 ]; none_merged; [ "$(ran)" = "api main " ]
  [ "$(syncs main)" = 0 ]; [ "$(tests_rows api failed)" = 1 ]
}
@test "審後 Minor 1: 同上，重測全綠 --auto 才合；測過之後再重跑不重測" {
  conflict_then_fixed; block_merge api
  run dk-task-close --auto; [ "$status" -eq 4 ]; [ "$(ran)" = "api main " ]
  rm "$REPO_API/.git/hooks/commit-msg"
  run dk-task-close --auto; [ "$status" -eq 0 ]; [ "$(ran)" = "api main " ]
  [ "$(is_merged main)$(is_merged api)" = 11 ]
}
@test "審後 Minor 7: 有 repo 還原失敗 → 不說都已還原，點名該 repo 與要退回的 sha" {
  commit_in "$REPO_API" other.txt x; commit_in "$PROJECT" f.txt clash; a=$(tip api)
  real=$(command -v git); mkdir -p "$BATS_TEST_TMPDIR/gitbin"
  printf '#!/usr/bin/env bash\ncase " $* " in *" reset -q --keep "*) exit 128;; esac\nexec "%s" "$@"\n' "$real" > "$BATS_TEST_TMPDIR/gitbin/git"
  chmod +x "$BATS_TEST_TMPDIR/gitbin/git"
  PATH="$BATS_TEST_TMPDIR/gitbin:$PATH" run dk-task-close; [ "$status" -eq 3 ]; none_merged
  [[ "$output" != *"都已還原"* ]]; [[ "$output" == *"沒能還原"*"api"*"$a"* ]]
  [ "$(syncs api)" = 0 ]
}
@test "審後 --no-sync: 衝突未解時 --no-sync 留下的 tests ok 不算數，修復波結波後全部重測" {
  commit_in "$PROJECT" f.txt clash
  run dk-task-close; [ "$status" -eq 3 ]
  run dk-task-close --no-sync; [ "$status" -eq 3 ]; none_merged; [ "$(ran)" = "api main " ]
  git -C "$WT/main" -c user.name=t -c user.email=t@t merge -q main >/dev/null 2>&1 || true
  commit_in "$WT/main" f.txt resolved
  echo "2026-09-19T12:00 commit $(tip main) wave 2 repo main" >> "$d/process.md"
  cmd_for api fail; : > "$TL"
  run dk-task-close; [ "$status" -eq 7 ]; none_merged; [ "$(ran)" = "api main " ]
  cmd_for api ok; : > "$TL"
  echo "2026-09-19T13:00 commit $(tip main) wave 3 repo main" >> "$d/process.md"
  run dk-task-close; [ "$status" -eq 0 ]; [ "$(ran)" = "api main " ]
}

# ── AC12：用真的 dk-ws 建出產品，任務從開工一路跑到 dk-task-close --auto ────────────
# 上面的 setup 夾具在這裡只當「發佈來源」（$PROJECT/.dkbo）；之後整個換到產品裡跑產品自己的腳本。
product_setup() { # 建 shop：web 用 clone（bare 倉）、api 用搬的；開任務 cart 到第 1 波結波完
  local t; t=$(cd "$BATS_TEST_TMPDIR" && pwd -P)
  export DK_WS="$t/ws" GIT_CONFIG_GLOBAL="$t/gitconfig" GIT_CONFIG_NOSYSTEM=1
  git config --global user.name t; git config --global user.email t@t; git config --global init.defaultBranch main
  P="$DK_WS/shop"
  jq -n --arg c "$t/elsewhere" '{id: "x", result: {agents: [{agent: "claude", name: "someone", agent_status: "idle", pane_id: "wB:p9", cwd: $c}]}}' \
    > "$HERDR_STUB_RESPONSES/agent_list.json"
  local n
  for n in web api; do
    git init -q "$t/src/$n"; echo "$n" > "$t/src/$n/base.txt"
    git -C "$t/src/$n" add -A; git -C "$t/src/$n" commit -q -m base
  done
  git clone -q --bare "$t/src/web" "$t/web.git"
  "$DK_ROOT/bin/dk-ws" init shop >/dev/null
  "$DK_ROOT/bin/dk-ws" add shop "$t/web.git" --name web >/dev/null
  "$DK_ROOT/bin/dk-ws" add shop "$t/src/api" --move "把 api 搬進 shop" >/dev/null

  local v
  for v in ${!DK_@}; do case "$v" in DK_WS|DK_ACCOUNT_DIR|DK_NO_WATCH) ;; *) unset "$v";; esac; done
  export DK_ROOT="$P/.dkbo" PATH="$P/.dkbo/bin:$PATH"
  cd "$P"
  # 測試指令：記一行 repo 名；併進 main 的東西和任務的東西湊在一起才會紅
  RAN="$t/ran.log"; : > "$RAN"
  for n in web api; do
    echo "DK_TEST_CMD_$n=\"echo $n >> $RAN; [ ! -f broken.txt ] || [ ! -f feature.txt ]\"" >> "$DK_ROOT/settings.env"
  done
  git -C "$P" commit -q -m '測試指令' -- .dkbo/settings.env
  "$DK_ROOT/bin/dk-ws" check shop >/dev/null   # 建完、補完鍵就該沒有問題

  dk-task-new cart "購物車" >/dev/null
  d="$DK_ROOT/tasks/$(date +%F)-cart"
  sed -i 's/^結案方式：等人/結案方式：自動合併/
    s#^| （範例）backend | src/api.*#| backend | web:**, api:** | | |#
    s#^| （範例）1 |.*#| 1 | 實作 | backend | 購物車 | M | 測試過 | 預設 |#
    /^| （範例）login API/d' "$d/brief.md"
  dk-process "brief-review skipped: 端到端測試"
  dk-task-new cart --gate1 >/dev/null
  dk-leader cart --run >/dev/null
  export HERDR_PANE_ID=wB:p10   # 之後換成執行領導：它住在任務 tab 的根 pane
  W="$P/.worktrees/cart"
  dk-wave-open 1 >/dev/null
  dk-spawn backend >/dev/null

  echo cart > "$W/web/feature.txt"; echo cart > "$W/api/feature.txt"
  printf 'status: done\nwave: 1\ntouched:\n  - web:feature.txt\n  - api:feature.txt\nreport: state/backend.report.md\n' > "$d/state/backend.md"
  printf '## 做了什麼\nx\n## 測試\n### 紅\n不適用: 端到端夾具\n### 綠\n不適用: 端到端夾具\n' > "$d/state/backend.report.md"
  dk-process "review 1 verdict a: ok"
  dk-wave-close >/dev/null
  dk-process "review task skipped: 單波，波 1 審查即整枝評議"
  printf '# 購物車 結案\n結果：merged   分支：dk/cart   波數：1\n摘要：\n' > "$d/report.md"
  : > "$RAN"
}
advance_main() { # REPO FILE — 開工後主分支另有人改了程式
  echo other > "$P/$1/$2"; git -C "$P/$1" add "$2"; git -C "$P/$1" commit -q -m "other $2"
}
task_merged() { git -C "$P/$1" log --format=%s main | grep -c '^task cart: 購物車$' || true; }

@test "AC12: dk-ws 建的產品，同時改 web 與 api 的任務：api 主分支有新變動 → 接入、兩個都重測、--auto 合併" {
  product_setup
  advance_main api later.txt
  run dk-task-close --auto; [ "$status" -eq 0 ] || { echo "$output"; return 1; }
  grep -qE '^[^ ]+ main-sync repo api [0-9a-f]+ [0-9a-f]+ [0-9a-f]+$' "$d/process.md"
  refute_grep -qE ' main-sync repo web [0-9a-f]+ ' "$d/process.md"
  [ "$(sort "$RAN" | tr '\n' ' ')" = "api web " ]
  [ "$(task_merged web)$(task_merged api)" = 11 ]
  for f in web/feature.txt api/feature.txt api/later.txt; do [ -f "$P/$f" ]; done
  [ ! -d "$P/.worktrees/cart/web" ]; [ ! -d "$P/.worktrees/cart/api" ]
  w=$(git -C "$P/web" rev-parse --short HEAD); a=$(git -C "$P/api" rev-parse --short HEAD)
  [[ "$output" == *"合併：web $w・api $a・hub 沒有變更"* ]]
  grep -q '| done | merged ' "$DK_ROOT/tasks/INDEX.md"
  "$DK_ROOT/bin/dk-ws" check shop
}
@test "AC12: dk-ws 建的產品，web 接入後測試紅 → --auto 退回，兩個 repo 的主分支都沒動" {
  product_setup
  advance_main web broken.txt; advance_main api later.txt
  w=$(git -C "$P/web" rev-parse HEAD); a=$(git -C "$P/api" rev-parse HEAD)
  run dk-task-close --auto; [ "$status" -eq 6 ] || { echo "$output"; return 1; }
  [[ "$output" == *"auto-declined: "*"接主分支後測試紅"*"web"* ]]
  [ "$(sort "$RAN" | tr '\n' ' ')" = "api web " ]
  [ "$(git -C "$P/web" rev-parse HEAD)" = "$w" ]; [ "$(git -C "$P/api" rev-parse HEAD)" = "$a" ]
  [ -d "$P/.worktrees/cart/web" ]; [ -d "$P/.worktrees/cart/api" ]
}
