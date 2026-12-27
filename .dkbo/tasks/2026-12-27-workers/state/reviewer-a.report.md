# workers-reviewer-a 報告（波 3）
對象：11:30 的 `waves/3.diff`（5 檔）。Important 0 條，Minor 0 條。前幾波報告附在最後。

## 規格合規
| 3.fix.md | 判定 | 依據 |
|---|---|---|
| I1 沒有 herdr 時的 kind 偵測 | ✅ 候選改取 `kinds/*.sh`，仍只留裝了的；有 herdr 時走原來那一行，沒改 | `.dkbo/lib/kinds.sh:27-31`，測試 `tests/unit/60_workers_disp.bats:265` |
| M1 文件補多 repo 只看主 repo | ✅ 與程式相符：`dk_main_sums` 只看 `DK_PROJECT_ROOT` | `.dkbo/README.md:243`、`.dkbo/lib/prompt.sh:86` |
| M2 多 repo 加子代理模式的 bats | ✅ 從 dk-task-new 走到 main 與 api 都合併，並斷言沒人找 herdr | `tests/unit/61_workers_e2e.bats:165` |
| changes 條數 | ✅ +79（37＋31＋2＋9），與 `grep -c '^@test'` 相符 | `changes/2026-12-27-workers.md:6` |

驗收標準：
- AC5 ✅：61 兩條都過；整枝評議指出的 `/dkbo-init` 第 1 步缺口已補。
- AC13 ✅：程式沒改，限制已寫進文件。
- AC14 ✅：25_docs_workers 9/9。init 篇第 1 步在沒有 herdr 時走得通了。
- AC16：多窗格走的那條路沒改，03 全過；這一波沒有整套結果，仍待領導核對。
- AC1–AC4、AC6–AC12、AC15 ✅ 沿用整枝評議，這一波沒有動到。

全域約束：
- ✅ 5 個檔都在 backend-disp 的所有權內，沒碰「不改」清單。
- ✅ 新增行沒有 email、session 連結、家目錄路徑。
- ✅ shellcheck：37 號檔 8/8，沒有 skip。
- ✅ 既有測試的斷言沒有改，只新增兩條。

## Important
無。

## Minor
累積的 Minor：切片沒有列出，本波不逐條判；整枝評議的 M1、M2 這一波都已修。

新的：無。

## 測試
在 `/tmp` 的快照副本跑 `tests/run.sh tests/unit/<檔>.bats`，全過：03 28/28、25_docs_workers 9/9、37 8/8、60 31/31、61 2/2。
另把副本的 `kinds.sh` 換回 b850633 的版本，跑 `tests/run.sh -f '整枝 I1' tests/unit/60_workers_disp.bats`：如預期變紅，紅在 `:273` 的 `[ "$output" = claude ]`。
沒跑：整套、所有權內其他既有測試檔（backend-disp 回報全過）、真的 `/dkbo-init`。
### 紅
不適用: 審查不寫程式
### 綠
不適用: 審查不寫程式

## 自我審查
- 讀過 init 與 add-role 兩篇呼叫 `dk_kinds_available` 的步驟，修法對兩處都有效。

## 疑慮
- M2 的測試略過計畫審查、波審查與整枝評議，所以多 repo 的 `dk-review-pack`／`dk-review` 在子代理模式仍沒有 bats（backend-disp 報告已寫明）。3.fix.md 只要求走到合併，不算缺漏。

---
## workers-reviewer-a 報告（整枝評議）
對象：11:17 的 `waves/task.diff`（47 檔，自 3a340c1）。Important 1 條，Minor 2 條新的。各波舊報告附在最後。

### 規格合規
| AC | 判定 | 依據 |
|---|---|---|
| AC1、AC2、AC3、AC4 設定與凍結 | ✅ | `.dkbo/bin/dk-task-new:8-28`、`.dkbo/lib/workers.sh:6-14`、`.dkbo/lib/common.sh:122`；59 全過 |
| AC5 無 herdr 端到端 | ✅ | `tests/unit/61_workers_e2e.bats`，重跑 1/1。條文只列 dk-task-new 之後；之前的 `/dkbo-init` 有洞，見 I1 |
| AC6 綁定 | ✅ | `.dkbo/lib/workers.sh:19-24`、`.dkbo/bin/dk-resume:10-12` |
| AC7 `--run` | ✅ | `.dkbo/bin/dk-leader:123-173`；另外探測「分支已存在」：失敗後還原乾淨，重跑成功 |
| AC8 dk-spawn | ✅ | 60 全過 |
| AC9 只支援 claude | ✅ | `.dkbo/bin/dk-brief-check`、`dk-spawn`、`lib/review.sh` 各來源都擋，沒有自動換 |
| AC10 dk-msg | ✅ | 60 全過；計畫審查續看也探測過，印得出 SendMessage |
| AC11 結波、結案、resume、watch | ✅ | 59、60、61 |
| AC12 員工定義與 guard | ✅ | 14、59、60 |
| AC13 主樹偵測 | ✅ | `.dkbo/bin/dk-wave-open:107`、`.dkbo/bin/dk-wave-close`；多 repo 只看主 repo，見 M1 |
| AC14 文件 | ✅ 條文列的限制都有 | init 篇有一步在沒有 herdr 時走不通，見 I1 |
| AC15 實跑 | ✅ 依 qa 報告，我沒重跑 | 權限詢問、預設環境的巢狀沒測，文件標了未驗證 |
| AC16 多窗格不變 | ✅ | 領導的整套結果 w4：2044 過、8 紅，8 條都在起點的 9 條紅裡，零新紅。w4 之後只動了文件、25_docs_workers 與 61，後兩個我在最終版重跑過 |

全域約束：
- ✅「不改」清單的檔對 04a619a 沒有差異。
- ✅ 新增行沒有 email、session 連結、家目錄路徑（唯一命中是測試自己的比對樣式）。
- ✅ shellcheck 0.12.0：37 號檔 8/8，沒有 skip。

### Important
#### I1 沒有 herdr 的機器跑 `/dkbo-init`，第 1 步偵測不到任何 AI CLI
- 位置：`.dkbo/lib/kinds.sh:25-33`（`dk_kinds_available`），由 `.dkbo/skills/init/SKILL.md:10` 與 `.dkbo/skills/add-role/SKILL.md:10` 呼叫。
- 原因：候選清單只從 `herdr agent start --help` 的輸出取；沒有 herdr 就是空的，不看 `claude` 裝了沒。
- 重現：PATH 拿掉 herdr、放一個可執行的 `claude`，跑 init 第 1 步那行指令：exit 0，輸出空白。
- 影響：README 的安裝步驟是 `install.sh` 之後跑 `/dkbo-init`（`README.md:80`）。init 第 2a 步又要求「只列第 1 步可用且已登入者」，跟同一句新加的「沒有 herdr 就用 claude」矛盾。照文件第一次裝子代理模式的人會被告知沒有可用工具；第 3 步的 `DK_REVIEW_KINDS` 也只列可用者。61 直接寫設定檔，沒走 init，所以測不到。
- 建議：`command -v herdr` 找不到時，候選改用 `.dkbo/kinds/*.sh` 的檔名，再照舊用 `command -v` 過濾；有 herdr 時行為不變。補一條 `no_herdr` 的測試。

### Minor
累積的 11 條，**沒有一條必須在 merge 前修**：6 條已經修掉、5 條可留。
- `--agent` 對上一輪 done 的人不印 TaskStop：已修（`.dkbo/bin/dk-wave-close:13`）。
- 沒綁 id 重派不提醒：已修（`.dkbo/lib/prompt.sh:75`）。
- `--force` 先 commit、TaskStop 只印出來：可留。腳本停不了子代理，輸出與文件都寫了先停人（`.dkbo/bin/dk-wave-close:241`、`.dkbo/README.md:242`）。
- 清空 relay 沒拿鎖：已修（`.dkbo/bin/dk-wave-close:245`）。
- git status 失敗時誤報：已修（`.dkbo/lib/prompt.sh:86-92`）。
- 有舊版 herdr 時 install 擋子代理模式：已修（`.dkbo/install.sh:12-14`）。
- 子代理模式的提示仍寫開 tab：已修（`.dkbo/bin/dk-wave-open:14`）。
- dk-ws upgrade 不認得 `.claude/agents`：可留，記 BACKLOG。dk-ws 在「不改」清單，文件已寫要自己提交（`.dkbo/README.md:245`）。
- 員工裸跑 dk-msg 同事被當成領導：可留。已寫明（`.dkbo/README.md:240`），包裝腳本是正路。
- 剛送 BUG 時舊 done 放行結波：可留。已寫明（`.dkbo/README.md:242`）。
- run.lock 空檔沒刪：可留（`.dkbo/bin/dk-leader:168`）。

新的：
- M1 `.dkbo/bin/dk-wave-open:107`、`.dkbo/lib/prompt.sh:86`：多 repo 任務只比主 repo 的主樹。探測時在 `api` 的主樹（不是 worktree）多放一個檔，結波沒有警告。AC13 條文只講主樹，所以不算違反；建議在 `.dkbo/README.md:243` 補一句「多 repo 只看主 repo」。
- M2 多 repo 加子代理模式沒有 bats。我用三個 repo 探測，從開任務到合併都成功，提示檔的工作區與 worktree 路徑也對；建議把它補成一條測試，或記 BACKLOG。

### 測試
在 `/tmp` 的 worktree 快照副本跑 `tests/run.sh tests/unit/<檔>.bats`，全過：04 10/10、14 25/25、21 6/6、23 12/12、25_docs_workers 9/9、37 8/8、43 16/16、59 37/37、60 30/30、61 1/1。
另寫 4 個探測（不進版控）：無 herdr 的 kind 偵測（I1，重現）、`--run` 失敗還原、多 repo 全程、計畫審查續看。
沒跑：整套（引用領導的 w4）、真的 Claude Code。
#### 紅
不適用: 審查不寫程式
#### 綠
不適用: 審查不寫程式

### 自我審查
- I1 是既有函式，但本任務才開始承諾沒有 herdr 也能用，所以列 Important。

### 疑慮
- 修 I1 會動 `lib/kinds.sh`（backend-disp 的檔），要開修復波；多窗格走有 herdr 的那條路，不受影響。

---
### workers-reviewer-a 報告（波 2，複看）
對象：11:07 重打的 `waves/2.diff`（17 檔，摘要與 worktree 現況相同）。`2.fix.md` 各項都修好，沒有引出新問題。第 1 輪原文留在後面。

#### 規格合規
第 1 輪的判定不變：AC5、AC14、AC15 ✅；AC16 仍待領導結波時的整套。

| 2.fix.md | 判定 | 依據 |
|---|---|---|
| doc 1 沒有 `run_in_background` 就略過 | ✅ | `.dkbo/skills/run/subagents.md:13` |
| doc 2 測試清單補 61 | ✅ | `.dkbo/PROJECT.md:9` |
| doc 3 `dk-brief-review` 沒有 `--effort` | ✅ 與程式相符：kind 同角色檔時用角色檔的檔位（`.dkbo/bin/dk-spawn:56`） | `.dkbo/README.md:237`、`.dkbo/skills/run/subagents.md:16` |
| doc 4：M2 guard 顯示「—（無紀錄）」 | ✅ | `.dkbo/README.md:239` |
| doc 4：M3 session 沒重開時不警告 | ✅ | `.dkbo/README.md:238`、`.dkbo/skills/run/subagents.md:18` |
| doc 4：M4 被 gitignore 的專案不用 commit | ✅ | `.dkbo/README.md:208,245`、`changes/2026-12-27-workers.md:5` |
| doc 4：M5 `TIMEOUT?` | ✅ | `.dkbo/README.md:230` |
| disp M1 員工側的 herdr 呼叫 | ✅ 我重做變異：員工發訊時多一個被吞掉的 herdr 呼叫，61 變紅在 `:162`；沒有變異時 1/1 | `tests/unit/61_workers_e2e.bats:23-28` |

新加的測試（`tests/unit/25_docs_workers.bats:66`）守住上面的文件說法；`changes` 的條數改成 +77，與實際相符。兩輪之間變動的 7 個檔都在所有權內。

#### Important
無。

#### Minor
無新的；第 1 輪的 M1–M7 都已修。

#### 測試
在 `/tmp` 的快照副本跑 `tests/run.sh tests/unit/<檔>.bats`，全過：61 1/1、25_docs_workers 9/9、21 6/6、04 10/10、42 24/24、35 5/5、25_docs_policy 28/28。變異版的 61 如預期變紅。
沒跑：整套、其餘 25_docs_*（backend-doc 回報全過）。
##### 紅
不適用: 審查不寫程式
##### 綠
不適用: 審查不寫程式

#### 自我審查
- 逐行比過兩輪快照的差異，沒有只看修正說明。

#### 疑慮
無。

---
#### workers-reviewer-a 報告（波 2）
對象：10:57 的 `waves/2.diff`（17 檔，與 worktree 逐檔相同）。Important 0 條，Minor 7 條（2 條是 `2.fix.md` 已排的）。波 1 報告附在最後。

##### 規格合規
這一波交的是 AC5、AC14、AC15、AC16；其餘沿用波 1 的判定，產品腳本這一波沒改。

| AC | 判定 | 依據 |
|---|---|---|
| AC1–AC4、AC6–AC13 | ✅ 沿用波 1 | qa 逐條重驗，AC4、AC13 只有 bats 證據 |
| AC5 無 herdr 端到端 | ✅ | `tests/unit/61_workers_e2e.bats:62` 起照條文順序走到合併，我重跑 1/1；偵測有缺口，見 M1 |
| AC14 文件 | ✅ | 條文列的檔與限制逐項都有。主要說法對過腳本，不準的列在 M2–M5；雲端只寫「未驗證」 |
| AC15 實跑 | ✅ 依 qa 報告，我沒重跑 | 有 process.md 節錄與四位的 model 對照。權限詢問、預設環境的巢狀沒測，有寫原因，文件也標未驗證 |
| AC16 多窗格不變 | 待領導結波時的整套 | 波 1 版整套零新紅（引用）；這一波只改文件與測試，我跑的 23 個檔全過 |

AC15 補充：reviewer-p1 的 process.md 記 medium、實際是 low，因為領導手改了呼叫。條文只要求 model 同系列，所以仍算過。

全域約束：
- ✅ 改動都在所有權內；`21_version.bats` 經領導劃給 backend-doc，只在例外清單加 292，斷言沒放寬。「不改」清單的檔對 04a619a 沒有差異。
- ✅ 差異包新增行沒有 email、session 連結或家目錄路徑（唯一命中是測試自己的比對樣式）。
- ✅ shellcheck：37 檔 8/8。

##### Important
無。

##### Minor
切片的「累積的 Minor」是空的，沒有要逐條判的。以下都不擋結波；M2–M5 是文件與實際不符，建議跟 `2.fix.md` 一起改。

- M1 `tests/unit/61_workers_e2e.bats:24`：員工用 `env -i` 跑，`:11` 的 `command_not_found_handle` 傳不進去，所以員工那條路上被吞掉的 herdr 呼叫抓不到。我在副本的 `dk-msg` 加一行只在員工發訊時跑的 `herdr pane list … || true`，61 仍然是綠的。目前程式沒有這種呼叫（60 用假 herdr 守著），缺的是這條測試；backend-disp 報告說「吞掉的也抓得到」只對領導那一側成立。修法：`as()` 多帶 `MISSING_LOG` 與匯出的函式。
- M2 `.dkbo/README.md:239`：寫 `dk-metrics` 的「guard 擋下」因此是 0，實際印「—（無紀錄）」（`.dkbo/bin/dk-metrics:121,361`，沒有 guard.log 時）。
- M3 `.dkbo/README.md:238`：寫「讀不到定義檔時 `dk-spawn` 改用 `general-purpose`」。`dk-spawn` 只看檔案在不在（`.dkbo/lib/prompt.sh` 的 `dk_sub_type`）；檔案剛裝好、session 還沒重開時，它照印 `dkbo-worker`、不警告。`.dkbo/skills/run/subagents.md:18` 也只教了有警告的情況，建議補一句：Agent 工具說沒有 `dkbo-worker` 就重開 session。讀碼判斷，沒實跑。
- M4 `.dkbo/README.md:245`、`:208`、`changes/2026-12-27-workers.md:5`：叫人自己 commit `dkbo-worker.md`。多 repo 產品，或本來就忽略 `.claude/skills/` 的專案，`install.sh:69-72` 會把它加進 `.gitignore`，不用也不能直接 commit，每台跑 `install.sh` 就有。補一句例外即可。
- M5 `.dkbo/README.md:230`：寫 `DK_REVIEW_TIMEOUT_MIN` 不起作用，但 `dk-resume` 仍用它在逾時的審查員後面印 `TIMEOUT?`（`.dkbo/bin/dk-resume:111`）。改成「不會主動提醒，只有 `dk-resume` 會標」較準。
- M6 `.dkbo/PROJECT.md:9`：測試清單缺 `61_workers_e2e`（`2.fix.md` 第 2 項，還沒改）。
- M7 `.dkbo/README.md:237`：還沒寫 `dk-brief-review` 沒有 `--effort`（`2.fix.md` 第 3 項，還沒改）。第 1 項（沒有 `run_in_background` 就略過）已經在差異包裡。

##### 測試
在 `/tmp` 的 worktree 快照副本跑 `tests/run.sh tests/unit/<檔>.bats`，23 檔全過、零紅：
- 61 1/1、25_docs_workers 8/8、21 6/6、04 10/10、14 25/25、23 12/12、35 5/5、37 8/8、42 24/24，以及其餘 14 個 25_docs_*。
- 變異一次（見 M1）：61 沒有變紅。
- `changes` 寫的 +76 條與四個檔的 `@test` 數相符。
- 沒跑：整套、59、60（產品腳本沒改）、真的 Claude Code。
###### 紅
不適用: 審查不寫程式
###### 綠
不適用: 審查不寫程式

##### 自我審查
- 官方文件的說法只對過 request.md 的事實段，沒有另外上網查。

##### 疑慮
- 文件之後照 `2.fix.md` 再改，結波會記 `review-docs`；若連 M1 一起改測試檔，會變成 `review-drift`，要補看。

---
##### workers-reviewer-a 報告（波 1，第 3 輪複看）

對象：10:14 重打的 `waves/1.diff`（30 檔，與 worktree 逐檔相同）。`1.fix2.md` 兩項與 48_ws 回歸都修好了，Important 0 條。前兩輪原文留在後面。

###### 規格合規
前兩輪判 ✅ 的 AC 與全域約束仍成立。

| 項 | 判定 | 依據 |
|---|---|---|
| N1 dk-pending 吞掉多窗格任務的通知 | ✅ 只看題目所屬的任務；`--task -` 照常通知 | `.dkbo/bin/dk-pending:66`；59:451 涵蓋明寫子代理、沒寫、明寫多窗格、`-` 四種 |
| a.M7 `--agent` 關人時的待轉訊息 | ✅ 逐則印出並清掉，別人的不動，用同一把 `relay.lock` | `.dkbo/bin/dk-wave-close:19-27`；60:257 |
| 48_ws 第 1 條回歸 | ✅ 多 repo 產品，或本來就忽略 `.claude/skills/` 的專案，把員工定義加進 `.gitignore`；重跑不重複加 | `.dkbo/install.sh:69-72`；59:476；48 整檔 56/56 |

AC16：第 2 輪的 N1 已解除，我跑的檔裡沒有新的紅。整套對照由領導核對。

###### Important
無。

###### Minor
- M9 `dk-ws upgrade` 不認得 `.claude/agents/`：`.dkbo/bin/dk-ws:475` 只看 `.dkbo`、`.claude/skills`、`.agents` 與三個入口檔。單 repo 且沒忽略 skills 的產品升級後，新裝的 `dkbo-worker.md` 會留成未追蹤檔，不進升級的 commit；升級失敗還原時也不會移除。讀碼判斷，沒實跑。dk-ws 在本任務「不改」清單，建議記 BACKLOG。
- 第 2 輪的 M7 已修；M5、M6、M8 與第 1 輪的 M2–M4 仍在，都不擋結波。

###### 測試
在 `/tmp` 的快照副本（3a340c1 加新差異包）跑 `tests/run.sh tests/unit/<檔>`：
- 全過：37 8/8（用領導給的 shellcheck，沒有 skip）、43 16/16、48 56/56、59 37/37、60 30/30（分兩份跑）。
- 14：24 過 1 紅（第 11 條），同前兩輪，是副本缺 `tasks/INDEX.md`，起點副本也紅。
- 這一輪沒重跑：08 與端到端探測、整套、真的 Claude Code。08 由 backend-disp 回報 47/47。

####### 紅
不適用: 審查不寫程式
####### 綠
不適用: 審查不寫程式

###### 自我審查
- 兩項修正與回歸都有對應測試，且我親自跑過。

###### 疑慮
- `--agent` 清掉的訊息不會自動轉給替補，領導要自己重送；run 篇要寫到（波 2）。

---
##### 第 2 輪原文（10:03 的快照，已被上面取代）

對象：10:03 重打的 `waves/1.diff`（30 檔，與 worktree 逐檔相同）。`1.fix.md` 各項都修好了；修 a.I1 時引出 1 條新的 Important。第 1 輪原文留在最後。

####### 第 2 輪：規格合規
第 1 輪判 ✅ 的 AC 仍成立，變動如下：
- AC7 ✅：中途被殺後重跑會收掉半成品重切；分支已有 commit 就不動並說明（`.dkbo/bin/dk-leader:124-174`）。
- AC11 ✅：照改過的條文，`--agent` 綁過 id 一律印 TaskStop（`.dkbo/bin/dk-wave-close:13`）。
- AC16：第 1 輪那條紅（23 號檔）已修。但 N1 讓多窗格任務少一次 herdr 呼叫，修掉才算成立。整套對照由領導在跑，我沒有結果。
- 全域約束「子代理模式一律不呼叫 herdr」✅。
- shellcheck ✅：用領導給的 0.12.0 跑 37 號檔，8/8，沒有 skip。

######## 1.fix.md 逐條
| 項 | 判定 | 依據 |
|---|---|---|
| a.I1 dk-pending | ✅ 子代理任務不再叫 herdr，但擋過頭，見 N1 | `.dkbo/bin/dk-pending:65`；59「dk-pending makes no herdr call…」 |
| a.I2 23 號檔鍵數 | ✅ 只動一行 | `tests/unit/23_leader_kind.bats:41`，12/12 |
| b.1 `--run` 中途被殺 | ✅ | `dk-leader` 的 `sub_finished`、`sub_reset` 與 run.lock；59 有 4 條測試 |
| b.2 待轉訊息擋結波 | ✅ 檢查在關人與 commit 之前 | `.dkbo/bin/dk-wave-close:111-118`；60:213 |
| b.3 裸跑 dk-msg | ✅ 照要求的範圍（剩餘缺口見 M5） | `.dkbo/bin/dk-msg` 的 sender＝target 檢查、`--relay --again`；60:223、60:230 |
| b.4 多行訊息 | ✅ | `text` 換行換空白；60:236 |
| a.M1 TaskStop | ✅ `--agent`、`--resume` 都印 | 60:179、60:241 |
| b.Minor 沒綁 id 提醒 | ✅ | `.dkbo/lib/prompt.sh` 的 `dk_sub_stop`；60:241 |
| b.Minor `--force` 寫明先停人 | ✅ 讀碼確認，沒看到專門斷言這句的測試 | `dk-wave-close` 的 `running` 那一行 |
| b.Minor 清 relay 拿鎖 | ✅ 讀碼確認，沒有測試 | 與 dk-msg 同一把 `relay.lock` |
| b.Minor git status 失敗 | ✅ | `dk_main_sums`；60:247 |
| b.Minor dk-wave-open 文字 | ✅ | 60:253 |
| b.Minor 舊版 herdr 的 install | ✅ | `.dkbo/install.sh:12-18`；59 最後一條 |
| backend-core 報告測試段 | ✅ 已補齊，含紅與綠 | `state/backend-core.report.md` |

####### 第 2 輪：Important
######## N1 `dk-pending` 把多窗格任務的通知也吞掉
- 位置：`.dkbo/bin/dk-pending:65`。條件是「題目所屬任務是 panes **而且**目前綁定的不是子代理任務」，後半句蓋過了明寫的 `--task`。
- 重現：同一個 pane 先建多窗格任務 pp，再建子代理任務 aa（綁定變成 aa），跑 `dk-pending add --task <pp> …`。herdr 沒有被呼叫，起點會呼叫。
- 影響：違反「多窗格模式 herdr 呼叫與現在相同」與「佇列照舊」。`dk-queue` 建待決項都明寫 `--task`（`.dkbo/bin/dk-queue:83,85,93`），而它只清 `DK_TASK_DIR`，沒清 pane 的綁定。依讀碼，從綁著子代理任務的 pane 起佇列時，佇列停下等人也不會跳通知（佇列這條路沒有實跑）。待決項本身還在清單裡，沒有遺失。
- 建議：有寫 `--task` 就只看那個任務，`--task -` 視為不屬於子代理任務、照常通知；沒寫時 `task` 本來就取自目前綁定，也已涵蓋。所以拿掉 `&& ! dk_subagents` 即可。59 那條測試的 `--task -` 斷言要跟著改，並補上面的重現。

####### 第 2 輪：Minor
- M5 `.dkbo/bin/dk-msg` 的 `sub_send`：員工裸跑 `dk-msg <同事>` 仍被當成領導，SendMessage 印在員工那邊、log 記成已送，領導不知道要轉。backend-disp 已在疑慮寫明，分不出來；文件波與 AC15 實測要留意。
- M6 `.dkbo/bin/dk-wave-close` 正常結波的註解「做完的已經停了」不一定對：領導剛送 `[BUG]`、員工還沒把舊的 `done` 改掉時，閘會過，也不印 TaskStop。a.M1 只要求 `--agent`／`--resume`，所以列 Minor。
- M7 `.dkbo/bin/dk-wave-close:111`：收件人已關掉又不重派時，那則待轉訊息只能靠 `--force` 清，而 `--force` 會連其他閘一起跳過。backend-disp 已寫明，run 篇要教怎麼處理。
- M8 `.dkbo/bin/dk-leader`：`.sessions/<任務>.run.lock` 結案後沒有刪，空檔、不進版控，可留。
- 第 1 輪的 M2–M4 仍在，都可以留到文件波。

####### 第 2 輪：測試
在 `/tmp` 的快照副本（3a340c1 加新差異包）跑 `tests/run.sh tests/unit/<檔>`：
- 全過：06 71、08 47、13 40、18 26、23 12、37 8、43 16、59 36；40 有 35 條過（含 1 條 skip）。
- 60：29 條全過。第一次跑到第 26 條時被我設的 110 秒上限切斷，剩下的用 `-f` 補跑。
- 14：24 過 1 紅（第 11 條），同第 1 輪，是副本缺 `tasks/INDEX.md`，起點副本也紅。
- 沒有 herdr 的端到端探測重跑一次：從 dk-task-new 到 dk-task-close 合併成功。
- N1 的重現測試：紅。
- 沒跑：整套（領導在跑）、真的 Claude Code。

######## 紅
不適用: 審查不寫程式
######## 綠
不適用: 審查不寫程式

####### 第 2 輪：自我審查
- 有兩項 Minor 修正只讀碼確認、沒有測試，表裡已註明。

####### 第 2 輪：疑慮
- 多窗格的 `dk-leader --run` 可能有同樣的「中途被殺」問題（backend-core 提出，沒重現）。同意不在本任務動，記 BACKLOG。

---
##### 第 1 輪原文（10:03 之前的快照，已被上面取代）

Important 2 條。其餘屬於這一波的驗收標準都找得到實作與測試。

####### 第 1 輪：規格合規
行號是 worktree 現在的檔（與差異包快照逐檔相同）。59＝`tests/unit/59_workers_core.bats`，60＝`tests/unit/60_workers_disp.bats`。

| AC | 判定 | 實作 | 測試 |
|---|---|---|---|
| AC1 設定鍵 | ✅（附帶弄紅一條既有測試，見 I2） | `.dkbo/settings.env:8`、`.dkbo/templates/seed/settings.seed.env:8`、`.dkbo/lib/common.sh:154,179`、`.dkbo/bin/dk-task-new:20-22` | 59:66、59:72 |
| AC2 `--workers`、凍結、process 行 | ✅ | `.dkbo/bin/dk-task-new:8-22`、`.dkbo/templates/task.env` | 59:88 |
| AC3 不混用 | ✅ | `.dkbo/lib/workers.sh` 的 `dk_task_workers`、`.dkbo/lib/common.sh` 的 `dk_task_env`（先 unset）、`.dkbo/bin/dk-task-new:16` | 59:27、59:127、59:140、59:150 |
| AC4 佇列與 BOSS 一律 panes | ✅ | `.dkbo/bin/dk-task-new:24-25,288-289` | 59:161 |
| AC5 無 herdr 端到端 | 波 2 才交，不判 | — | 我用探測測試走完全程到 merged，見「測試」 |
| AC6 領導綁定 | ✅ | `.dkbo/lib/workers.sh` 的 `dk_session_key`、`.dkbo/bin/dk-resume:11` | 59:15、59:54、59:114、59:251 |
| AC7 `dk-leader --run` | ✅ | `.dkbo/bin/dk-leader:15,123-129,202-207` | 59:187、59:206、59:218、59:226、59:240 |
| AC8 `dk-spawn` | ✅ | `.dkbo/bin/dk-spawn:11-22,85,145,162,240`、`.dkbo/lib/prompt.sh:34-77` | 60:22、60:38、60:45、60:55、60:61、60:76、60:79 |
| AC9 只支援 claude | ✅ | dk-spawn（kind 解析後）、`.dkbo/bin/dk-review:36`、`.dkbo/bin/dk-brief-review:21-22`、`.dkbo/bin/dk-brief-check:171`、`.dkbo/bin/dk-task-new:257` | 59:173、59:336、59:353、60:89、60:96、60:112 |
| AC10 `dk-msg` | ✅ | `.dkbo/bin/dk-msg:150`（dev-done）、`:295`（relay）、`:319`（send） | 60:127、60:142、60:149、60:159 |
| AC11 結波、結案、resume、watch | ✅ 照字面（見 M1） | `.dkbo/bin/dk-wave-close:8,16,218`、`.dkbo/bin/dk-task-close:615,637`、`.dkbo/bin/dk-resume:60`、`.dkbo/bin/dk-watch:70` | 59:267、59:283、59:307、59:320、60:173、60:179 |
| AC12 員工定義與 guard | ✅（hook 在真的 Claude Code 裡沒驗，留給 AC15） | `.dkbo/install.sh:33-46`、`.dkbo/templates/agent-worker.md`、`.dkbo/lib/prompt.sh:62`、`.dkbo/hooks/dk-guard:393` | 59:361、59:377、59:386、60:22、60:82、60:187 |
| AC13 主樹誤改 | ✅（排除範圍比條文多一項，見 M3） | `.dkbo/bin/dk-wave-open:108`、`.dkbo/bin/dk-wave-close:198-204`、`.dkbo/lib/prompt.sh:80-99` | 60:193、60:203 |
| AC14、AC15 | 波 2，不判 | — | — |
| AC16 多窗格不變 | ❌ 目前不成立 | — | 本分支有起點沒有的紅：`tests/unit/23_leader_kind.bats:41`（I2）。整套對照沒做，那是領導的結波前核對 |

全域約束：
- ❌「子代理模式一律不呼叫 herdr」：`dk-pending` 漏了（I1）。
- ✅ 沒有越界改檔：差異包 28 個檔都在兩位成員的所有權內，「不改」清單的檔都沒動。
- ✅ 沒有改既有測試的斷言。
- ✅ 差異包新增的行沒有 email、session 連結或本機帳號路徑。
- 未驗證：shellcheck（本機沒裝）。改過的腳本 `bash -n` 都過。

共用契約：模式判斷、綁定鍵、執行檔案、`.panes` 六欄、員工定義、Agent 呼叫輸出六項都對得上；提示全文必含的各點也都在。

####### 第 1 輪：Important
######## I1 `dk-pending add` 在子代理任務裡仍呼叫 herdr
- 位置：`.dkbo/bin/dk-pending:65`，無條件跑 `herdr notification show`。這個檔不在任何人的所有權，也不在「不改」清單，所以兩位 dev 都沒處理。
- 重現：建子代理任務後跑 `dk-pending add --task <任務> 選哪個 甲 乙`，假 herdr 記到 `notification show dkbo: 待決 1 --body 選哪個 --sound request`。
- 影響：違反「子代理模式一律不呼叫 herdr」。沒有 herdr 時錯誤被吞掉，指令不會失敗，所以 AC5 那種環境測不出來。
- 建議：把這個檔劃給 backend-core，`--task` 指到子代理任務時跳過通知，並補一條測試。

######## I2 `tests/unit/23_leader_kind.bats:41` 變紅
- 原因：斷言寫死 settings.env 有 20 個 `DK_` 鍵，AC1 加了 `DK_WORKERS` 後是 21。快照上實跑是紅的。
- 狀態：領導 09:30 已裁定劃給 backend-core，但我檢查時還沒改。改這個數字符合全域約束的例外。
- 結波前要確認已改。改完差異包就跟現在不同，要重打。

####### 第 1 輪：Minor
- M1 `.dkbo/bin/dk-wave-close:8`：state 還留著上一輪的 `status: done` 時，`--agent` 不印 TaskStop，但那位可能正在跑。重現：state 先是 done，再派出、綁 id、`--agent` 關掉，沒有 TaskStop。同一人連兩波，或返工中還沒改寫 state 時會遇到；舊子代理可能跟替補同時改同一個 worktree。條文字面是「state 不是 done」，所以不列 Important。綁過 id 就一律印最簡單，但要改條文，請領導裁。
- M2 `.dkbo/bin/dk-wave-open:105`：主樹比對在 `--no-worktree` 任務整段跳過。合理，但沒有任何輸出或說明，文件波要寫一句。
- M3 `.dkbo/lib/prompt.sh:80`：比對時另外排除了 `.dkbo/.sessions`，AC13 條文只列三項。那裡是 dkbo 自己在寫的，做法合理，記一筆即可。
- M4 `.dkbo/install.sh:12-16`：找不到 herdr 時的錯誤訊息跟以前不同，多窗格的人也會看到。安裝不屬於任務流程，可以留；文件要寫「只用子代理模式要先寫 settings.local.env」。

####### 第 1 輪：測試
在 `/tmp` 的快照副本（起點 3a340c1 加差異包）跑，沒有在 worktree 或主樹跑測試。
- `tests/run.sh tests/unit/<檔>.bats`：05 78/78、10 23/23、12 50/50、13 40/40、52 6/6、59 30/30，60 的 22 條沒有紅。
- 14：24 過 1 紅（第 11 條）。起點 04a619a 的副本也紅，原因是解出來的副本缺 `tasks/INDEX.md`，不是這次改的。
- 23：第 7 條紅，就是 I2。
- 自寫的端到端探測（沒有 herdr、沒有 `HERDR_*`）：從 dk-task-new 走到 `dk-review --task`、dk-task-close，結果 `merged`，`.workers`、`.panes` 與綁定檔都清掉了。這只是審查用的探測，不能代替波 2 的 61_workers_e2e.bats。
- 另兩條探測重現了 I1 與 M1。

######## 紅
不適用: 審查不寫程式
######## 綠
不適用: 審查不寫程式

####### 第 1 輪：自我審查
- 沒跑：整套測試、shellcheck、真的 Claude Code。
- 併發與異常路徑只順手看，主要由 reviewer-b 負責。

####### 第 1 輪：疑慮
- 差異包打包時 backend-core 還沒交件：state 是 `working`，`backend-core.report.md` 的「## 測試」仍是佔位字 `@@TESTS@@`。我審的是那一刻的快照；它之後再改的部分沒有人審過，要重打差異包複看。
