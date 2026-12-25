# 完成通知不漏接 — 計畫審查第 2 輪（複看切片）
這是計畫審查的**第 2 輪**。前幾輪的 reviewer 提了必改，領導已依那些意見改過 brief，
現在請你再審一次。你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（順序是刻意的）
1. **整份 request 與 brief 從頭讀**，不只看改過的段落，也不只核對上一輪的清單（你是替補的話是前一位的）——
   修一處常在別處引出新問題，只看 diff 的人抓不到
   - 需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-25-donelatch/request.md
   - brief /home/user/dkbo-team/.dkbo/tasks/2026-12-25-donelatch/brief.md
2. 照下面的格式把前四段寫完，**寫完之後**才讀前幾輪的報告，逐條核對每條必改的修法
   有沒有在別處引出新問題（新問題照樣算進必改）：
   - /home/user/dkbo-team/.dkbo/tasks/2026-12-25-donelatch/state/reviewer-p1.report.md

## 全域約束（全文）
bash 3.2+，不得使用 bash 4 語法；不新增依賴；比對內容一律用 `cksum`，不用 mtime；shellcheck 零警告（這台沒裝，由 GitHub CI 判，report 要寫明沒在本機跑）
既有測試不刪、不放寬、不改斷言；新測試只加在 `tests/unit/06_msg.bats`（dk-msg 這一側）與 `tests/unit/09_watch.bats`（守望與端到端），用 `tests/stub` 的假 herdr，不真的 sleep 超過 2 秒
本機原本就紅、不是本任務造成也不准去改的：`26_watch_events.bats`「dk-task-close 兩條都收，訂閱器不會變成沒人管的常駐行程」（容器不回收殭屍行程）；`09_watch.bats`「AC18: 中文命中行（>160 bytes）…」與「AC5: 三個上限…」在沒有 UTF-8 locale 時紅，加 `LC_ALL=C.UTF-8` 就綠
process.md 不新增行首 token；`.blocked/` 裡新增的標記或欄位，舊任務沒有它時行為照舊、不得報錯
`skills/run/SKILL.md` 維持 ≤60 行（現 60），改寫既有句子收進去；文案是繁體中文；本倉是 public，不寫下游專案名
不改 `.dkbo/VERSION` 與 `CHANGELOG.md`，條目寫進 `changes/2026-12-25-donelatch.md`（格式見 `changes/README.md`）；PR 開到 `beta`
例外：本任務的成員可以修改 `.dkbo/` 底下劃給自己的檔（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用）
測試：過程只跑相關檔；交件前跑「測試閘」那一條指令，不在這台跑整套（原因見 request.md 的環境事實），整套由 GitHub CI 跑
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-25-donelatch/state/reviewer-p1.r2.report.md，格式固定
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
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 /home/user/dkbo-team/.dkbo/tasks/2026-12-25-donelatch/state/reviewer-p1.r2.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r2: <可以開工|要改 N 處>，見 report"
