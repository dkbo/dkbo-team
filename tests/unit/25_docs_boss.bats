load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# BOSS 層的文件斷言（AC11）。

has() { # FILE WORD…
  local f="$1" w; shift
  for w in "$@"; do
    grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; false; }
  done
}

section() { # FILE HEADING
  H="$2" awk '/^## /{s = (index($0, ENVIRON["H"]) == 1)} s' "$1"
}

in_section() { # TEXT WORD…
  local sec="$1" w; shift
  for w in "$@"; do
    [[ "$sec" == *"$w"* ]] || { echo "該段缺 $w"; false; }
  done
}

@test "boss AC11: boss 篇的 frontmatter，description 講得出叫它起來的說法" {
  f="$DK_ROOT/skills/boss/SKILL.md"
  [ -f "$f" ] || { echo "沒有 skills/boss/SKILL.md"; false; }
  grep -qx 'name: dkbo-boss' "$f" || { echo "name 不是 dkbo-boss"; false; }
  line=$(grep '^description: ' "$f")
  in_section "$line" '叫 BOSS 起來' '開 BOSS'
}

@test "boss AC11: boss 篇含收單、派工、答覆、放行、先回報、記事與界線" {
  has "$DK_ROOT/skills/boss/SKILL.md" 'dk-boss order' 'dk-boss add' 'dk-boss go' 'dk-boss answer' 'dk-boss grant' \
    '我當作是' '先回報' 'notes.md' '不得自己' 'drafts/' '原話' 'dk-boss status' 'dk-boss pending' 'dk-boss run'
}

@test "boss AC11: boss 篇講超出原話要另一句、被叫醒怎麼做、直接對 lead 說的不重做" {
  f="$DK_ROOT/skills/boss/SKILL.md"
  has "$f" '另' '推送' '刪除' '搬專案' '更新 dkbo' '建遠端' '叫醒' '原樣貼' '一次問完' 'process' '不重做' '手機'
}

@test "boss AC6: 題停住的名額：領導不見自動放掉，領導還活著照占" {
  line=$(grep -F -- '- 題停住' "$DK_ROOT/skills/boss/SKILL.md")
  in_section "$line" '領導不見' '自動放掉名額' '領導還活著' '只解除同產品' '結案、放棄或領導退出'
  row=$(grep -F '| BOSS 不再派工 |' "$DK_ROOT/README.md")
  in_section "$row" '領導不見' '自動放掉名額' '領導還活著' '只解除同產品' '結案、放棄或領導退出' 'herdr 查不到' '人自己起的'
}

@test "boss AC11: README 講沒有 flock 的機器不上鎖" {
  sec=$(section "$DK_ROOT/README.md" "## BOSS 層")
  in_section "$sec" 'flock' 'macOS' '不上鎖' '蓋掉'
}

@test "boss AC1、AC2: README 講 herdr 重啟後關掉那個 tab 再 start、看板來不及叫它自己跑 status" {
  sec=$(section "$DK_ROOT/README.md" "## BOSS 層")
  line=$(grep -F 'herdr 重啟' <<< "$sec")
  in_section "$line" '沒有' 'DK_BOSS' '關掉那個 tab 再 `dk-boss start`' '來不及' '自己跑 `dk-boss status`'
  sec=$(section "$DK_ROOT/README.md" "## 清對話自動恢復")
  in_section "$sec" 'BOSS' '自己跑 `dk-boss status`'
}

@test "boss AC11: boss 篇 ≤45 行" {
  [ "$(wc -l < "$DK_ROOT/skills/boss/SKILL.md")" -le 45 ]
}

@test "boss AC11: auto、plan、run 各說 BOSS 派來的題與佇列任務相同" {
  for s in auto plan run; do
    has "$DK_ROOT/skills/$s/SKILL.md" 'BOSS 派來的題與佇列任務相同'
  done
}

@test "boss AC11: LEADER、ENTRY、brain 提到 BOSS 是誰" {
  has "$DK_ROOT/LEADER.md" 'BOSS' '/dkbo-boss'
  has "$DK_ROOT/ENTRY.md" '開 BOSS' '/dkbo-boss' '.dkbo/skills/boss/SKILL.md'
  has "$DK_ROOT/skills/brain/SKILL.md" 'BOSS'
}

@test "boss AC11: .dkbo/README.md 有一節講 BOSS 層：指令、設定、從零到第一張單" {
  sec=$(section "$DK_ROOT/README.md" "## BOSS 層")
  [ -n "$sec" ] || { echo "沒有「BOSS 層」一節"; false; }
  in_section "$sec" '/dkbo-boss' 'dk-ws init' 'dk-ws add' 'dk-boss start' 'dk-boss enroll' 'BOSS_MAX' 'BOSS_RC' \
    'dk-boss stop' 'dk-boss resume' 'dk-boss status' 'dk-boss pending' 'dk-boss answer' 'dk-boss grant' 'dk-boss drop' \
    'dk-boss order' 'dk-boss add' 'dk-boss go' 'dk-boss next' 'dk-boss remove' 'dk-boss unenroll' 'dk-boss run' \
    'dk-boss upgrade' 'dkbo 原始碼倉' 'DK_GATE1_AUTO'
}

@test "boss AC11: 三份 README 的指令表有 dk-boss、有 skill 與步驟" {
  for f in "$DK_ROOT/README.md" "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    has "$f" 'dk-boss' 'enroll' 'BOSS_MAX' 'BOSS_RC' '/dkbo-boss' 'dk-ws init' 'dk-boss start'
  done
  for f in "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    grep -qE '^\| `dk-boss`' "$f" || { echo "$f 指令表缺 dk-boss 列"; false; }
    grep -qE '^\| `/dkbo-boss`' "$f" || { echo "$f skill 表缺 /dkbo-boss 列"; false; }
  done
}

@test "boss AC11: .dkbo/README.md 的安裝段算上 dkbo-boss" {
  f="$DK_ROOT/README.md"
  has "$f" '`dkbo-boss`、`dkbo-verify` 八個 symlink' '# 十六個 symlink'
}

@test "boss AC11: 本任務條目含升級提醒與尚未實跑" {
  txt=$(changes_text 2026-12-25-boss '升級（BOSS）') || { echo "讀不到本任務條目"; false; }
  in_section "$txt" '- 升級（BOSS）：' '尚未在真 herdr 上實跑' 'dk-boss' 'enroll'
}

@test "boss AC11: 小檔還在時格式合規，至多一條測試行" {
  f="$REPO_ROOT/changes/2026-12-25-boss.md"
  [ -f "$f" ] || skip "小檔已在出版時合成"
  bad=$(grep -vnE '^(- |  |$)' "$f" || true)
  [ -z "$bad" ] || { echo "格式不合: $bad"; false; }
  [ "$(grep -c '^- 測試：' "$f")" -le 1 ]
}
