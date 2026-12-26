# reviewer-p1 計畫審查報告（cloudchief，第 1 輪）
標「必改」的才算進結論的條數，共 3 條。除兩份指定文件外，我也唯讀看了相關腳本、範本與 BACKLOG 來核對前提。

## 需求覆蓋
- A 限制、三種角色、流程、授權界線、已知限制、交代範本：AC7、AC9 接住。
- A 只寫驗證過的、產品說法對官方文件：AC8 接住。
- A README 只加一小段加連結：AC10 接住。
- **必改 1｜A「環境設定……寫成一般人能用的說明」只接住一半（AC7、AC9）。** request「寫說明用的事實」寫明：雲端 session 沒有 herdr server，要自己先在背景起 `herdr server`，再 `herdr workspace create`。這件事不在 A 的條列裡，AC7 只要求「A 每一點」，AC9 只要求 setup script，所以成員漏寫也會全過；使用者照做會裝好 herdr 卻開不了員工。
  建議 AC9 加：「環境設定另寫三件事：從哪裡建環境並貼 script、網路等級（Limited 加允許套件管理器）、開 session 後先背景起 `herdr server` 再 `herdr workspace create`（檢查：`25_docs_cloudchief.bats` 在環境設定段 grep `herdr server`、`herdr workspace create`、`Limited`）」。
- B 有段用段、沒段用生效的 `DK_TEST_CMD`、本機覆寫、多 repo、空字串、舊 brief、附測試、BACKLOG 那一列：AC1–AC6 接住。
- **必改 2｜B「切片一定看得到交件前該跑哪一條測試指令」沒有完全接住（AC1、AC6、本 brief「## 測試閘」段）。** AC1 只是逐字照抄，段裡若只有敘述、沒有指令，切片的測試閘段就看不到指令。本 brief 自己就是這樣：該段只說「全域約束寫的那一條」。另外 `dk-wave-close` 只跑 `DK_TEST_CMD`，不讀 brief 這一段，兩者可能不同。
  建議：(a) 本 brief 的「## 測試閘」段直接寫出那條指令；(b) AC6 補「範本提示寫明：段裡要逐字寫出指令，而且結波實際跑的是 `DK_TEST_CMD`，兩者要一致（檢查：grep 範本提示含這兩點）」。
- 不做的四項：全域約束接住。PR、合併、回報總管、關 session 由執行 session 做，不列 AC 合理。

## 驗收標準可驗證性
- AC1、AC2、AC3、AC5、AC6、AC7、AC9、AC10、AC11：能判過或不過。AC6 的 `grep -c 測試閘段` 現在是 1，刪列後才是 0，檢查有效。
- **必改 3｜AC4「切片任何情況都沒有殘留的 `{{`」做不到，且和 AC1 的「逐字相同」互斥。** 測試閘段、驗收標準等內文本來就可能含 `{{`；本 brief 的 AC4 自己就有，照它產生的切片一定不過。
  建議改寫：「`brief-member.md` 的每個佔位符都有被換掉（檢查：`18_wave_open.bats` 用內文不含 `{{` 的 fixture，有段、無段、空字串三種切片 `grep -c '{{'` 都是 0）」。
- AC8：可判，但「grep 三個字串」裡 email 不是字串，見 Minor 1。

## 檔案所有權
- 兩位成員的可改檔沒有重疊；AC 要動的檔都有擁有者。
- `lib/common.sh` 列只讀可行：`dk_settings` 已經套用本機覆寫並給出 `DK_TEST_LOCAL`；`dk_repo_test_cmd` 不退回主 repo 的指令。
- 獨佔資源：沒有漏。

## 波次切法
- 一波兩人並行合理，兩件事互不依賴。
- 唯一的同波等待是測試條數 b：backend 要等 backend-docs 告知才寫得完 changes 小檔。單向、不會互鎖，契約有指定擁有者，可以接受。
- 級別 `中` 合適：可改的檔都不在 `DK_RISK_PATHS`，檔名也不中 `lib/tier.sh` 的危險類別。

## Minor
1. AC8 檢查改寫成：「`grep -cE '[[:alnum:]._-]+@[[:alnum:]-]+\.|env_|session_' .dkbo/CLOUD.md` 為 0」。
2. AC3 沒驗 `DK_TEST_CMD_<名>` 被 `settings.local.env` 覆寫的情況，request B 有點名多 repo 與覆寫；建議在同一條測試加一個被覆寫的 repo，並同樣註明來源。
3. AC9 的 script 改成變數版之後，就不是實際在用的那一份。CLOUD.md 應說明原版驗證過、變數版只做過語法檢查，或實跑一次再寫已驗證。
4. AC7、AC8 要逐點對照 request.md，但所有權表沒指路。任務資料夾目前未進版控，worktree 裡未必有這個檔；建議在全域約束寫出它在主樹的絕對路徑。
5. backend 會改 `lib/brief.sh`、`lib/repos.sh`、`templates/brief.md`，測試閘卻沒有 `15_brief_lib`、`16_brief_check`、`49_multirepo_close`。PR 的 CI 會補到，但動到這些檔時先跑對應的單檔，可少一輪紅燈。
6. 裝了 dkbo 的專案只拿得到 `.dkbo/`，看不到本倉根目錄的 README。建議 backend 在 `.dkbo/README.md` 也加一行連到 CLOUD.md。
7. README.en.md 連到的是中文說明，連結旁註明 Chinese。
8. backend-docs 若在 backend 交件後又增減測試，b 要重報一次；契約列可補一句。

## 結論
要改 3 處

## 測試
不適用: 計畫審查，只讀，沒有跑測試。
