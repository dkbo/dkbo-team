# 員工完成通知不漏接 — 需求原文

## 使用者的原話（逐字）

> PR 都合完後，用 dkbo 跑一次試試

> beta 發布成功後，開始用 dkbo 跑那個任務

「那個任務」指協助使用者的 Claude（下稱助理）先前提出、使用者沒有另選題目的這一題。助理當時寫給使用者的題目說明：

> 題目建議：讓 dkbo 修好「員工做完了，領導卻不知道」的問題。
> 問題：員工回報完成後，如果狀態檔剛好在訊息送達前後改寫，守望程式會漏掉「全員完成」，領導就一直等到逾時。

## BACKLOG 的原始條目（逐字）

| 2026-12-24 | shipci 波 1 | dev 自己把 state 改回 `working` 再改成 `done` 並重送 `[DONE]` 後，`dk-watch` 沒有再推「全員完成」，領導等到整波逾時才發現（實際發生一次，原因未查） | 查聚合的 latch：state 離開 `done` 時清掉 `dev-done` |
| 2026-12-24 | clearchore 波 1 | 退回訊息排隊，在員工寫好 `state: done` 之後才送達時，`dk-watch` 把那個 done 當成上一輪的，不推「全員完成」、還誤報閒置（實際發生：state 19:41:41、送達 19:41:49）；可能與 shipci 波 1 那條同源（推測） | 送達時若 state 在訊息排隊之後已改寫成 `done`，就用排隊當下的 cksum 當基準，不用送達當下的 |
| 2026-12-24 | wsrepo 波 1 | 同上一條的成因也發生在 reviewer：state 22:34:28 寫 `done`、排隊的 `[TASK]` 22:34:35 送達，20 分鐘後誤報 `[TIMEOUT]` 並把 claude 熔斷（只有任務層；實際發生） | 與 clearchore 波 1 那條一起修；reviewer 這邊還要避免誤熔斷 kind |

## 助理補充的環境事實（不是使用者的要求）

- 這台是雲端容器，以 root 執行。整套 tests/run.sh 在這裡有約 10 項固定紅，2026-12-25 在未改動的 master 上量到的，原因是環境：行程回收（殭屍行程）、root 權限、guard 的 rm 替身、git 代理；例如 12_task_close「queue AC3: 沒有 flock」、11_chore「clearchore AC5: 沒有 flock」與「記錄檔寫不進去時 rollback」。同一份程式在 GitHub CI 全綠。不要為了讓它們在這裡變綠去改那些測試。
- 所以 dk-wave-close 的測試閘若跑整套會一直紅，要跑哪些測試請在 brief 提出，由使用者在關卡①決定。完整測試由 GitHub CI 跑。
- 本倉長期分支是 beta 與 master。PR 一律開到 beta，並附一個 changes/ 小檔，不改 .dkbo/VERSION 與 CHANGELOG.md。
