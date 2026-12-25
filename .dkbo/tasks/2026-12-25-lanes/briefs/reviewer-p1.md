# 流程分級與精簡審查 — 計畫審查（reviewer 切片）
你審的是**還沒開工的計畫**，不是程式碼，也不是差異包。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 要讀的（就這兩份，依序）
1. 需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-25-lanes/request.md —— 人講的原話，領導逐字抄下來的
2. brief /home/user/dkbo-team/.dkbo/tasks/2026-12-25-lanes/brief.md —— 領導的轉換產物

## 全域約束（全文）
bash 3.2+，不得使用 bash 4 語法；不新增依賴；shellcheck 零警告（這台沒裝，由 GitHub CI 判，report 寫明沒在本機跑）
沒有 `級別：` 行的 brief 與既有任務紀錄：所有腳本的輸出、退出碼、process 行不變；既有測試不刪、不放寬、不改斷言（例外：斷言的是本任務改掉的規則文字時，由該檔擁有者改，report 逐條列出舊斷言與新斷言）
`dk-task-new --gate1 --auto` 與 `dk-task-close --auto` 的放行條件一條都不變鬆：佇列與 BOSS 派的題不論級別，仍要最後一個有效輪必改為 0
grill 只參考概念，文字自己寫，不複製、不安裝 Matt Pocock 的 skill
行數上限照舊：`LEADER.md` ≤30、plan 篇 ≤25、brain 篇 ≤40、run 篇 ≤60；規則越短越好，能刪就刪
文案是繁體中文；本倉是 public，不寫下游專案名
不改 `.dkbo/VERSION`、`CHANGELOG.md`、`tests/helpers.bash`、`tests/stub/`；條目寫進 `changes/2026-12-25-lanes.md`（格式見 `changes/README.md`）；只推 `claude/adoring-bell-nkrpmp`，PR 開到 `beta` 由協助使用者的 session 做，不用 `dk-ship pr`
例外：本任務的成員可以修改 `.dkbo/` 底下劃給自己的檔（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用）
測試：過程只跑自己的相關檔；交件前跑一次「測試閘」那條指令，不在這台跑整套（原因見 request.md 的環境事實）
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`

你不需要讀專案程式碼。你要回答的是「這份計畫做出來會不會是人要的東西」，
不是「這段碼寫得好不好」。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-25-lanes/state/reviewer-p1.report.md，格式固定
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

## 完成
state 檔 `status: done`，然後
dk-msg leader "[DONE] brief-review: <可以開工|要改 N 處>，見 report"
