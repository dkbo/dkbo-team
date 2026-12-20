# reviewer-p1 — 計畫審查：結案方式在關卡①決定

## 做了什麼
讀 request.md 與 brief.md；為了判斷 AC3 的七條規則能不能在真實資料上機械判定，另外唯讀查了：歷史各任務 process.md 的 verdict／wave-close／review-drift 行實際長相、`bin/dk-wave-close`（`--force`、review-covered／review-drift 的寫入點）、`skills/run/SKILL.md` 結案與熔斷器段、`templates/report.md`、`tests/stub/herdr`。沒改任何檔。

## 需求覆蓋
- ✅ 三個選項、預設等人、在關卡①決定 → AC1／AC2／AC8。
- ✅ 自主裁定不擋合併、照舊列在報告待複核 → AC3 末句、既有 report 範本「自主裁定（待你複核）」段。
- ✅ 合併後關 tab → AC6；關 tab 會關掉領導畫面的提醒 → AC7（幾秒後 tab 自己關）。
- ✅ 報告最上面一行摘要（merged commit、自主裁定條數、遺留條數）→ AC5。
- ✅ 硬條件「整枝評議還有 Important」→ ②；「審查後又有人改邏輯」→ ④；「合併有衝突」→ ⑦。
- ❌ **必改 1：硬條件「測試沒全綠」沒有被任何一條接住。** request 修正版第三條明列「測試沒全綠」，brief 的 ruling 也說七條是「人講的四種＋三條」，但 ①–⑦ 沒有一條在判測試。這不是空集合：`dk-wave-close --force` 測試紅了照樣關波，記的是 `wave-close <N> tests failed (<cmd>, forced)`（`bin/dk-wave-close:145-146`）。brief AC3 照現寫，被 force 關掉的紅波會被自動合併進 master。
  改法：AC3 加一條「process.md 有 `wave-close <N> tests failed` 行、且其後沒有同一波的 `wave-close <N> tests ok` →「波 <N> 測試沒全綠」」（多 repo 的 `tests` 片段同理），AC4 的 `12_task_close` 測試清單對應加一條；或者若領導判定 wave-close 閘已足夠，就要在 brief 目標或 ruling 寫明「測試綠由 wave-close 閘保證，force 的情況由 ⓧ 擋」，不能留白。

## 驗收標準可驗證性
- AC1、AC2、AC5、AC6、AC7、AC8、AC9、AC10：可判定，無意見（AC5 的 N／M 定義明確；AC6 用 `DK_TAB_CLOSE_DELAY=0`＋stub log 可測，`tests/stub/herdr` 會把每次呼叫逐行寫進 `HERDR_STUB_LOG`，backend-close 不必改 stub）。
- ❌ **必改 2：AC3 ② 照字面判會在正常收尾的任務上誤退回。** 兩個實際會發生的情境：
  (a) `review task` 被修復波取代時沒有新的 verdict。run SKILL 結案第 2 步規定：整枝評議有 Important → 開修復波 → 記 `review task skipped: 修復波 N 的 L 檔審查即第 K 輪整枝評議`。此後 `review task` 最後一條 **verdict** 仍是 `important 2`，② 永遠成立。歷史資料就有這種序列（`review task verdict a: important 2` 之後只有 `review 3 verdict a: ok`）。
  (b) 複看後的 ok 行常在括號裡提到已修的 Important：`review 1 verdict a: ok (複看 Important 0，Important 1 已修)`、`ok (複看：Important 1 與 Minor 7 已解決…)`。若比對大小寫不分，就把已修的當未修；若大小寫敏感，又會漏掉有人寫成大寫 `Important 2` 的未修。另外歷史上有 `review task(2nd) verdict` 這種對象寫法。
  可驗證的改寫：「每個審查對象取最後一條 `review <對象> (verdict|skipped:)` 行；是 skipped 就不算②；是 verdict 就對每個 `<別名>:` 後、到下一個 `/` 或 `(` 之前的那段判 `important [1-9]`（大小寫不分）」，並在 AC4 的測試清單補「修復波 skipped 取代整枝評議 verdict → 不退回」「`ok (… Important 1 已修)` → 不退回」兩條。對象名的規則（`task(2nd)` 算不算 task）一併寫明。
- ❌ **必改 3：AC3 ④ 的解除條件永遠達不到。** `review-covered <N>` 只有 `dk-wave-close` 會寫（`bin/dk-wave-close:120`，`dk-review-pack`／`dk-review` 都不寫），而 wave-close 每波只跑一次、且 drift 就是在那一次記的。run SKILL 第 5 步規定 drift 動到邏輯就「`dk-review-pack N` 補一次複看」——照做之後也不會出現新的 `review-covered N`，④ 照樣成立；人要的是「審查後又改過、**沒再審過**」，不是「曾經 drift 過」。
  可驗證的改寫：「`review-drift <N>` 行之後沒有同一波的 `review <N> verdict` 行（且該 verdict 無 Important，交給②判）」或由 backend-close 擁有的某個動作在複看後補記 `review-covered <N>`（但後者要動 run SKILL 的流程，需在 AC7 也寫進去）。並補一條測試：drift 後有複看 verdict ok → 不退回。
- ❌ **必改 4：AC3 ③「`## 驗收標準` 段任何一行含 `未達成`」會被 AC 文字本身觸發，而且沒有定義「擱置成未達成」的標記格式。** 本 brief 自己的 AC3、AC4 行就含「未達成」三個字；之後任何描述這個功能、或 AC 句子裡出現「未達成」的 brief，`--auto` 都會永遠退回。run SKILL 目前只說「對應驗收項在 brief 標未達成」（SKILL.md:32、:55），沒有規定寫在哪、寫成什麼。
  可驗證的改寫：定一個專用標記（例如 AC 行以 `- [ ] AC<n>` 開頭且含 `【未達成】`，或行首 `- [~]`），③ 只比對這個標記；AC7 同步把 run SKILL 熔斷器那句的「標未達成」改成這個標記（backend-docs 擁有 run SKILL，所有權不用動）；`25_docs_policy` 那條斷言加上標記字串；AC4 補「AC 文字裡出現『未達成』但沒有標記 → 不退回」。

## 檔案所有權
- 三位可改欄互不重疊；每條 AC 要動的檔都有擁有者（AC4 檔頭退出碼註解在 dk-task-close、AC5 範本在 backend-close、AC7/8 的 25_docs_policy 在 backend-docs、AC9 README.en.md 在 backend-docs）。
- `tests/stub/herdr` 只讀即可：它把所有呼叫逐行記 log，AC4／AC6 要的 `notification show`、`tab close` 斷言不需改 stub。
- 獨佔資源欄全 `—` 合理（純 bash、測試用假 herdr，不碰 port/db）。
- 若採納必改 4，run SKILL 的標記句由 backend-docs 改、③ 的比對由 backend-close 改，兩邊要逐字一致 → 建議把標記字串加進「共用契約」表「--auto 的對外行為」那列（擁有者 backend-close）。

## 波次切法
- 單波三人並行合理：DK_FINISH 契約由 backend-brief 擁有，但 backend-close 的測試自己寫夾具 `.task.env`，不必等；backend-docs 照契約表抄字、等兩則 `[DONE]` 後才跑全套填條數，等待點已寫明。
- 兩個契約都有擁有者與消費者，變更流程是 ESCALATE。無必改。

## Minor
- request「退回等人並在**報告第一行**寫明原因」，AC4 寫在第 2 行（標題下一行）。合理詮釋（第 1 行是 `# … 結案` 標題），但建議在 brief 目標或 ruling 交代一句，免得人覆核時以為漏了。摘要行同理在第 3 行（`結果：` 之下）。
- AC3 ⑤ 只抓 `skipped: all kinds down`；領導臨時寫的其他 `review <N> skipped: <理由>`（不是波次表事先填 `skip:` 的純文件波）也算「沒驗過」。可考慮比對波次表審查欄，或至少在 ruling 交代為何只抓這一種。
- AC3 ⑥ 排除 `.dkbo/tasks/` 與 `.dkbo/decisions.md`：查過近期記憶 commit（含 BACKLOG）都落在 `.dkbo/tasks/` 下，排除範圍夠。但平行任務多時幾乎每次都會中⑥，ruling 已記，建議 CHANGELOG 升級提醒也講一句「有平行任務合併過就會退回等人」。
- AC6：`merge-close` 時領導在 tab 關之前「把最後一句話講完」——人選了自動合併多半不在場，那句話其實沒人看；可以直接要求最後的話寫進 report，不必靠畫面。
- AC2「凍結理由寫進註解」很好；建議 AC9 的 README 也寫一句「執行領導不得改 `DK_FINISH`，要改由人編輯 `.task.env`」（AC9 已提到人可以改，順手補禁止領導改即可，AC7 已有）。

## 測試
本工作是計畫審查，不跑測試、不改碼。查證用的唯讀指令：`grep` 歷史 `tasks/*/process.md` 的 verdict／wave-close／review-drift 行；`grep -n` `bin/dk-wave-close`、`bin/dk-task-close`、`bin/dk-review-pack`、`skills/run/SKILL.md`、`tests/stub/herdr`；`git show --stat` 近兩個記憶 commit。

## 自我審查
四條必改都以實際檔案行或歷史 process.md 行為證據，不是推測；必改 2(b) 的大小寫問題依實作者選擇不同會變成誤擋或漏擋，兩種方向都有風險，所以算必改。

## 疑慮
必改 1 若領導認為「force 關波本來就該人介入」而選擇在 ruling 交代、不加判定，也可接受，但要在 brief 明寫。

## 結論
要改 4 處
