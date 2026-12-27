# 計畫審查 — subworkers-reviewer-p2（第 1 輪）
標【必改 n】的才算進結論；其餘是建議。所附行號都是讀現有程式查證的。

## 需求覆蓋
- request 1（預設值／臨時改／不混用）→ AC1、AC2。設定這一半漏了種子檔，見【必改 3】。
- request 2（照走流程、模型紀錄、分檔）→ AC5、AC6、AC7、AC10；做不到的有 `effort-unapplied`、`model-override`。有接住。
- request 3（只支援 Claude）→ AC4。有接住，但 (b) 與 (c) 互相打架，見【必改 2】。
- request 4（單一任務盡量不需要 herdr，做不到就說明原因）→ AC5 只從 dk-task-new 起算。**【必改 1】** `.dkbo/install.sh:7` 直接呼叫 `dk_herdr_check`，沒裝 herdr 就 `dk_die`，所以沒有 herdr 的機器連安裝都過不了。brief 沒有任何 AC 提到，`install.sh` 沒有擁有者，AC11 的限制清單也沒寫。二選一並寫進 brief：
  - (a) `install.sh`、`tests/unit/14_install.bats` 給 backend-task：找不到 herdr 只警告並繼續，版本過低仍拒絕（14_install.bats:26 的斷言要照過）。
  - (b) 不改（較保守）：AC11 的限制與 README 的前置段寫明「安裝仍需 herdr ≥ 0.9.0，跑子代理任務不用」與原因，25_docs_workers 加一條 grep。
- request 5（先查證）→「查證結果」一節。有接住。
- request 6 → AC11、AC12，各 AC 都有指定 bats。有接住。
- request 7（實跑小任務）→ AC13，但波次表沒有人做，見「波次切法」。

## 驗收標準可驗證性
- **【必改 2】AC4 (b) 與 (c) 矛盾，給的出路走不通。** (c) 告訴使用者可以「改 `--kind claude`」，(b) 卻對角色 kind 非 claude 的波次成員記 FAIL。波次表沒有逐成員的 kind 欄（`dk_brief_wave_members` 只有成員與難度），領導無法宣告「這位會用 --kind claude」；而 `dk-brief-review` 要 `dk-brief-check` 通過才肯跑，任務在派工前就卡死。唯一解法是改整個專案共用的角色檔，會連帶改掉多窗格任務。
  改寫建議：(b) 拆成兩條 ——「成員角色 kind 非 claude → WARN，訊息寫『派工時要帶 `--kind claude`』，不 FAIL」；「審查欄 `kinds:` 含非 claude → FAIL」（這欄屬於本任務的 brief，改得動）。真正擋下由 (c) 負責，仍然不會默默代換。
- **【必改 4】AC9「session id 只落在 `.blocked/`、結案後不留、不進 commit」照 C2、C3 做不到。**
  - `.blocked/` 不在 `.gitignore`。`dk-task-close:677` 在合併前先 `commit_memory` 整個任務目錄，`cleanup`（:629）之後才刪 `.blocked`；退回等人（:207）、衝突、測試紅等出口也都會 commit。實例：commit 9466505 就含 `.dkbo/tasks/2026-12-25-boss/.blocked/*`。所以 `.blocked/<agent>.sub` 的 session 標記會進 git 歷史，事後刪檔也還在；這同時違反全域約束第 4 條。只看結案後工作樹的測試驗不出來。
  - C2 的綁定檔名 `.sessions/cc-<session id>` 本身就是 session id，字面上已違反「只落在 `.blocked/`」；`/clear` 後換新鍵，`cleanup` 只刪當下那一把，舊檔會留下。
  改法：session 標記改放已經被 ignore 的 `.sessions/`（例 `.sessions/sub/<任務目錄名>/<agent>`），C3 跟著改；`dk-task-close` 結案時刪掉它，並刪掉所有內容等於本任務目錄名的 `.sessions/cc-*`。
  AC9 改寫：「session id 只落在不進版控的 `.sessions/`；合併、`--abandon`、`--auto` 退回三條路之後，`git log --all -p` 找不到測試用的 session id；結案後 `.sessions/` 沒有指向本任務的檔」。
- AC5：清掉 `HERDR_*` 才測，沒測到「領導人在 herdr 裡、任務選 subagents」。那時 `HERDR_PANE_ID` 存在，漏掉的分支才會真的呼叫 herdr。建議替身測試兩種環境各跑一次（建議）。
- AC8「C4 全部成立」：條件在 C4 逐項列了，可判。AC11「若有相衝的句子」：建議明說有沒有相衝，由 grep 判（建議）。
- 其餘 AC 都能明確判過或不過。

## 檔案所有權
- 成員之間沒有重疊；獨佔資源欄沒有漏。
- **【必改 3】`.dkbo/templates/seed/settings.seed.env` 沒有擁有者。** 新專案的 `settings.env` 由它產生（`install.sh` 的 seed、`dk-ws:211`），`dk-ws upgrade` 也靠它列出新鍵（:556–557）。`.dkbo/settings.env` 是本倉自己的設定，不發佈。只改後者的話，使用者拿不到 `DK_WORKERS`，AC1／AC11「怎麼選」對新專案與升級都落空；員工想補又會被所有權閘擋下。改法：加進 backend-task 的可改欄，AC1 加一句「種子檔也有這個鍵、值是 `panes`」，由 59 檢查。
- `.dkbo/hooks/dk-session` 也沒有擁有者，而 C6 會影響到它，見【必改 5】；照該處的改法就不用動它。
- 建議：`dk-status` 現在就不碰 herdr 也不看綁定（38_status 有守），AC5 對它其實不必改程式。若要多輸出一個欄位，`38_status.bats` AC8 會要求 `.dkbo/status-schema.md` 有那個鍵，但它沒有擁有者。不加欄位，或把它加給 backend-task。
- 建議：`.dkbo/bin/dk-pending:65` 的 `add` 會叫 `herdr notification show`（有 `|| true`，不會失敗），沒有擁有者。「目標」寫「一次都不呼叫 herdr」，領導一建待決項就不成立。把 dk-pending 給 backend-task，或在限制裡寫出例外；`dk-ship` 的通知（:45，只有 PR 交付的專案會走到）同理。

## 波次切法
- **【必改 5】C6 的 `handoff same-session` 會讓既有消費者誤判。** `.dkbo/hooks/dk-session:136` 只認 `handoff run-leader pane `：領導在 herdr 裡、由 dk-leader 開出來跑子代理任務時，`/clear` 或壓縮後會被告知「你是規劃領導，去讀 plan 篇」，而它其實正在跑波，正好打壞 AC9 要的接回。`lib/title.sh:76`、`dk-boss:93` 也只認 `handoff run-leader`，而 dk-boss 依約束不能改。
  改法：C6 改記 `handoff run-leader pane same-session`（沿用同一行首）。三個消費者都不用改；59 加一條檢查這一行符合 `^[^ ]+ handoff run-leader pane `。
- 波 1 兩人同波：dispatch 依賴 C1、C2，brief 已寫「第一件事先交 `lib/workers.sh`」。做得成，但只交這個檔不夠：dispatch 要能實跑，還需要 `common.sh` 的 source 那一行、`dk_task_dir` 改用 `dk_bind_key`、`dk_settings` 的新鍵。建議把「先交」的範圍寫成 workers.sh 加 common.sh 的這三處。
- 波 2 接在波 1 之後合理；每條契約都有擁有者。
- 建議：AC13（實跑）沒有列在波次表，也沒有寫由誰做。依「查證結果」子代理開不了子代理，所以只能領導做；請寫明「領導，在波 2 結波前」，踩到的限制才來得及寫進 docs。

## Minor
- C5：`dk_first_prompt` 現有內文寫「dk-msg 交接對象與 leader」，角色檔與 `templates/brief-reviewer*.md` 也寫不帶 `--as` 的 `dk-msg leader`，照做都會 exit 2。子代理模式應換掉那句，不是只在後面附加，並加一句「角色檔與切片裡的 dk-msg 一律改用這個寫法」。
- C5：同波的 qa，現有提示叫它等 dev「送來 [DONE]」，但員工不能互傳，永遠等不到。請寫明：run 篇規定子代理模式等 dev 全員 done 才派 qa，或提示寫「上游沒好就結束這一輪，等領導續傳」。
- C1／C4：`dk-msg` 現在第 5 行就 `dk_require_herdr`，要先解析 `--as`／`--task` 並設好 `DK_TASK_DIR` 才能叫 `dk_require_workers`；`dk_sub_mode` 沒有綁定任務時要安靜回非零（`dk_task_dir` 會 dk_die 印錯誤）。
- `dk-wave-close` 對 tab ≥1 會叫 `dk_layout_even`，裡面會呼叫 herdr；C3 的 `.panes` 第五欄正好是 1，兩處都要跳過。
- AC1 沒說 `settings.local.env` 能不能設 `DK_WORKERS`（`DK_LOCAL_KEYS` 白名單）。最保守是不收，明寫一句即可。
- `.blocked/<agent>.sub` 或其替代檔，在 `dk-wave-close`（含 `--agent`）與 `--resume` 時要一起刪，免得重派後讀到舊 agentId。

## 結論
要改 5 處
