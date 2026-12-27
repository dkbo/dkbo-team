## 需求覆蓋
上一輪必改 1（p1）／必改 3（p2）已解決：AC1 寫明 `settings.env` 與種子檔都有 `DK_WORKERS="panes"`，`settings.seed.env` 有擁有者 backend-task。
p2 必改 1 已解決：AC5 寫明 `install.sh` 缺 herdr 只警告、版本過低照舊拒絕，擁有者與檢查檔都有；與既有 14_install 的斷言不衝突。
request 第 5 點的限制已補進 AC11。沒有新的漏項。

## 驗收標準可驗證性
- p1 必改 2／p2 必改 4 已解決：AC9、C2、C3、C6 一致改成只落在 `.sessions/`，驗法改用 `git log --all -p`，並含 `/clear` 前的舊綁定。
- p1 必改 3 已解決：C4 改用與 `dev_delivered` 相同的判準，AC8 有兩波同成員與重派的檢查。
- p2 必改 2 已解決：AC4 (b) 對角色 kind 改 WARN，擋下交給 (c)，出路走得通。
- AC4 (e)、AC8 的 `--as` 條款都能明確判定。

## 檔案所有權
種子檔、`install.sh`、`dk-pending`、`SUBAGENTS.md` 都補了擁有者，成員之間沒有重疊。

## 波次切法
- p2 必改 5 已解決：C6 沿用行首 `handoff run-leader pane `，與 `dk-session` 的比對式相符。
- C1「先交」的範圍已含 common.sh 三處；AC13 已指定領導與時點；qa 找到波 1 的錯由領導開修復波。

## Minor
1. 波次表波 1 backend-task 列仍寫「AC4(a)(b)」，漏了 (e)；`install.sh`、`dk-pending` 也只能從所有權表看出來。補成「AC4(a)(b)(e)、AC5 的 install 與 dk-pending」。
2. C6 沒寫 `dk-leader --run` 帶旗標要死掉（AC4 (e)），C6 的實作者看契約會漏，建議加半句。
3. 測試閘段第一句「波 2 的 qa 找到波 1 的錯」與交件前要跑的指令擠在同一行，建議拆開，員工切片才看得清楚。

## 結論
可以開工
