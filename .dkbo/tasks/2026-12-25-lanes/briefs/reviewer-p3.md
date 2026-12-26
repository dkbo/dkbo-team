# 流程分級與精簡審查 — 計畫審查第 5 輪（複看切片）
這是計畫審查的**第 5 輪**。前幾輪的 reviewer 提了必改，領導已依那些意見改過 brief，
現在請你再審一次。你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（順序是刻意的）
1. **整份 request 與 brief 從頭讀**，不只看改過的段落，也不只核對上一輪的清單（你是替補的話是前一位的）——
   修一處常在別處引出新問題，只看 diff 的人抓不到
   - 需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-25-lanes/request.md
   - brief /home/user/dkbo-team/.dkbo/tasks/2026-12-25-lanes/brief.md
2. 照下面的格式把前四段寫完，**寫完之後**才讀前幾輪的報告，逐條核對每條必改的修法
   有沒有在別處引出新問題（新問題照樣算進必改）：
   - /home/user/dkbo-team/.dkbo/tasks/2026-12-25-lanes/state/reviewer-p1.report.md
   - /home/user/dkbo-team/.dkbo/tasks/2026-12-25-lanes/state/reviewer-p1.r2.report.md
   - /home/user/dkbo-team/.dkbo/tasks/2026-12-25-lanes/state/reviewer-p2.r3.report.md
   - /home/user/dkbo-team/.dkbo/tasks/2026-12-25-lanes/state/reviewer-p2.r4.report.md

## 全域約束（全文）
bash 3.2+，不得使用 bash 4 語法；不新增依賴；shellcheck 零警告（這台沒裝，由 GitHub CI 判，report 寫明沒在本機跑）
危險類別只有 `.dkbo/lib/tier.sh` 與 `DK_RISK_PATHS` 一份（`25_docs_tier.bats` 守）：規則文字與腳本都只引用，不另列一份類別清單；不改 `lib/tier.sh`、`dk-tier`、`dk-chore-close`
沒有 `級別：` 行的 brief 與既有任務紀錄：所有腳本的輸出、退出碼、process 行不變；既有測試不刪、不放寬、不改斷言（例外：斷言的是本任務改掉的規則文字時，由該檔擁有者改，report 逐條列出舊斷言與新斷言）
`dk-task-new --gate1 --auto` 與 `dk-task-close --auto` 的放行條件一條都不變鬆：佇列與 BOSS 派的題不論級別、不論 `--gate1` 有沒有帶 `--auto`，仍要最後一個有效輪必改為 0（人授權的 `--over-cap` 照舊）
grill 只參考概念，文字自己寫，不複製、不安裝 Matt Pocock 的 skill
行數上限照舊：`LEADER.md` ≤30、plan 篇 ≤25、brain 篇 ≤40、run 篇 ≤60；規則越短越好，能刪就刪
文案是繁體中文；本倉是 public，不寫下游專案名
不改 `.dkbo/VERSION`、`CHANGELOG.md`、`tests/helpers.bash`、`tests/stub/`；條目寫進 `changes/2026-12-25-lanes.md`（格式見 `changes/README.md`）；成員與執行領導不推任何東西；結案合回 `claude/lanes-run`，推送與開 PR 到 `beta` 由協助使用者的 session 用 `gh api` 做，不用 `dk-ship`（`pr` 會被 `DK_PR_BASE` 擋下，`deliver` 在這台沒驗證過）
例外：本任務的成員可以修改 `.dkbo/` 底下劃給自己的檔（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用）
測試：過程只跑自己的相關檔；交件前跑一次「測試閘」那條指令，不在這台跑整套（原因見 request.md 的環境事實）
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-25-lanes/state/reviewer-p3.r5.report.md，格式固定
（以這裡的路徑為準，每一輪各寫一份、不覆寫上一輪的）
## 需求覆蓋
（逐條對照 request：人要的每一件事，brief 有沒有對應的驗收標準？
  漏的列出來，指明 request 的哪一段沒有被接住）
## 驗收標準可驗證性
（逐條 AC：能不能明確判定過或不過？不能的指出來，並給一個可驗證的改寫）
## 檔案所有權
（成員之間有無重疊或遺漏？有沒有哪條 AC 要動的檔沒有任何人擁有？獨佔資源欄有無漏）
## 波次切法
（順序合理嗎？同一波裡有沒有人其實要等另一個人的產出？共用契約有沒有指定擁有者）
## Minor
（其餘建議）
## 結論
一行，只能是 `可以開工` 或 `要改 N 處`（N = 前四段裡你認為**必須**改的條數）

## 開始與完成
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 /home/user/dkbo-team/.dkbo/tasks/2026-12-25-lanes/state/reviewer-p3.r5.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r5: <可以開工|要改 N 處>，見 report"
