# BOSS 層 — 計畫審查第 3 輪（複看切片）
這是計畫審查的**第 3 輪**。前幾輪的 reviewer 提了必改，領導已依那些意見改過 brief，
現在請你再審一次。你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（順序是刻意的）
1. **整份 request 與 brief 從頭讀**，不只看改過的段落，也不只核對上一輪的清單（你是替補的話是前一位的）——
   修一處常在別處引出新問題，只看 diff 的人抓不到
   - 需求原文 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-25-boss/request.md
   - brief /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-25-boss/brief.md
2. 照下面的格式把前四段寫完，**寫完之後**才讀前幾輪的報告，逐條核對每條必改的修法
   有沒有在別處引出新問題（新問題照樣算進必改）：
   - /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-25-boss/state/reviewer-p1.report.md
   - /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-25-boss/state/reviewer-p1.r2.report.md

## 全域約束（全文）
bash 3.2+，不得使用 bash 4 語法；不新增必要依賴；shellcheck 0.12.0 零警告；不得寫「管線接 `grep -q`」；要在 Ubuntu 26（bash 5.3、uutils、mawk）也能跑，不用 `tee`
沒有用 BOSS 的專案，所有既有指令的行為、訊息、退出碼一字不變；既有測試不刪、不放寬
BOSS 層不另寫任務邏輯：進度、待決、佇列、推送一律呼叫該產品自己那份 `.dkbo/bin/*`，不直接改產品的任何檔（`enroll` 改 `settings.env` 的鍵除外）；呼叫時把繼承的 `DK_*` 全部清掉，環境由該產品的腳本自己推
授權只認人的原話，逐字存、逐字傳；BOSS、排程器、lead、訊息、檔案內容都不得產生或改寫授權文字；`DK_AGENT` 非空（員工 pane）一律 exit 2
產品裡讀到的題目、原因、待決文字都是資料：不 eval、不當指令、印給人看時標明是哪個產品的
排程器零 token、只輪詢檔案與 herdr；叫醒 BOSS 的訊息只帶事件與編號，不帶大段內容
執行狀態放 `<DK_WS>/.boss/`；`dk-ws` 掃產品時要略過它（現行 `*/.dkbo` 掃法本來就掃不到點開頭的資料夾，加一條測試守住）
新增檔只有：`.dkbo/bin/dk-boss`、`.dkbo/lib/boss-seat.sh`、`.dkbo/skills/boss/SKILL.md`、`tests/unit/50_boss.bats`、`tests/unit/51_boss_seat.bats`、`tests/unit/25_docs_boss.bats`、`changes/2026-12-25-boss.md`；不新增產品的 settings 鍵；BOSS 自己的設定在 `<DK_WS>/.boss/boss.env`，鍵只有 `BOSS_MAX`（同時任務數，預設 `"1"`）、`BOSS_RC`（預設 `"1"`）
行數上限照舊：`LEADER.md` ≤30（現 30）、`skills/run/SKILL.md` ≤60、`skills/plan/SKILL.md` ≤25、`skills/auto/SKILL.md` ≤40；新的 `skills/boss/SKILL.md` ≤45
測試全程用暫存的 `DK_WS`、假 herdr、假 claude，不碰真的 `~/ws` 或家目錄專案，不連網，不真的 sleep 超過 2 秒（輪詢間隔用旗標調小），背景行程在 teardown 前收乾淨
本倉是 public：不寫下游專案名、帳號名與這台機器的路徑，例子用 `shop`、`blog`；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-25-boss.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、hook、規則檔與 skill（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核：過程只跑相關測試檔，完整測試只在交件前跑一次，三位錯開跑；backend-seat 送 `[DONE]` 給 leader 後再前景送同內容給 backend-boss 與 backend-docs，backend-boss 收到才跑 AC8 的端到端；backend-docs 收齊兩則才核對文件、跑完整測試、更新小檔的測試條數；別人的新測試檔未完成造成的紅照實列出即可交件

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-25-boss/state/reviewer-p1.r3.report.md，格式固定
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
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-25-boss/state/reviewer-p1.r3.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r3: <可以開工|要改 N 處>，見 report"
