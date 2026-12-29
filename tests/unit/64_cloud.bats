load ../helpers
# dk-cloud：送一件事到 Claude Code 雲端。remote 是本機 bare repo，claude 是假的（把參數記下來）。
setup() {
  setup_project; cd "$PROJECT"; BARE="$BATS_TEST_TMPDIR/r.git"; URL=https://github.com/acme/shop.git
  git init -q --bare "$BARE"; git config remote.origin.url "$URL"; git config "url.$BARE.insteadOf" "$URL"
  mkdir -p .claude/agents; ln -sfn ../../.dkbo/agents/dkbo-worker.md .claude/agents/dkbo-worker.md
  git add -A; git commit -q -m base; BR=$(git symbolic-ref --short HEAD); git push -q -u origin "$BR" 2>/dev/null
  mkdir "$BATS_TEST_TMPDIR/b"; export CL="$BATS_TEST_TMPDIR/claude.args"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$@" > "$CL"; exit "${CLAUDE_RC:-0}"\n' > "$BATS_TEST_TMPDIR/b/claude"; chmod +x "$BATS_TEST_TMPDIR/b/claude"
  PATH="$BATS_TEST_TMPDIR/b:$PATH"; export DK_CLOUD_TTY=1   # bats 沒有終端；不是終端的那條另測
}
teardown() { teardown_project; }
rc() { [ "$status" -eq "$1" ] || { echo "要 $1 得 $status：$output"; false; }; }
sent() { [ -f "$CL" ]; }

@test "送出：帶 --cloud、需求逐字、沒帶原話就不合併；範本的佔位都換掉" {
  run dk-cloud '修 a&b \1 "引號" {{BASE}}'; rc 0
  [ "$(head -1 "$CL")" = --cloud ]; grep -qxF '修 a&b \1 "引號" {{BASE}}' "$CL"
  grep -q '不含合併' "$CL"; grep -qF "對 $BR 開 PR" "$CL"; grep -q '.dkbo/ENTRY.md' "$CL"; refute_grep '{{NEED}}\|{{AUTH}}\|<!--' "$CL"
}
@test "--auto 逐字帶上原話、合併進收件分支；太短、換行、像參數的都不收" {
  echo 'DK_PR_BASE="beta"' >> "$DK_ROOT/settings.env"; git commit -qam s; git push -q 2>/dev/null
  run dk-cloud "做 X" --auto "全綠就合併 & 收工"; rc 0; grep -qF '「全綠就合併 & 收工」' "$CL"; grep -q '合併進 beta' "$CL"; rm "$CL"
  local w; for w in '' 好 $'全綠就\n合併' '--force'; do run dk-cloud "做 X" --auto "$w"; rc 2; done; refute sent
}
@test "雲端看不到的先擋：沒推的 commit、不是 GitHub、.dkbo 沒進版控；沒 commit 的只提醒" {
  git commit -q --allow-empty -m new; run dk-cloud x; rc 3; refute sent; git push -q 2>/dev/null
  echo z >> .dkbo/ENTRY.md; run dk-cloud x; rc 0; [[ "$output" == *"沒 commit 的改動"* ]]; rm "$CL"; git checkout -q .dkbo/ENTRY.md
  git config remote.origin.url https://gitlab.com/a/b.git; run dk-cloud x; rc 2; git config remote.origin.url "$URL"
  git rm -q --cached .dkbo/ENTRY.md; run dk-cloud x; rc 2; git reset -q; git checkout -q --detach; run dk-cloud x; rc 2; refute sent
}
@test "--dry-run 只印；--file 讀檔；沒需求、員工、多 repo → exit 2；claude 失敗 → exit 1" {
  printf '第一行\n第二行\n' > "$BATS_TEST_TMPDIR/n.md"; run dk-cloud --file "$BATS_TEST_TMPDIR/n.md" --dry-run; rc 0; [[ "$output" == *$'第一行\n第二行'* ]]; refute sent
  run dk-cloud; rc 2; run dk-cloud "  "; rc 2; DK_AGENT=x-qa run dk-cloud x; rc 2; run dk-cloud --file /nope; rc 2; refute sent
  CLAUDE_RC=1 run dk-cloud x; rc 1
  setup_multirepo; run dk-cloud x; rc 2; [[ "$output" == *Projects* ]]
}
@test "不是互動終端 → 不送、exit 4，印的指令照貼就送得出去；前置沒過的照原本的擋" {
  unset DK_CLOUD_TTY; local w="全綠就合併 it's ok \$HOME" line
  run dk-cloud $'第一行\n第二行 "x"' --auto "$w"; rc 4; refute sent; [[ "$output" == *"互動終端"* ]]
  line=$(grep '^cd ' <<< "$output"); run env DK_CLOUD_TTY=1 bash -c "$line"; rc 0
  grep -qxF '第二行 "x"' "$CL"; grep -qF "「$w」" "$CL"; rm "$CL"
  git commit -q --allow-empty -m new; run dk-cloud x; rc 3; refute sent
}
@test "員工定義檔沒進版控 → 警告但照送" {
  git rm -q --cached .claude/agents/dkbo-worker.md; git commit -q -m r; git push -q 2>/dev/null; run dk-cloud x; rc 0; [[ "$output" == *"dkbo-worker.md 沒進版控"* ]]
}
