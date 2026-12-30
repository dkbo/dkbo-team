---
name: dkbo-add-role
description: 為 dkbo 團隊新增一個角色（例如 translator、designer）。問職責與交接，偵測可用 AI 工具讓人選，產出 roles/<name>.md 並登錄團隊表。
---
# dkbo add-role

一次問一題。

1. 問角色名（ascii 小寫，符合 `[a-z][a-z0-9_-]*`）、一句職責、交接對象（做完給誰驗、被誰用）。
2. 偵測可用工具：`bash -c '. .dkbo/lib/common.sh; . .dkbo/lib/kinds.sh; dk_kinds_available'`。
3. 讓人選 kind，預設推薦 claude。
4. 模型不用問：預設照 `settings.env` 的 `DK_PROFILE`。人說這個角色要固定用別的模型，才在 frontmatter 的 `kind:` 下面加 `tiers:`，`S`、`M`、`L` 各一行 `model/effort`（同一個值就好），可用的值看 `.dkbo/kinds/<kind>.sh` 的 `KIND_MODEL_EFFORTS`。
5. 把角色名、職責、kind 給人確認。
6. 寫 `.dkbo/roles/<name>.md`，frontmatter 依序：`name kind worktree group mcp`，正文三段：`## 職責`（3–5 行）、`## 完成定義`、`## 交接對象`。`worktree` 對不碰程式碼的角色設 false。`group` 填 `dev`（會改碼、要交報告）或 `review`（qa、reviewer 類，只驗不改）。
7. 在 `.dkbo/roles/README.md` 表尾加一行。
8. 用 `bash -c '. .dkbo/lib/common.sh; . .dkbo/lib/frontmatter.sh; . .dkbo/lib/kinds.sh; dk_settings; dk_kind_args <kind> "$(dk_kind_spec <kind> work M .dkbo/roles/<name>.md)"'` 驗證印得出旗標。
