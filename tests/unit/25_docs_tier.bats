load ../helpers
# 審查分級的文件斷言。
has() { local f="$1" w; shift; for w in "$@"; do grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; false; }; done; }

@test "tier 文件：run 篇寫照等級派、只能往上調、review-docs；行數上限守住" {
  f="$REPO_ROOT/.dkbo/skills/run/SKILL.md"
  has "$f" 'dk-tier N --raise heavy' '只能往上調' 'review-docs N' '`SKILL.md` 這類規範' 'heavy 兩位分工不同'
  [ "$(wc -l < "$f")" -le 60 ]; [ "$(wc -l < "$REPO_ROOT/.dkbo/LEADER.md")" -le 30 ]
}
@test "tier 文件：雜務放行只認人的原話；三份 README、init 與 reviewer 角色檔都提到" {
  has "$REPO_ROOT/.dkbo/skills/brain/SKILL.md" '--allow-risk "<人的原話>"' '改開任務'
  for f in README.md README.en.md .dkbo/README.md; do has "$REPO_ROOT/$f" 'dk-tier' '--allow-risk' 'DK_RISK_PATHS'; done
  has "$REPO_ROOT/.dkbo/README.md" 'review-docs' '未記錄' '樣本不足' 'tier-raise'
  has "$REPO_ROOT/.dkbo/skills/init/SKILL.md" 'DK_RISK_PATHS'; has "$REPO_ROOT/.dkbo/roles/reviewer.md" '你的分工'
}
@test "tier 文件：危險類別的清單只有 lib/tier.sh 一份，別的腳本不自己列" {
  run grep -lE 'mutex|alembic|rmtree' -r "$REPO_ROOT/.dkbo/bin" "$REPO_ROOT/.dkbo/lib" "$REPO_ROOT/.dkbo/hooks"
  [ "$output" = "$REPO_ROOT/.dkbo/lib/tier.sh" ]
}
