# parallel-reviewer-p1 報告（計畫審查 第 3 輪）
## 需求覆蓋
從頭重讀了 request 和 brief。request 的三件事、設計題、排隊前提、多 repo 明寫、熱點與計數測試，都有對應的 AC 或 ruling（逐條對照與第 2 輪相同）。這一輪的改動沒有讓任何一項掉出去。沒有必改。

## 驗收標準可驗證性
- AC1：夾具一句可判定；`16_brief_check` 有對應的測試。
- AC2：可判定。
- AC3：新加的「紅了之後不准直接重跑過關」能明確判定，有 process 行 `main-sync blocked:`、exit 7、主分支沒動三項可驗。規則本身逐一推過：
  - 修復波結波後會記一條新的 `commit … wave N`，規則就不再成立。重跑時主分支沒動，所以不接也不重測、直接合併；修復波自己的 wave-close gate c 已經在含主分支變動的 HEAD 上跑過測試，這樣是對的。
  - exit 7 之後主分支又前進：blocked 先判，照樣擋住。
  - `--no-sync` 也擋。
  - 帶 `--auto`：⑩ 沿 main-sync 鏈會走到 HEAD，過得了；然後 ⑥ 退回。和 AC3 括號寫的一致。
  - 測試涵蓋三條路徑：直接重跑、`--no-sync` 重跑、模擬修復波後重跑。
- AC4：可判定。
- AC5：可判定。提醒的比對範圍已經收斂（`/^## Unreleased/`、排除 42）。
- AC6：可判定。`changes_text` 的錨字改成 `feat(parallel)`，取的是最舊那一節。
- AC7：可判定。

沒有必改。

## 檔案所有權
和第 2 輪相同：四人可改欄互不重疊；`tests/helpers.bash`（`fixture_copy_dkbo`、`changes_text`）歸 backend-overlap；`.dkbo/PROJECT.md` 歸 backend-docs。這一輪新增的 `main-sync blocked` 只動 `dk-task-close` 和 `12_task_close`，都在 backend-queue 的可改欄裡。沒有必改。

## 波次切法
一波四人並行，共用契約齊全，「合併佇列的對外行為」也已經補上 `main-sync blocked:` 的行形狀；backend-docs 照契約抄，不必等實作。沒有必改。

## Minor
1. AC6 的 run SKILL 段可以順手寫一句：exit 7 之後沒開修復波就重跑，會再得到 exit 7（`main-sync blocked`）。這樣領導看到第二次 exit 7 不會誤以為又紅了一次。行數不變，改寫既有那句即可；`25_docs_parallel` 要不要加斷言由領導決定。
2. AC5 的 42 測試「放一個含 `## Unreleased` 的 bats 檔」建議寫成含 `/^## Unreleased/` 取節寫法的檔，跟這一輪改過的比對條件一致，免得 dev 用一行普通字樣測，然後誤以為提醒失效。
3. 25_docs_parallel 的「`## Unreleased` 節不含 `feat(parallel)`」那條，出版後會被提醒列出來。它在出版後仍然成立（節是空的），「確認仍成立」已經涵蓋，不用改；寫在這裡只是提醒出版的人不必動它。

## 結論
可以開工

## 測試
不適用：計畫審查。這一輪只讀了 request、brief、process.md 的 ruling，沒有另外查程式碼。

## 與前幾輪必改的核對（寫完前四段之後才讀）
- 第 1 輪必改 1–3：修法仍在，這一輪的改動沒有回退。
- 第 2 輪必改 1（exit 7 後直接重跑會合進紅的組合）→ AC3 的 `main-sync blocked` 規則＋測試＋契約行：已解，新規則沒有在別處引出新問題（見上面 AC3 的推演）。領導選「擋下」而不是「自動重測」，理由（紅的組合要靠修復波處理）成立。ruling 承認手動補 commit、不記結波行可以繞過；這和現行手動 commit 的風險相同，接受。
- 第 2 輪 Minor 1–3：都已收進 brief。

## 自我審查
blocked 規則的推演只用 brief 自己的定義（「需要接主分支」、⑥、⑩ 的鏈）；`commit <sha> wave <N>` 的行格式是 brief 說既有的，沒有另外查證。

## 疑慮
無。
