# lightroute-backend-misc 報告（波 1）
## 做了什麼
- AC12：`backend`、`frontend` 的 M 改 `opus/low`，`roles/README.md` 同步；init、add-role 篇寫明 dev 角色的建議值。`kinds/claude.sh` 沒動。
- AC13：PROTOCOL、run、plan 篇、三個角色檔寫明「續用原本那位」「員工只跑相關測試檔」「整枝評議裁定後、合併前領導跑一次整套」；切片預設文字（`lib/brief.sh`）與 `templates/brief.md` 改成同一個意思。
- AC14：`tests/run.sh --parallel [N]`。沒跑完時 stdout 另印 `Bail out!`，`dk-known-red` 才不會把殘缺的結果當成跑完。
- AC15：`CLOUD.md` 預設子代理、兩個原因、範本多一行、驗證到哪裡。
- AC16：`dk-task-close` 寫自由文字的五處 `awk -v` 都改走 `ENVIRON`。剩下的 `awk -v row=` 是單行的 repo 名與 sha，不用改。
- AC17：README 三份、PROJECT.md、`changes/2026-12-27-lightroute.md`。
## 測試
### 紅
```
tests/run.sh tests/unit/12_task_close.bats -f '時間表多行'
not ok 2 mawk（反斜線被解讀）／not ok 3 original-awk（newline in string，結案中斷）／not ok 4 busybox awk
tests/run.sh tests/unit/54_shard.bats -f 'parallel'
not ok 1–5（5 條全紅）
tests/run.sh tests/unit/25_docs_lightroute.bats
not ok 1–6（6 條全紅）
```
### 綠
```
tests/run.sh tests/unit/12_task_close.bats      127 條無紅（gawk 那條 skip）
tests/run.sh tests/unit/54_shard.bats           18/18
tests/run.sh tests/unit/25_docs_lightroute.bats 6/6
tests/run.sh tests/unit/<檔>，逐檔跑：25_docs_* 全部、04、10、15、18、24、41、42 無紅
07_spawn：整檔 72 條紅 1 條（--model 那條的舊期望值），改好後只重跑 -f 'model|effort' 13 條全綠，沒有再跑整檔
shellcheck -x tests/run.sh .dkbo/bin/dk-task-close .dkbo/lib/brief.sh   零警告
```
## 自我審查
- 改了輸入的既有測試（M 檔已是 opus/low，照舊的輸入會測不出「有換」）：`07_spawn` 三條（`--model opus`→`sonnet` 兩條、`--effort low`→`high` 一條）、`25_docs_tierstats` 一條（frontend-cart 換成 `sonnet/high`，才會跟 backend 分成兩列）。檢查沒有減少。
- `25_docs_policy` 一條原本斷言「完整測試只在送 DONE 前跑一次」，跟 AC13 相反，改成斷言新規則。
- `--parallel` 另在暫存副本用真的 bats-core 跑 4 檔 49 條（含一條故意紅）：exit 1、編號連續、清單正確。沒有用它跑過真的整套。
## 疑慮
- gawk 沒實測：容器沒裝，那條 skip。macOS 內建 awk 也沒實測，用同源的 original-awk 代替。
- `37_shellcheck` 我跑的時候 shellcheck 還沒裝（skip）；裝好後只掃了我改的三支，沒重跑整檔。
- `CLOUD.md` 寫的是 Agent 工具與 `SendMessage` 在雲端未驗證（照 process 13:55 的 ruling）。領導之後若實測到，要更新那一行。
- 小檔的測試數 +73 是寫的當下數的；light、subs 之後若再加測試要重數。
