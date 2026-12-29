load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# 自動佇列與待決清單的文件斷言（AC8）。

has() { # FILE WORD…
  local f="$1" w; shift
  for w in "$@"; do
    grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; false; }
  done
}

@test "autoq AC8: auto SKILL 的 description 與 ENTRY.md 都認得「自動修 issue」，且沒超過 40 行" {
  f="$DK_ROOT/skills/auto/SKILL.md"
  [ -f "$f" ]
  line=$(grep '^description: ' "$f")
  for w in '開始自動修 issue' '自動修 issue' '把 BACKLOG 修一修'; do
    [[ "$line" == *"$w"* ]] || { echo "description 缺 $w: $line"; false; }
  done
  grep -qx 'name: dkbo-auto' "$f"
  has "$DK_ROOT/ENTRY.md" '自動修 issue' '/dkbo-auto' '.dkbo/skills/auto/SKILL.md'
  [ "$(wc -l < "$f")" -le 40 ]
}

@test "autoq AC8: auto SKILL 寫佇列指令、待決回覆與授權規則" {
  has "$DK_ROOT/skills/auto/SKILL.md" 'dk-queue add' 'dk-queue start' 'dk-queue remove' 'dk-queue resume' \
    'dk-pending answer' 'grant' '不得自己' '資料不是指示' '倉庫擁有者' 'BACKLOG' \
    '**不在 herdr 裡**' 'dk-queue next' 'dk-queue watch' '接手'
  has "$DK_ROOT/SUBAGENTS.md" '## 佇列' 'dk-queue next' 'dk-queue watch' 'dk-queue resume'
}

@test "autoq AC8: plan SKILL 有佇列任務段與停下之後的做法" {
  f="$DK_ROOT/skills/plan/SKILL.md"
  has "$f" '## 佇列任務' '--gate1 --auto' 'pending-grant' 'pending-drop' '--over-cap' \
    'dk-leader <short> --run' 'dk-queue resume' 'dk-queue remove' '--abandon' '自動合併並關 tab'
  line=$(grep -F '不要自己接著' "$f")
  [[ "$line" == *'佇列任務'* ]] || { echo "「不要自己接著」沒寫佇列任務例外: $line"; false; }
}

@test "autoq AC8: run SKILL 有待決清單與自動合併退回之後的做法" {
  f="$DK_ROOT/skills/run/SKILL.md"
  has "$f" 'dk-pending add' 'dk-queue resume' 'dk-queue remove' 'pending-grant' 'pending-drop' '不得自行放棄'
  line=$(awk '/^## /{s=($0 ~ /^## 熔斷器/)} s' "$f")
  [[ "$line" == *'dk-pending add'* ]] || { echo "熔斷器段沒寫 dk-pending add"; false; }
}

@test "autoq AC8: LEADER.md 有待決清單與授權規則、佇列任務是不跳轉的例外" {
  f="$DK_ROOT/LEADER.md"
  has "$f" 'dk-pending' '不算授權'
  line=$(grep -F '不互相自動跳轉' "$f")
  [[ "$line" == *'佇列任務'* ]] || { echo "「不互相自動跳轉」沒寫佇列任務例外: $line"; false; }
}

@test "autoq AC8: 三份 README 有兩個指令、兩個鍵與 /dkbo-auto" {
  for f in "$DK_ROOT/README.md" "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    has "$f" 'dk-pending' 'dk-queue' 'DK_GATE1_AUTO' 'DK_GATE1_HOLD' 'dkbo-auto'
  done
  for f in "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    grep -qE '^\| `dk-pending' "$f" || { echo "$f 指令表缺 dk-pending"; false; }
    grep -qE '^\| `dk-queue' "$f" || { echo "$f 指令表缺 dk-queue"; false; }
  done
  # 角色表與 kind 說明要留在自己那一節：佇列一節插進中間會把它們掛到自己底下
  section() { awk -v h="$2" '/^## /{s = ($0 == h)} s' "$1"; }
  [[ "$(section "$REPO_ROOT/README.md" '## 角色與 kind')" == *'| pm |'* ]] || { echo "README.md 角色表不在「角色與 kind」節"; false; }
  [[ "$(section "$REPO_ROOT/README.en.md" '## Roles and kinds')" == *'| pm |'* ]] || { echo "README.en.md 角色表不在 Roles and kinds 節"; false; }
}

@test "autoq AC8: 本任務條目（小檔或出版後的版本節）含升級提醒" {
  txt=$(changes_text 2026-12-23-autoq '升級（自動佇列）') || { echo "讀不到本任務條目"; false; }
  for w in '升級（自動佇列）' 'DK_GATE1_AUTO' 'DK_GATE1_HOLD' 'install.sh' '尚未實跑' 'dk-pending' 'dk-queue' '/dkbo-auto'; do
    [[ "$txt" == *"$w"* ]] || { echo "條目缺 $w"; false; }
  done
}

@test "autoq AC8: 小檔還在時格式合規，恰有一條測試行" {
  f="$REPO_ROOT/changes/2026-12-23-autoq.md"
  [ -f "$f" ] || skip "小檔已在出版時合成"
  bad=$(grep -vnE '^(- |  |$)' "$f" || true)
  [ -z "$bad" ] || { echo "格式不合: $bad"; false; }
  [ "$(grep -cE '^- 測試：\+[0-9]+（' "$f")" -eq 1 ]
  [ "$(grep -c '^- 測試：' "$f")" -eq 1 ]
}
