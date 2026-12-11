---
name: feedback-pr-direct-commit
description: 外部 PR 要合时直接在作者分支上追加 commit 修改，不退回让作者返工；合并前先批准 CI、等它跑通
metadata:
  node_type: memory
  type: feedback
  originSessionId: f97709de-705a-489b-bb7a-7353b1fba51c
  modified: 2026-11-23T15:13:30.761Z
---

决定要合的外部 PR，问题由我们直接在作者分支上追加 commit 修掉，保留作者原提交，不在 PR 里列问题让作者再改。

**Why:** 主人 11-23（PR #58）：「直接在他上面 commit 去改吧，不用回到他那边让他再修复，多慢啊」。
**How to apply:** `gh pr checkout` 到本地分支改；作者开了「允许维护者改动」就推回他的分支，PR 合并后功劳仍在作者名下。推到作者分支是对外动作，推之前照例问主人。审查流程见 [[feedback-workflow-scale]]。

**合并前先让 CI 跑通**（12-10 PR #91）：仓库对 fork 来的 PR 设了「首次贡献者要批准」，作者提 PR、我们往作者分支推提交，触发的 CI 都挂着等批准，`gh pr checks` 显示「没有检查」不代表通过。这时直接合并，GitHub 会把挂着的运行按失败结掉，失败邮件发给主人。做法：合并前 `gh run list -R zephyr4123/snug --branch <作者分支>` 查运行，等批准的用 `gh run rerun <编号>` 放行（等同批准），跑通再合并。
