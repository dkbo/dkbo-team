# wsrepo-reviewer-p1 報告（計畫審查）
標【必改】的共 7 條，編號 M1–M7；其餘在 Minor。除切片指定的兩份文件外，另唯讀查了 process.md、現有腳本、測試與文件，用來核對 brief 對現況的說法；沒有跑測試。

## 需求覆蓋
| request 的要求 | brief | 判定 |
|---|---|---|
| `ws > 產品 > 前端／後端 repo` 的資料夾規則 | 名詞、AC4、AC5、AC11 | ✅ |
| 產品資料夾自己是小 git 倉，底下 repo 不收進來 | 名詞、AC4、AC5 | ✅ |
| 一個指令建好、放 repo、寫設定 | AC4＋AC5（實際是 `init`、`add` 兩個子指令） | ✅ 可接受 |
| 只有一個 repo 的產品也照放 | 名詞可推得（hub＋一個子 repo），但 AC6 的例外形態說不清 | ❌ M2 |
| 先逐個檢查、全綠才合；中途失敗停在原地、列清楚 | AC1、AC2、AC3 | ✅ |
| 不先搬任何東西；repo甲 有 session 開著 | 「不做」、全域約束、AC5 的 agent cwd 檢查 | ✅ |
| 現況列的四個缺口（`--auto`、接主分支、push、程式雜務） | AC2、AC1、AC9、AC10 | ✅ |
| 外部共識的「資料夾」與「合併、推送、更新」兩段 | 無從對照 | ❌ M1 |

- 【必改】M1 request.md「## 外部文件」：標題寫「原樣貼上」，底下是空的。人的原話「全部按照建議」「都對，照這個順序」指的就是這份共識，缺了它就無法判斷 brief 有沒有漏接或多做。下列項目在 request 其他段落都找不到出處：AC7 `upgrade` 的行為、AC8 私有紀錄倉（會在人的 GitHub 帳號建倉並推送）、AC6 的例外形態、AC5 的搬移前檢查。改法：把共識相關兩段逐字補進 request.md，再請人或 reviewer 對照一次。
- 【必改】M2 AC6「產品底下直接就是單一 repo 且 `.dkbo/` 在它裡面（例外形態）」：可讀成 `<DK_WS>/<產品>/.dkbo`（產品資料夾本身就是那個 repo），也可讀成 `<DK_WS>/<產品>/<repo>/.dkbo`。後者不會被同一條 AC 的掃描 `<DK_WS>/*/.dkbo` 掃到。`add`、`upgrade`、`remote` 碰到例外形態要做還是拒絕也沒寫。改法：寫死路徑，並各寫一句三個子指令的行為。例如「`<DK_WS>/<產品>/` 本身是程式 repo、`DK_REPOS` 空；`list`／`check`／`upgrade` 照做，`add`／`remote` exit 2」。

## 驗收標準可驗證性
| AC | 判定 |
|---|---|
| AC1 | ❌ M3 |
| AC2 | 可驗證；①–⑩ 沒列在 brief，要指明出處（dk-task-close 的註解） |
| AC3 | 可驗證；「含合併 sha」見 Minor 1 |
| AC4 | 可驗證；初始化後是否乾淨見 Minor 2 |
| AC5 | 可驗證；名字推導見 Minor 3 |
| AC6 | ❌ M2（例外形態） |
| AC7 | ❌ M4 |
| AC8、AC9、AC10、AC12、AC13 | 可驗證 |
| AC11 | ❌ M5 |

- 【必改】M3 AC1＋共用契約第 2 列（多 repo 的 `main-sync` 行）：只定了行的形狀，沒定何時寫、怎麼解讀，會出兩個錯。
  1. 還原後的殘留行：`web` 先接好並記下 `<前> <主> <後>`，接著 `api` 衝突，`web` 被還原。下次重跑時，⑩ 沿著殘留行走到一個已不在分支上的 sha，正常的任務會被判成「結波後還有 commit」而退回。
  2. 中斷後漏測：重測範圍是所有有變更的 repo，包括這次沒接入的。測到一半中斷時，沒接入的 repo 沒有三 sha 行；照單 repo 的判定（`.dkbo/bin/dk-task-close:250` 的 `sync_state`）會得到 `none`，不會補跑。
  - 改寫：「三 sha 行在全部 repo 都接成功後才一起寫，衝突時只寫 `conflict` 行。任一 repo 有接入時，所有有變更的 repo 都要在該次接入之後有自己的 `tests` 行，缺一個就算中斷，下次補跑。」並各加一條測試：衝突還原、解掉後重跑 `--auto` 能過；第二個 repo 測試前中斷，重跑會補測。
- 【必改】M4 AC7「被改過的角色檔都不動（改過的列出來）」：沒說跟什麼比才算「改過」。拿新版比，舊版原封不動的角色檔也會被當成改過，永遠更新不到。init 又會改寫角色檔的 `kind` 與三檔，所以多數產品的角色檔本來就不同。改法：指定基準，例如「與主 repo 裡上一次 `dk-ws init`／`upgrade` commit 的版本比，相同才換；找不到基準就當成改過」。同時寫明新版已移除的發佈檔要刪還是留。
- 【必改】M5 AC11 的反向斷言驗不到東西：「多 repo 任務暫不支援自動合併」目前只在 `.dkbo/bin/dk-task-close:121` 與測試裡，AC11 列的文件本來就沒有這句，不改文件也會過。四份 skill（plan、run、auto、brain）裡也搜不到「多 repo／多倉」字樣，「全部改掉」沒有對象。真正過時的是 `.dkbo/README.md:113`（程式雜務只在主 repo）與 `:140`（push 不支援多 repo）；`:89`、`:90`、`:218` 有單 repo 限定的描述，要一併核對。改法：AC11 點名這些段落；波 2 斷言 README 不再有「多 repo 專案不支援）。git 實際會推」與「多 repo 專案的程式雜務只在主 repo 進行」；skill 改成正向斷言（要出現哪一句）。`:151` 的 PR 不支援要保留。

## 檔案所有權
- 成員之間：同一波沒有重疊。backend-docs 兩波都在，波次不同，沒有問題。
- 獨佔資源：測試全走暫存目錄與假 herdr，沒有漏填。
- 【必改】M6 全域約束「既有測試不刪、不放寬」與 AC2、AC9 直接衝突。`tests/unit/12_task_close.bats:404-408` 斷言多 repo `--auto` 要退回；`tests/unit/45_ship.bats:63-76` 斷言多 repo `push` 要 exit 2。做對了這兩條必紅，照約束又不准改。檔案本身有擁有者（backend-close、backend-ship），缺的是授權。改法：約束加一句「例外：這兩處斷言的是本任務要改掉的行為，由擁有者改寫成新行為的測試」。

## 波次切法
- 波 1（合併與 `dk-ws`）先、波 2（推送與雜務）後，順序合理；`main-sync` 契約也有擁有者。
- 【必改】M7 波次表波 1 的 backend-close 列：AC12 端到端要用 `dk-ws init`＋`add` 建產品，那是同波 backend-ws 的產出。backend-close 在對方完成前無法讓 AC12 變綠，但它的完成條件寫「AC12 過」。全域約束的寬限只涵蓋「別人的新測試檔」造成的紅，`49_multirepo_close` 是它自己的檔。改法（建議）：AC12 移到波 2，加一列 backend-close，波 1 的 AC1–AC3 用手工建的多 repo 夾具驗。替代做法：留在波 1，但寫明 backend-ws 先交 `init`／`add` 並通知 backend-close，後者收到才做 AC12。

## Minor
1. AC3：多倉有多個合併 sha，但 `task-close merged <sha>`、report 的「結果：」與佇列只放一個。寫明那是主 repo 的 sha，以及主 repo 沒有變更時填什麼。
2. AC4／AC6：`install.sh` 會產生 `.claude/skills/`、`.agents/skills/`，不在名詞段「只追蹤」的清單裡。沒寫進 `.gitignore` 的話，剛 init 完 `git status` 就不乾淨。建議 AC4 加「init 後 `git status --porcelain` 為空」，AC6 寫明「不乾淨」算不算未追蹤檔與進行中的任務記憶。
3. AC5：沒給 `--name` 時名字怎麼來沒寫。`my-web` 這類常見倉名含 `-`，不符 `DK_REPOS` 的命名規則。建議：不合法就 exit 2 要求 `--name`；`hub`、重複名同樣 exit 2。
4. AC5：`add` 會改 `DK_REPOS` 並 commit 主 repo，但沒說有進行中任務時怎麼辦。建議比照 AC7 拒絕。
5. AC5：`herdr agent list` 只看得到 herdr 的 agent，看不到 dev server 或另開的終端機。建議在 Linux 上加查 `/proc/*/cwd`，查不到的平台印提醒。
6. AC7「失敗就還原該產品」：主 repo 若有未 commit 的 `.dkbo/` 改動，還原可能蓋掉它。建議前置條件加「要換的檔沒有未 commit 改動，否則跳過並列出」。
7. AC1：exit 3、exit 7 只適用於不帶 `--auto`；帶 `--auto` 照既有契約是 exit 6。補一句免得測試寫錯。名詞段的 detached HEAD 也沒寫退出碼，現況是 1。
8. AC2 ⑥：主 repo 只改 README 也算「有變更」，而產品主 repo 通常沒有 `DK_TEST_CMD`，所以會退回等人。若是刻意從嚴，請在 AC11 的文件寫出來。

## 測試
不適用: 計畫審查，只讀文件與程式碼，沒有跑任何測試。

## 結論
要改 7 處
