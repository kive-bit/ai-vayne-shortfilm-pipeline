# 贡献指南

## 适合提交的内容

- 修复初始化、状态机或校验脚本中的确定性问题。
- 改善预算、API 故障处理、角色边界或人工闸门。
- 补充不含凭据、版权素材和个人信息的复现案例。
- 改善说明书的可执行性。

## 不接受的内容

- API Key、Token、认证头、临时签名 URL 或真实线程 ID。
- 未获授权的商业素材、完整官方音频或可识别个人信息。
- 绕过预算、岗位权限或用户确认闸门的修改。
- 只增加调用次数、但没有明确质量目标和止损条件的方案。

## 提交流程

1. 从 `main` 创建功能分支。
2. 使用 `workflow/工具/Initialize-NewProject.ps1` 初始化临时项目。
3. 运行 `Test-WorkflowPackage.ps1`。
4. 扫描明文密钥和机器绑定信息。
5. 提交 Pull Request，写明问题、改动、验证和剩余风险。

提交信息建议使用 Conventional Commits，例如：

```text
fix: correct budget reallocation validation
docs: clarify human approval gates
feat: add provider preflight adapter
```
