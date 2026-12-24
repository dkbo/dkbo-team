load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# 自動取名與遠端控制的文件斷言（AC6）。

has() { # FILE WORD…
  local f="$1" w; shift
  for w in "$@"; do
    grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; false; }
  done
}

@test "titlerc AC6: .dkbo/README.md 有取名與 RC 一節" {
  f="$DK_ROOT/README.md"
  has "$f" 'dk-title' 'DK_PRODUCT' 'DK_RC' 'disableRemoteControl' 'Anthropic' '/rc'
  sec=$(awk '/^## /{s = (index($0, "## 取名與遠端控制") == 1)} s' "$f")
  for w in '<產品>・<任務>・<狀態>' '<產品>・<任務>' \
    '計畫中' '準備中' '波<N>審查' '收尾' '等你決定' '已完成' '已放棄' \
    '人改過就不覆蓋' 'dk-title set' 'dk-title auto' '/rename <產品>・<新名>' '`dk-title set` 或 `auto` 會重新接手' \
    '對話內容會存在 Anthropic 伺服器' 'DK_RC="0"' 'disableRemoteControl' 'claude.ai' \
    '非佇列' 'grid' 'agent start' '首段提示'; do
    [[ "$sec" == *"$w"* ]] || { echo "取名與 RC 段缺 $w"; false; }
  done
  # agent start 失敗：先看 pane、按過確認後離開 claude 再重跑，最後才是關 RC
  line=$(grep -F '  - `agent start` 失敗' "$f")
  for w in '先看那個 pane' '停在 RC 確認' '`/exit`' 'shell 提示字元' '`dk-leader <short> --run`' 'claude 還開著時不要重跑' '不支援 `--remote-control`' 'DK_RC'; do
    [[ "$line" == *"$w"* ]] || { echo "agent start 失敗那條缺 $w"; false; }
  done
}

@test "titlerc AC6: 兩份頂層 README 的指令表與設定表" {
  for f in "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    grep -qE '^\| `dk-title' "$f" || { echo "$f 指令表缺 dk-title"; false; }
    line=$(grep -E '^  settings\.env ' "$f")
    [[ "$line" == *'DK_PRODUCT'* && "$line" == *'DK_RC'* ]] || { echo "$f 設定清單缺新鍵"; false; }
    has "$f" 'Anthropic' 'disableRemoteControl' '`/rc`'
  done
}

@test "titlerc AC6: init 篇問產品名與 RC，講明會上傳，行數不超過原本加 2" {
  f="$DK_ROOT/skills/init/SKILL.md"
  has "$f" 'DK_PRODUCT' 'DK_RC' 'Anthropic' '/rc'
  [ "$(wc -l < "$f")" -le 22 ]
}

@test "titlerc AC6: run 篇不再寫 label 是 dk/<short>，仍 ≤60 行" {
  f="$DK_ROOT/skills/run/SKILL.md"
  refute_grep -F 'label 為 `dk/<short>`' "$f"
  has "$f" '<產品>・<任務>・<狀態>'
  [ "$(wc -l < "$f")" -le 60 ]
  [ "$(wc -l < "$DK_ROOT/LEADER.md")" -le 30 ]
}

@test "titlerc AC6: README 與 PROJECT.md 不再把任務 tab 的 label 寫成 dk/<short>" {
  refute_grep -F '開一個 label `dk/<short>`' "$DK_ROOT/README.md"
  refute_grep -F '開一個 label `dk/<short>`' "$REPO_ROOT/README.md"
  refute_grep -F 'a new tab labeled `dk/<short>`' "$REPO_ROOT/README.en.md"
  refute_grep -F '開 label `dk/<short>`' "$DK_ROOT/PROJECT.md"
  refute_grep -F '新 tab `plan/<短名>`' "$DK_ROOT/README.md"
}

@test "titlerc AC6: 本任務條目（小檔或出版後的版本節）含升級提醒" {
  txt=$(changes_text 2026-12-24-titlerc '升級（取名與 RC）') || { echo "讀不到本任務條目"; false; }
  for w in '- 升級（取名與 RC）：' 'DK_PRODUCT' 'DK_RC' '不補就不開 RC' 'Anthropic' '尚未實跑' 'plan/<短名>'; do
    [[ "$txt" == *"$w"* ]] || { echo "條目缺 $w"; false; }
  done
}

@test "titlerc AC6: 小檔還在時格式合規，恰有一條測試行" {
  f="$REPO_ROOT/changes/2026-12-24-titlerc.md"
  [ -f "$f" ] || skip "小檔已在出版時合成"
  bad=$(grep -vnE '^(- |  |$)' "$f" || true)
  [ -z "$bad" ] || { echo "格式不合: $bad"; false; }
  [ "$(grep -cE '^- 測試：\+[0-9]+（' "$f")" -eq 1 ]
  [ "$(grep -c '^- 測試：' "$f")" -eq 1 ]
}
