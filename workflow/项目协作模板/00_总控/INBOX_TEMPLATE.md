# 任务INBOX模板

```text
workflow_id: {{WORKFLOW_ID}}
stage_id: {{STAGE_ID}}
task_id: {{TASK_ID}}
owner_role: {{OWNER_ROLE}}
in_reply_to: {{UPSTREAM_TASK_ID}}
expected_outbox: {{EXACT_OUTBOX_PATH}}
api_authorized: false
```

## 任务目标

写清本岗位需要完成的唯一目标。

## 精确输入

只列绝对路径或项目根目录相对路径。禁止要求岗位扫描历史目录猜输入。

## 验收标准

区分必须修改项、观察项和不可越权事项。

## 输出

明确唯一OUTBOX路径、素材输出目录和必须包含的元数据。
