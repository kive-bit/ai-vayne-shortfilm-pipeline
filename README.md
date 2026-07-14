<div align="center">

# 这是一个屎一样的项目，慎用，纯ai跑的无聊小玩意儿，甚至把这个项目打包到这里也是全ai走完的

**一次全 AI 短片流水线实验，以及一次完整失败复盘。**

[![Status](https://img.shields.io/badge/status-cancelled-critical?style=for-the-badge)](./case-study/案例说明.md)
[![Workflow](https://img.shields.io/badge/workflow-reusable-2ea44f?style=for-the-badge)](./workflow)
[![Budget](https://img.shields.io/badge/budget-200_CNY-f0ad4e?style=for-the-badge)](./case-study/成本摘要.md)
[![API secrets](https://img.shields.io/badge/API_secrets-not_included-0366d6?style=for-the-badge)](./release/敏感信息审计.md)

[快速开始](#快速开始) · [流程结构](#十岗位流水线) · [失败复盘](./case-study/案例说明.md) · [完整说明书](./docs/manual) · [下载完整包](../../releases/latest)

</div>

> [!CAUTION]
> 这是失败项目归档，不是质量样片。原项目因成片质量未达到用户要求而终止。请复用流程和工程控制方法，不要把案例结果当成推荐输出。

## 这个仓库是什么

本仓库记录了《夜行者薇恩》第一集 AI 短片实验，并把过程中形成的十岗位协作、任务路由、预算硬闸、API 故障闭环、素材分类、双语字幕和交付校验机制整理成可初始化的流程模板。

仓库正文只保存轻量模板、说明书和脱敏复盘。约 530 MB 的完整归档作为 GitHub Release 附件提供，避免突破 GitHub 普通 Git 文件的大小限制。

## 失败也留下了什么

| 可复用内容 | 说明 |
|---|---|
| 唯一状态源 | 当前阶段、任务 ID、责任岗位、预算和 API 开关统一记录 |
| 十岗位流水线 | 导演、编剧、分镜、视觉执行、角色场景、提示词、视频、质检、声音、剪辑 |
| 预算硬闸 | 不用固定调用次数卡死生成，以总预算、岗位权限和明确未达标项作为边界 |
| API 故障闭环 | 付费重试前先免费预检，解决后写回脱敏知识库 |
| 三道用户闸门 | 分镜方向、双镜头试片、40% 预算止损点必须人工确认 |
| 交付校验 | 初始化测试、明文密钥扫描、逐文件 SHA-256 和 ZIP 开包检查 |

## 快速开始

需要 Windows PowerShell 5.1 或 PowerShell 7。

```powershell
$repo = "C:\path\to\ai-vayne-shortfilm-pipeline"
$target = "D:\AI短片项目\我的新项目"

& "$repo\workflow\工具\Initialize-NewProject.ps1" `
  -TemplateRoot "$repo\workflow" `
  -ProjectRoot $target `
  -ProjectName "我的新项目" `
  -WorkflowId "PROJECT-E01" `
  -EpisodeOutputName "第一集" `
  -TotalBudgetCny 200

& "$repo\workflow\工具\Test-WorkflowPackage.ps1" -ProjectRoot $target
```

初始化结果默认满足两个安全条件：`API disabled`、`awaiting_user_start`。不会因为打开仓库就调用任何付费服务。

## 十岗位流水线

```mermaid
flowchart LR
    U["用户立项"] --> D["01 导演"]
    D --> W["02 编剧"]
    W --> S["03 分镜"]
    S --> G1{"用户方向闸门"}
    G1 --> V["04 视觉执行导演"]
    V --> A["05 角色场景定稿"]
    A --> P["06 镜头提示词"]
    P --> X["07 视频生成执行"]
    X --> G2{"双镜头试片闸门"}
    G2 --> Q["08 场记质检"]
    Q --> X
    Q --> B{"40%预算止损闸门"}
    B --> AU["09 声音音效"]
    AU --> E["10 剪辑"]
    E --> F{"用户终审"}
```

每个岗位只处理唯一状态源指定的精确任务，不扫描历史正文、不猜任务编号、不越权代写其他岗位 OUTBOX。

## 仓库结构

```text
.
├─ workflow/                 可初始化流程模板、角色卡和工具
├─ docs/manual/              七份完整说明书
├─ case-study/               失败案例与成本摘要
├─ release/                  版本、校验值和敏感信息审计
├─ .github/                  Issue 与 PR 模板
├─ CONTRIBUTING.md
├─ SECURITY.md
└─ LICENSE_NOTICE.md
```

## 完整归档

完整 ZIP 包含流程模板、失败案例协同记录、素材和最终成片：

- [下载 `ai-vayne-shortfilm-pipeline-v1.0.zip`](https://github.com/kive-bit/ai-vayne-shortfilm-pipeline/releases/download/v1.0.0/ai-vayne-shortfilm-pipeline-v1.0.zip)
- [下载 SHA-256 校验文件](https://github.com/kive-bit/ai-vayne-shortfilm-pipeline/releases/download/v1.0.0/ai-vayne-shortfilm-pipeline-v1.0.zip.sha256.txt)

```text
A2710EDB8FFFD1A56533C303A08AE9A70D4C479AC56ABCE596AFB44CC5D051A6
```

## 重要边界

- 不包含 API Key、Bearer 认证头、签名 URL 或真实线程 ID。
- 仅记录服务商、模型、API 地址、环境变量名和脱敏请求信息。
- 第三方角色、名称、参考图和相关素材权利归各自权利人所有。
- 本项目与 Riot Games 没有隶属、赞助或官方合作关系。
- 不要在 Issue、日志、INBOX、OUTBOX 或提交记录中粘贴密钥。

## 文档导航

1. [安装与快速开始](./docs/manual/01_安装与快速开始.md)
2. [流程角色与状态机](./docs/manual/02_流程角色与状态机.md)
3. [API、预算、凭据与故障处理](./docs/manual/03_API预算凭据与故障处理.md)
4. [质量闸门与验收](./docs/manual/04_质量闸门与验收.md)
5. [自动化配置](./docs/manual/05_自动化配置.md)
6. [目录命名与交付](./docs/manual/06_目录命名与交付.md)
7. [失败案例复盘](./docs/manual/07_失败案例复盘.md)

---

<div align="center">

**流程可复用，结果不可盲信。预算能约束浪费，不能替代审美。**

</div>
