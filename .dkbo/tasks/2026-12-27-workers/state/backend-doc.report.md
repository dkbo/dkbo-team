# workers-backend-doc 報告（波 2）
## 做了什麼
- AC14 三份 README 各加一節「派員工的方式」：怎麼選、差別對照表；`.dkbo/README.md` 另有第一次使用步驟與完整限制，每條能力標明官方文件、實測或未驗證。
- 新檔 `.dkbo/skills/run/subagents.md`：子代理模式的領導做法（照抄 Agent／SendMessage／TaskStop、每次 `--relay`、停人、`/clear` 後接回）。另開一檔是因為 run 篇（60/60 行）與 plan 篇（25/25 行）已到測試的行數上限，兩篇只在既有行內指過去。
- plan、run、brain、init 篇與 LEADER、PROTOCOL、CLOUD、PROJECT、ENTRY 補上子代理模式。run 篇第 0 步特別寫明子代理模式不要結束 turn。
- `changes/2026-12-27-workers.md`、`tests/unit/25_docs_workers.bats`（8 條）。
- qa 的實測（qa.report.md）已補進限制段：`/clear` 後舊 id 續不了、停掉的叫得回、信任詢問預設停在 No 等。
## 測試
### 紅
`tests/run.sh tests/unit/25_docs_workers.bats` → 8 條紅 7 條
```
not ok 1 workers AC14: 三份 README 都有一節講怎麼選，寫出設定鍵與臨時改的旗標
# README.md 沒有這一節
```
第 5 條（文件教的旗標真的在腳本裡）查的是波 1 已有的東西，一開始就是綠的。第 3、4 條後來為實測結果加的斷言，是跟文件一起改的，沒有單獨取紅。
### 綠
`tests/run.sh tests/unit/25_docs_workers.bats` → 8/8
```
1..8
ok 1 workers AC14: 三份 README 都有一節講怎麼選，寫出設定鍵與臨時改的旗標
```
### 既有測試
`tests/run.sh tests/unit/<檔>.bats` 逐檔（過／總數）：04_docs 10/10、25_docs_autoq 8/8、25_docs_boss 14/14、25_docs_clearchore 10/10、25_docs_cloudchief 11/11、25_docs_hubagents 6/6、25_docs_lanes 12/12、25_docs_parallel 9/9、25_docs_policy 28/28、25_docs_prflow 7/7、25_docs_shipci 10/10、25_docs_tier 3/3、25_docs_tierstats 12/12、25_docs_titlerc 7/7、25_docs_workers 8/8、25_docs_wsrepo 19/19、21_version 6/6、23_leader_kind 12/12、33_repos 25/25、35_test_hygiene 5/5、42_changelog_release 24/24。

21_version 第 2 條中途因我寫進 2.1.292 而紅（起點綠）；領導把該檔劃給我後，只在例外清單加了 292，斷言沒放寬，重跑 6/6。沒有跑整套（由領導跑）。
## 自我審查
- 文件教的指令對過波 1 的程式；新檔與小檔有測試查 email、session 連結、家目錄路徑。
- init 篇原本寫「十四鍵」，加鍵後改成「下列各鍵」，免得數字再過期。
## 疑慮
- 沒有測到、文件寫「未驗證」的：權限詢問的樣子、預設環境的巢狀、在雲端 session 用子代理模式跑完一個任務。
- changes 的測試條數（+76）是照現在的檔算的，59、60、61 再加條數要一起改。

## 返工（waves/2.fix.md）
根因：限制段有幾句照需求與推想寫，沒有逐句對腳本的實際輸出（`dk-metrics`、`dk_sub_type`、`install.sh`、`dk-resume`）。
- 第 1 項：`run_in_background` 那句先前已在 `subagents.md`，這次只補斷言。
- 第 2 項／M6：PROJECT.md 補 `61_workers_e2e`。
- 第 3 項／M7：寫明 `dk-brief-review` 沒有 `--effort`，要改就改 `roles/reviewer.md` 檔位，不手改呼叫。
- M2：沒有 guard.log 時 `dk-metrics` 印「—（無紀錄）」。M3：`dk-spawn` 只看檔案在不在，Agent 工具說沒有 `dkbo-worker` 就重開 session（讀碼，沒實跑）。M4：定義檔被 `install.sh` 忽略的專案不用 commit。M5：`dk-resume` 仍會標 `TIMEOUT?`。
- 紅：`tests/run.sh tests/unit/25_docs_workers.bats` → `not ok 7 workers 波 2 審查：文件的說法跟腳本一致`，`缺：「—（無紀錄）」`
- 綠：同一指令 9/9；04 10/10、21 6/6、其餘 25_docs_* 全過。changes 的測試條數改為 +77。
- `25_docs_workers.bats` 也改了，結波可能記 `review-drift`，差異包要重打。
