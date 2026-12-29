# backend-docs（波 2 第二批）
1. SUBAGENTS.md:105 附近「其他照常，例如 dk-resume」：改成子代理只能跑不帶名字的 dk-resume（帶名字會被 guard 擋；guard 沒跑時腳本只看不綁）。照 backend-flow 最終行為寫，等他 state 變 done。
2. 25_docs_subworker.bats:169 只檢查含 TaskStop 的行，不要禁止整份文件出現「未實測」。
3. changes 小檔測試條數用 git 重數。
跑 25_docs_subworker、21、35；state 改 done，回 [DONE]。
