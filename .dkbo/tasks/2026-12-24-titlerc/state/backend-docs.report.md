# titlerc-backend-docs 報告（波 1）
## 做了什麼
- `.dkbo/README.md`：新增「取名與遠端控制」一節（標題格式、命名對象、狀態清單、更新時機、人改過不覆蓋、`dk-title`、RC 開給誰、上傳與怎麼關、`/rc` 首次確認、兩種失敗的處理）；交棒段與佇列段的舊 tab label 改掉；疑難排解加兩列。
- `README.md`、`README.en.md`：新增取名與 RC 短節、指令表 `dk-title`、設定清單加 `DK_PRODUCT`、`DK_RC`、`dk-watch` 列補 tab 更新、交棒步驟的 label 改掉。
- `skills/init/SKILL.md`：加 2e 問產品名與 RC（講明上傳）、鍵數十一 → 十三（20 → 21 行）。`skills/run/SKILL.md` 第 0 步、`.dkbo/PROJECT.md` 的 label 說法改掉（行數不變）。
- `changes/2026-12-24-titlerc.md`（含升級提醒；測試行 +45）、`tests/unit/25_docs_titlerc.bats`（7 條）。
- 收到 backend-title 的 [DONE] 後對實作核對，修正：`/rename` 後面是 `<產品>・<新名>`、`auto` 也會重新接手、會自動關 tab 的結案不做最後一次更新、開新波後離開「等你決定」；小檔補「RC 尚未實跑」與「升級當下佇列規劃中的 tab 不更新」。
- 修復輪（reviewer Minor 3 的 README 側）：`.dkbo/README.md` 的 `agent start` 失敗那條改成 backend-title 定稿的步驟（先看 pane → 按過確認 → `/exit` → 重跑 `--run`；CLI 已退出或不支援才改 `DK_RC="0"`）；`25_docs_titlerc` 第 1 條加對應斷言；小檔測試行改 +49（46_title 41、25_docs_titlerc 7、03_kinds 1）。
## 測試
### 紅
`tests/run.sh tests/unit/25_docs_titlerc.bats`（文件未改前）
`not ok 1 titlerc AC6: .dkbo/README.md 有取名與 RC 一節`（缺 dk-title）；第 1–6 條紅，第 7 條因小檔不存在 skip
核對後補斷言，同一條指令（文件未改前）：
`not ok 1 … 取名與 RC 段缺 /rename <產品>・<新名>`、`not ok 6 … 條目缺 尚未實跑`
（改完文件後第 1 條仍紅一次，是斷言字串少打 `dk-title` 前綴，改斷言後綠）
修復輪：`tests/run.sh tests/unit/25_docs_titlerc.bats`（README 未改前）
`not ok 1 …`：`agent start 失敗那條缺 先看那個 pane`
### 綠
`tests/run.sh tests/unit/25_docs_titlerc.bats`
`ok 1`–`ok 7`，rc=0
完整測試（含 backend-title 的實作與本人最後版本的文件）：`tests/run.sh`
`1..1363`，rc=0，1363 條 ok、0 not ok、0 skip（含 `37_shellcheck`）
修復輪（只跑文件測試，依指示不跑完整測試）：`tests/run.sh tests/unit/{25_docs_titlerc,25_docs_policy,25_docs_shipci,04_docs,33_repos,25_docs_parallel,25_docs_tierstats,25_docs_autoq}.bats`
`1..107`，rc=0，0 not ok
## 自我審查
- AC6 逐項都有對應文字；`25_docs_titlerc` 斷言涵蓋 AC6 點名的字串與行數上限。
- 文件描述的行為以 `lib/title.sh`、`bin/dk-title`、`dk-leader`、`dk-watch`、`dk-task-close` 的 diff 核對過，沒有另外實跑 `dk-title`。
- 小檔的 +49 是逐檔數 `@test`：46_title 41、25_docs_titlerc 7、03_kinds 1；上面 1363 條的完整測試是修復輪之前跑的，修復後的完整測試由 backend-title 跑。
## 疑慮
- 「停在 RC 確認會從 `agent start` 這個出口失敗」與「`/exit` 後重跑」只用假 herdr 走過（backend-title 報告），真機沒試。
- `/rename` 能不能改到手機上的 RC 標題沒驗過：process 的 ruling 說啟動時帶的名字優先，而 `dk-title` 印的是「要一起改，請打 /rename」。文件寫成「RC 標題不一定跟著換」；要不要改 `dk-title` 的句子請領導判。
- RC 與 `disableRemoteControl`、`/rc` 首次確認的說法照 request.md「領導查到的事實」寫，本人沒有實跑或另查官方文件。
- 結案 report.md 要寫的兩個出入：狀態只在 tab；升級的既有專案 RC 預設不開。
