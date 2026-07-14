# 任务OUTBOX模板

```text
workflow_id: {{WORKFLOW_ID}}
stage_id: {{STAGE_ID}}
task_id: {{TASK_ID}}
owner_role: {{OWNER_ROLE}}
in_reply_to: {{UPSTREAM_TASK_ID}}
status: completed | must_modify | blocked
```

## 结论

说明是否完成、是否存在必须修改项及下一岗位可否接收。

## 交付物

列出每个文件的路径、SHA-256、规格和采用状态。

## API与成本

记录调用次数、服务商、模型、单价来源、预计/实际成本及账本事件ID；没有调用时写0。

## 边界

说明未执行的越权事项、未启动的后续集数和需要用户确认的闸门。
