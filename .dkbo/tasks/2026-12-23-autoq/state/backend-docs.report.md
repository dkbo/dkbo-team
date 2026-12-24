# autoq-backend-docs 報告（波 1）
## 做了什麼
AC8：
- 新 `.dkbo/skills/auto/SKILL.md`（35 行）；`install.sh` 的 skill 清單加 `auto`。
- plan 篇加「佇列任務」段（`--gate1 --auto`、exit 0／6／1、`pending-grant`／`pending-drop` 之後的做法）；「不要自己接著」寫明佇列任務例外。
- run 篇：「不停車」與「熔斷器」加 `dk-pending add`；結案加第 4 條（佇列任務自動合併退回後的 grant／drop）。
- `LEADER.md` 加「待決清單與授權」段、佇列任務例外；`ENTRY.md` 加 `/dkbo-auto` 與那幾句話。
- `.dkbo/README.md`（新節「自動佇列與待決清單」、symlink 數 5→6、10→12）、`README.md`、`README.en.md`（指令表、`/dkbo-auto`、兩個鍵）。
- `changes/2026-12-23-autoq.md`（含「升級（自動佇列）」與測試行 +68（44_queue 42、43_pending 16、25_docs_autoq 8、10_resume 2；依 @test 數過：1228 − 1160））。
- `tests/unit/25_docs_autoq.bats`（8 條，新檔）；`tests/unit/14_install.bats` 的 skill 清單加 `auto`（測試名 five→six）。`04_docs.bats` 沒改。
兩位交件後已拿 `dk-pending`、`dk-queue`、`dk-leader --queue`、`dk-task-new --gate1 --auto` 的實作核對文件。共用契約沒有改動。

## 測試
### 紅
`tests/run.sh tests/unit/25_docs_autoq.bats tests/unit/14_install.bats`（寫文件前）
```
not ok 1 autoq AC8: auto SKILL 的 description 與 ENTRY.md 都認得「自動修 issue」，且沒超過 40 行
#   `[ -f "$f" ]' failed
not ok 3 autoq AC8: plan SKILL 有佇列任務段與停下之後的做法
# .dkbo/skills/plan/SKILL.md 缺 ## 佇列任務
not ok 10 install.sh links all six skills into both skill dirs
# missing symlink .claude/skills/dkbo-auto
```
（2、4、5、6、7、9、15 也紅；8 當時因小檔不存在而 skip，小檔寫好、測試行未填時單獨紅過）
### 綠
`tests/run.sh tests/unit/25_docs_autoq.bats tests/unit/04_docs.bats tests/unit/25_docs_policy.bats tests/unit/14_install.bats`
```
1..60  → 60 ok、0 not ok、exit 0
ok 1 autoq AC8: auto SKILL 的 description 與 ENTRY.md 都認得「自動修 issue」，且沒超過 40 行
ok 8 autoq AC8: 小檔還在時格式合規，恰有一條測試行
```
完整測試 `tests/run.sh`：`1..1219`，1219 ok、0 not ok、0 skip（`37_shellcheck` 有跑）、exit 0。
完整測試之後只改了 `LEADER.md` 一句授權規則的措辭（行數不變），之後只重跑上面四個文件測試檔。

## 自我審查
- 行數：auto 35/40、plan 24/25、run 59/60、LEADER 30/30。run 與 LEADER 幾乎滿了，之後再加要先瘦身。
- 授權規則三處（auto ⑤、LEADER、plan）一致：只認人親口的一句話、規劃與執行領導不得自己 `grant`。
- 切片外多寫的幾句：auto ① 給了 `dk-pending add --task -` 的完整用法（避免綁到別的任務）；plan 段註明 `pending-answer`（停住的選擇題）由轉達的 session 執行；README 寫明 `DK_GATE1_HOLD` 與可改範圍只認完整路徑與 `目錄/**`。

## 疑慮
- `dk-pending` 對綁任務的 `stopped` 選擇題被回答時，也會通知該任務領導；AC8 說由轉達答覆的 session 執行，靠 plan 篇那一句讓領導不動手（run 篇沒有另寫）。
- 佇列任務的執行領導首段提示跟一般任務相同，只能靠 `dk-queue` 清單認出自己是佇列任務（寫在 run 篇「不停車」）。
- `ENTRY.md` 的例外讓一般 session 聽到「自動修 issue」就直接開跑（AC8 要求）。
- `ENTRY.md`、skill 與規則檔要合併進主樹、重跑 `install.sh` 才有 `/dkbo-auto`。整套沒有在真 herdr 上實跑。

## 返工：review M1
根因：插入「自動佇列」一節時錨在角色說明那一句後面，而角色表接在那句之後，整張表與 kind 說明被掛到新節底下。
修法：兩份頂層 README 把整節移到「指令一覽」／「Commands」之前。
### 紅
`tests/run.sh tests/unit/25_docs_autoq.bats`（README 改動前；在既有的 README 那條加兩條斷言，條數不變）
```
not ok 6 autoq AC8: 三份 README 有兩個指令、兩個鍵與 /dkbo-auto
# README.md 角色表不在「角色與 kind」節
```
先寫的第一版斷言（查佇列一節的下一節是指令一覽）在改動前就過了，沒抓到症狀，換成查角色表所在的節。
### 綠
`tests/run.sh tests/unit/25_docs_autoq.bats tests/unit/14_install.bats tests/unit/04_docs.bats tests/unit/25_docs_policy.bats` → `1..60`，60 ok、exit 0
返工後完整測試 `tests/run.sh`（含 backend-pending、backend-queue 當下工作樹的修正）：`1..1228`，1228 ok、0 not ok、0 skip、exit 0；跑的前後工作樹沒有變動。
上面「## 測試」的 1219 是返工前那一輪。
