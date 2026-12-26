# cidedupe-it 報告（波 1）
## 做了什麼
- `tools/ci-dedupe`（新）：判斷同一個 git tree 的整套 bats 跑過了沒，寫 `suite=skip|full` 到 `$GITHUB_OUTPUT`，理由印在 log，永遠 exit 0。只在「push 到 master」與「本倉 release/*、hotfix/* 到 master 的 PR」查詢，其他一律 full、不呼叫 gh。每次呼叫 gh 都包 `timeout`：15 秒 × 最多 6 次 = 90 秒。
- `ci.yml`：test job 加 `actions: read`、判斷步驟（`id: dedupe`，`continue-on-error`、`timeout-minutes: 2`）、整套步驟加上「不是明確 skip 才跑」、記號步驟「整套 bats 跑完且全綠」；shellcheck 清單加新腳本。
- 測試：57（新，21 條）、54（+3 條）、37（清單與步驟抽取）。
- 文件：`changes/README.md`、小檔；README.md 與 README.en.md 各改 shellcheck 清單與 CI 說明一行（依 process.md 12:59 的裁決）。

### 改到的既有斷言（新舊對照）
| 檔 | 舊 | 新 |
|---|---|---|
| 54「往正式版的路上都跑整套」 | test job 剛好 1 個 `if` | 剛好 2 個（整套、記號），另加 job 層 0 個 |
| 54 同上 | `      - if: >-` | 限定在 `id: bats` 那一步裡的 `        if: >-`；五個條件與 BASE 也改在那一步裡找（原本是整個 job） |
| 54 同上 | 沒有 beta 的斷言 | 新增：手動執行那項排除 beta，且整套步驟只提到 beta 一次 |
| 37 `ci_test_script` | 抽出 test job 所有 `run:` | 只抽 `id: bats` 那一步；另要求整個 job 剛好一處跑 `tests/run.sh`，抽出的內容也要有它 |
| 37 `sc_targets` 與涵蓋清單 | 沒有新腳本 | 加 `tools/ci-dedupe` |

| 37 `run_ci_test_step` | 從整個 test job 取 `shell:` | 只從 `id: bats` 那一步取；另要求取出的步驟內容有 `tests/run.sh` |

37 實跑步驟的三條測試本身沒改。
### 返工（review 波 1）
| 意見 | 根因 | 改法 |
|---|---|---|
| a Important 1 | 中文把「不重跑」接在整串分支後面，讀成每種都會跳過 | README.md 改成「其中只有 `master` 與到 `master` 的 PR…不重跑」；英文原本就對，沒動 |
| a Minor 1 | full 的理由一律用「照跑整套」開頭，但 beta 等情況下一步不跑整套 | 改成「不跳過：」，57 的 `full` 跟著改 |
| a Minor 2 | 小檔漏寫 | 補上 PR 在分支那次正在跑時也會跳過 |
| a Minor 3 | 報告漏列 | 上面的對照表已補 |
| b Minor 2 | 只查成功的紀錄，看不到後來的失敗 | 多查一次 `status=failure`：同 tree 有一樣新或更新的失敗就不認那筆成功；欄位缺漏或查詢壞掉都照跑。次數上限仍是 6，仍是 90 秒 |
| b Minor 3 | `master` 那列沒寫是推送 | 改成「推送到 `master`」，手動執行那列註明含 `master` |

b Minor 1 依裁決不修。

### 第二次返工（a 複看的新 Minor）
根因：失敗紀錄用「repo 等於本倉」一次篩掉不相關的，缺 `head_repository` 的也一起被當成別的 repo 略過，結果是 skip。
改法：先篩 ci.yml 的 `push`／`workflow_dispatch`，再檢查 `head_repository.full_name` 是字串，不是就照跑，最後才比 repo。PR 的 run 在檢查之前就濾掉，所以 fork 刪掉後的 null 不影響。57 加兩條，小檔改成 +24。
## 測試
- 測試閘（brief 那一條原樣）：exit 0，328 條 ok（第二次返工後重跑）、0 條 not ok；9 條 skip 都是既有的「小檔已在出版時合成」，37 沒有被 skip。
- `shellcheck tools/ci-dedupe`：零警告。
- `git diff bbdb447 -- .github/workflows/publish.yml .github/workflows/prepare-release.yml`：空；`tests/run.sh`、`tests/helpers.bash`、`tests/stub/` 也零差異。
- 改壞檢查：在 /tmp 的複本把腳本與 ci.yml 各改壞一處，共 15 種（拿掉 tree、repo、workflow、event、conclusion、status、記號、分支、sha、fork 等條件），每一種都有測試變紅。第一輪「拿掉 status」沒有紅，補一條反例後變紅。
- 真實 API 唯讀試跑過，GitHub Actions 上真的跳過仍未驗證：用 0.23.0 的 master commit f36e348 跑腳本（返工後重跑，含失敗紀錄的查詢），輸出 full，理由是同 tree 有成功紀錄但沒有記號，符合預期。
- 整套 `tests/run.sh` 沒有跑，照 brief 只跑測試閘。
### 紅
第二次返工：
```
$ tests/run.sh tests/unit/57_ci_dedupe.bats          # 先加測試，腳本還沒改
not ok 9 失敗紀錄（push、workflow_dispatch）看不出是哪個 repo → 照跑（head_repository = null 時輸出 suite=skip）
```
另一條（PR 的 null 不影響）是防改過頭，舊腳本本來就過；把「先篩 push／dispatch」拿掉，它會變紅。

第一次返工：
```
$ tests/run.sh tests/unit/57_ci_dedupe.bats          # 先改測試，腳本還是舊的
not ok 6 證據作廢：同一個 tree 有一樣新或更新的失敗 → 照跑…
not ok 8 失敗紀錄查詢壞掉、時間或欄位缺漏 → 照跑
（另有 11 條紅，因為理由開頭改成「不跳過：」）
```
第一次交件：
```
$ tests/run.sh tests/unit/57_ci_dedupe.bats          # 還沒有 tools/ci-dedupe
not ok 1 … not ok 16（16 條全紅）；sed: can't read …/tools/ci-dedupe: No such file or directory
$ bats -f 'ci.yml' tests/unit/54_shard.bats          # 新的 54 對 bbdb447 的 ci.yml，在 /tmp 的 git archive 複本
ok 1 ci.yml 的分片編號 1..N 與分母一致
not ok 2 ci.yml 往正式版的路上都跑整套 bats，跳過的是步驟不是 job
not ok 3 ci.yml：只有 ci-dedupe 成功且明確輸出 skip 才跳過整套；那一步壞掉不會紅，也不會拖住
not ok 4 ci.yml：整套記號只在整套那一步成功時才有，精簡版不算
not ok 5 ci.yml：權限只有 test job 多 actions: read；publish 與 prepare-release 的接線沒變
$ tests/run.sh tests/unit/37_shellcheck.bats         # 兩份 README 還沒加新腳本
not ok 5 README.md 與 README.en.md 的 shellcheck 清單與 sc_targets 同一個集合
```
57 的紅是因為腳本不存在；54 是事後補取的。
### 綠
```
$ tests/run.sh tests/unit/57_ci_dedupe.bats          # 第二次返工後
ok 1 … ok 21
$ tests/run.sh tests/unit/54_shard.bats
ok 1 … ok 13
$ tests/run.sh tests/unit/37_shellcheck.bats
ok 1 … ok 8（shellcheck 在 PATH，沒有 skip）
```
## 自我審查
- 返工的改壞檢查 4 種（一樣新不算作廢、只看第一筆失敗、不比 tree、不查 tree 欄位），每種都有測試變紅。
- 除錯紀錄：第一次實作後 57 的 1、2、11、16 紅。根因是 `MARK=` 那行後面接了註解，測試的 sed 取不到名稱，假回應的記號變成空字串。註解移到上一行就過；反例在 `MARK` 有值之後全部重跑過。
- 手動對 master 執行 `ci`：照跑整套、不查詢（AC1 只寫 push；這樣人想重跑時有辦法）。
- 候選超過查詢上限時照跑（master 最多看 4 次 run，PR 最多 3 次）。
- 只重跑失敗的那幾份時，若 API 沒列全四份就照跑，不會誤放。
- 測試的假回應照真實 run 的欄位，但只留用得到的，不是整份原文。
## 疑慮
- 失敗紀錄只看最近 100 筆，而且照 brief 只認 `conclusion=failure`；取消與逾時（`timed_out`）不會讓證據作廢。
- **未驗證**：GitHub 上真的跳過。要等下次發正式版；目前沒有任何 run 帶記號，只驗到「不該跳過時不跳過」。
- PR 因分支那次正在跑而跳過時，PR 會先綠；分支那次之後紅了，PR 不會變紅。master 仍會照跑整套擋住發布，說明已寫進 `changes/README.md`。
