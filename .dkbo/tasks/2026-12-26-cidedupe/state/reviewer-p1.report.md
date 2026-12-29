# cidedupe-reviewer-p1 報告（計畫審查，第 1 輪）
為核對 brief 的前提，另外唯讀看了三個 workflow、`tests/run.sh`、`54_shard.bats`、`changes/README.md`。

## 需求覆蓋
| request 的要求 | brief | 判定 |
|---|---|---|
| 需求 1：master 先查同 tree 紀錄，有就跳過直接發布 | AC1 | ✅ |
| 需求 1：查不到或查詢失敗照跑整套 | AC2、AC3 | ✅ |
| 需求 2：release/* 與到 master 的 PR 只跑一次 | AC4、AC5 | ✅ |
| 需求 2：機器人開的 PR 仍跑到一次 | AC6 | ✅（prepare-release.yml 確有 `gh workflow run ci.yml --ref`） |
| 驗收：精簡版、被跳過的不算整套通過 | 名詞「整套記號」、AC2、AC7 | ✅ |
| 驗收：hotfix/* 也適用 | AC4、AC6 | ✅（測試寫法見 Minor 1） |
| 驗收：發布照常 | AC1 | ✅ |
| 驗收：**master 合回 beta 照常** | 只有「目標」一句與「不改 publish.yml」 | ❌ 必改 1 |
| 不做的三項 | 全域約束 | ✅ |
| 提案 1–5、changes/README.md、小檔、標「未驗證」 | 名詞、AC2–AC7、AC11、全域約束 | ✅ |

**必改 1（「驗收標準」段，AC1／AC6 之間的缺口）**：request 的驗收寫「發布與 master 合回 beta 照常」，沒有一條 AC 接住後半。
合回之後，publish.yml 的 sync 會 `gh workflow run ci.yml --ref beta`，綠了才接著出下一個 beta。這次改的正是那條路會經過的 test job，但 AC5 只講到 beta 的 PR，AC6 只列 release、hotfix、tag、開發分支，beta 的 push／workflow_dispatch 該怎樣沒有寫。
建議新增一條：
> beta 的 `push`／`workflow_dispatch` 照舊：不查詢、不跑整套、沒有整套記號，test job 仍 success，publish 照常；`publish.yml`、`prepare-release.yml` 零差異（檢查：57 斷言 beta 兩種事件都沒呼叫 gh；54 斷言整套步驟的條件仍排除 beta；`git diff <base> -- .github/workflows/publish.yml .github/workflows/prepare-release.yml` 為空）

## 驗收標準可驗證性
- AC1–AC7、AC9、AC10、AC12：能判定過或不過。
- **必改 2（AC8）**：「不超過**約** 2 分鐘（檢查：…**讀腳本**）」沒有過或不過的分界。全域約束又要求「逾時也照跑、不拖累 publish」，這個上限要能機械檢查。改寫：
  > 判斷步驟有 `timeout-minutes: 2` 與 `continue-on-error: true`；腳本每次呼叫 gh 都包逾時（寫明秒數，次數 × 秒數 ≤ 120）（檢查：54 斷言那兩行；57 用會睡住的假 gh，斷言在上限內結束、exit 0、輸出 full）
- AC11：「不互相矛盾」要靠人看，但列了四個必寫重點，可以接受。最好點名要改的既有句子，見 Minor 5。

## 檔案所有權
- 只有一位成員，無重疊。AC1–AC12 要動的檔都有人擁有。
- 37、54 斷言到 ci.yml 本次要改的結構，都已劃入。其他讀 `changes/README.md` 的測試（25_docs_prflow、42）在測試閘裡，不需改。
- 獨佔資源填「—」正確：全用假 gh，不佔共用服務。

## 波次切法
- 腳本、接線、測試綁得很緊，一波一人合理，沒有互等。共用契約空白也合理。
- 級別 `大`、難度 L 正確（ci.yml 屬 CI 設定，又牽涉發布閘）。

## Minor
1. AC4 的檢查只寫「兩種正例」，全用 release/* 也算過。建議寫明：release 與 hotfix 各至少一條，「進行中」與「有效證據」各至少一條。
2. 全域約束「沒跑過卻跳過不行」與 AC4「分支那次還在排隊／進行就跳過 PR」字面衝突。AC4 是人看過提案後同意的，不用改做法。建議在約束補一句例外：「PR 可以因分支那次正在跑而跳過；master 一定要有效證據」，免得實作或審查的人各自解讀。
3. 承上，PR 自己那次會在整套跑完前就綠。AC11 建議要求 README 寫明：合併前要看分支那次也綠。
4. AC4 的「正在排隊或進行」建議列出認得的 status（如 queued、in_progress、pending、waiting、requested），其他值一律 full。
5. AC11 可點名 `changes/README.md` 要改的兩處：「發布 PR 合進 master、測試綠」那一列，與「完整測試只在往正式版的路上跑」那一條。根目錄 `README.md:203` 有同樣敘述，但不在 request 範圍；它寫的是「只在…跑」，改後不算錯，可留著並在 report 記一筆。
6. AC8「只多 actions: read」：job 層一寫 `permissions`，沒列的就變成 none。54 的斷言應同時要求 `contents: read` 還在。
7. 「有效證據」沒寫往回查多少筆。查太少仍安全，但會白跑。建議寫明查詢方式與筆數，57 加一條「不在第一筆也找得到」。
8. 測試閘指令沒帶 shellcheck 的 PATH。dk-wave-close 跑同一條時，37 可能悄悄 skip 而仍算綠。建議把該目錄的 PATH 直接寫進指令。
9. 「只用 runner 內建的 gh、jq、git」與要有逾時字面不合，建議補上 `timeout`（coreutils）。
10. PR 因 tree 不同而自己跑整套時，合併後 master 還會再跑一次（不收 pull_request 證據）。這是提案同意過的，README 可順帶一句。
11. 標頭「結案方式：等人」：request 追問的原話是「CI 全綠就合併並關掉」。關卡①填這欄時請以原話為準。標頭分支是 `dk/cidedupe`，request 要的是 `claude/ci-dedupe` 開 PR 到 beta；主樹現在就在 `claude/ci-dedupe`，建議在 brief 寫一句由它交付。

## 結論
要改 2 處

## 測試
不適用: 計畫審查，沒有程式改動，未跑測試。
查證過：`a83f5e8` 與 `f36e348` 的 tree 都是 `6ce4c855…`，與 request 實例相符；約束裡的 shellcheck 執行檔存在。
