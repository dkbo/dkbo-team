# 團隊表
| 角色 | kind | 一句職責 |
|---|---|---|
| pm | claude | 需求釐成驗收標準，不寫碼 |
| frontend | claude | 介面實作 |
| backend | claude | API、資料層 |
| qa | claude | 依驗收標準驗證、送 BUG，自己不修 |
| it | claude | 環境、依賴、CI、合併衝突修復 |
| reviewer | claude | 實作波審查與結案評議，只出意見不改碼 |

模型照 `settings.env` 的 `DK_PROFILE`，不分工作難易：

| 配法 | 領導與規劃 | 做事 | 審查（計畫、程式、總審） |
|---|---|---|---|
| `efficient` 效率版（預設） | opus/medium | sonnet/medium | opus/medium |
| `economy` 經濟版 | sonnet/medium | sonnet/medium | sonnet/medium |

某個角色要固定用別的模型，在它的 frontmatter 加 `tiers:`（`S`、`M`、`L` 各一行 `model/effort`，沒指定 `--tier` 時做事用 M、審查用 L），寫了就蓋過配法。
