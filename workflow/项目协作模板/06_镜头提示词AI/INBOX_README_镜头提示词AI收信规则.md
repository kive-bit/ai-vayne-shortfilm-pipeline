# 镜头提示词AI收信规则

每次触发先只读取 `00_总控/协同状态_唯一真源.json`。完成态或 `owner_role` 不是 `06_镜头提示词AI` 时立即待命，不读取其他文件。

命中 owner 后：

1. 读取 `06_镜头提示词AI/角色职责卡.md`、精确 INBOX 及其列出的确认成果。
2. 按 `current_task_id`、`inbox` 和 `expected_outbox` 处理，不猜最新文件。
3. 已有精确 OUTBOX 时不重复写回、不覆盖。
4. OUTBOX 写明 `workflow_id`、`stage_id`、`task_id`、`in_reply_to`、镜号范围和输入缺口。
5. 只写逐镜头提示、负面约束、参考资产和连续性字段；不调用外部 API。
6. 写回后按 `00_总控/协同路由_机器表.json` 直接通知总控原线程；不可用时等待10分钟兜底巡检。

