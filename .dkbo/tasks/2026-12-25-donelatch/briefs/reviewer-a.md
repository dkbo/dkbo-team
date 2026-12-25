# 完成通知不漏接 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/user/dkbo-team/.dkbo/tasks/2026-12-25-donelatch/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-25-donelatch/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend(L)

## 全域約束（全文，逐條當硬要求檢查）
bash 3.2+，不得使用 bash 4 語法；不新增依賴；比對內容一律用 `cksum`，不用 mtime；shellcheck 零警告（這台沒裝，由 GitHub CI 判，report 要寫明沒在本機跑）
既有測試不刪、不放寬、不改斷言；新測試只加在 `tests/unit/06_msg.bats`（dk-msg 這一側）與 `tests/unit/09_watch.bats`（守望與端到端），用 `tests/stub` 的假 herdr，不真的 sleep 超過 2 秒
本機原本就紅、不是本任務造成也不准去改的：`26_watch_events.bats`「dk-task-close 兩條都收，訂閱器不會變成沒人管的常駐行程」（容器不回收殭屍行程）；`09_watch.bats`「AC18: 中文命中行（>160 bytes）…」與「AC5: 三個上限…」在沒有 UTF-8 locale 時紅，加 `LC_ALL=C.UTF-8` 就綠
process.md 不新增行首 token；`.blocked/` 裡新增的標記或欄位，舊任務沒有它時行為照舊、不得報錯
`skills/run/SKILL.md` 維持 ≤60 行（現 60），改寫既有句子收進去；文案是繁體中文；本倉是 public，不寫下游專案名
不改 `.dkbo/VERSION` 與 `CHANGELOG.md`，條目寫進 `changes/2026-12-25-donelatch.md`（格式見 `changes/README.md`）；PR 開到 `beta`
例外：本任務的成員可以修改 `.dkbo/` 底下劃給自己的檔（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用）
測試：過程只跑相關檔；交件前跑「測試閘」那一條指令，不在這台跑整套（原因見 request.md 的環境事實），整套由 GitHub CI 跑
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`

## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-25-donelatch/state/reviewer-a.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
