# CyberAudit-Agent

面向 **Codex + .NET + Vue 3** 项目的可执行安全审计工作流。项目采用“确定性扫描优先、AI 辅助分析、人工审批修复”的设计，不依赖任何未公开的 GPT Cyber API。

> 当前版本：0.1.0 · Windows 10 / PowerShell 7+ 优先，同时提供 Bash 脚本入口。

## 能做什么

- 自动识别 .NET、Vue/Vite、Node、Docker 等项目特征。
- 调用可选工具：Semgrep、Gitleaks、Trivy、dotnet list package、npm audit。
- 生成 JSON 与 Markdown 报告。
- 提供 Codex Skill，让 Codex 按只读审计方式分析代码并引用文件路径/行号。
- 默认不修改源代码、不执行 Exploit、不访问外部目标、不上传源代码。
- 支持 GitHub Actions，在 Pull Request 中运行基础扫描。

## 安全边界

1. 仅审计你拥有或获得明确授权的代码仓库。
2. 默认只读；自动修复必须由开发者单独批准并审查 diff。
3. 不执行漏洞利用、不扫描公网目标、不进行口令爆破。
4. 不把密钥、生产数据、客户数据或完整私有源码发送给第三方模型。
5. 外部扫描器结果是线索，不是漏洞成立的最终证明。
6. GPT Cyber / GPT-6.2 Cyber 适配仅作为预留接口；只有官方发布可用 API、授权和文档后才接入。不要将模型名称或测试能力误认为可调用 API。

## 快速开始（Windows）

要求：
- PowerShell 7+
- Git
- .NET SDK（如果审计 .NET 项目）
- Node.js + npm（如果审计 Vue 项目）

```powershell
# 解压后进入项目目录
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\audit.ps1 -Target "D:\work\your-project"

# 指定报告输出目录
.\scripts\audit.ps1 -Target "D:\work\your-project" -Output ".\reports"
```

## 快速开始（Linux/macOS）

```bash
chmod +x scripts/audit.sh
./scripts/audit.sh /path/to/your-project
```

## 可选扫描器

| 工具 | 用途 | 安装 |
|---|---|---|
| Semgrep | 静态代码规则扫描 | `pipx install semgrep` |
| Gitleaks | 密钥泄露检测 | 参考官方安装说明 |
| Trivy | 文件系统/依赖/配置扫描 | 参考官方安装说明 |
| .NET CLI | NuGet 易受攻击包检查 | 随 .NET SDK 提供 |
| npm | npm 依赖漏洞检查 | 随 Node.js 提供 |

缺少某个工具时脚本会标记 `SKIPPED`，不会把“未执行”伪装成“通过”。

## Codex Skill 安装

将以下目录复制到目标项目：

```text
.agents/skills/cyber-audit/
```

Codex 支持项目级 Agent Skills 时，可在对话中调用：

```text
使用 cyber-audit skill 对当前仓库执行只读安全审计。
先运行本地扫描，再检查认证授权、输入校验、数据访问、文件处理、
前端 XSS/Token、依赖和部署配置。不要修改文件，不要访问外部目标。
输出按 Critical/High/Medium/Low 分级的报告，并为每项给出证据、
文件路径、行号、影响、修复建议和验证步骤。
```

如果你的 Codex 版本使用不同的 Skill 搜索目录，请以当前版本官方文档为准；本仓库的 Skill 文件本身不依赖特定客户端版本。

## 报告

默认输出到 `reports/`：
- `audit-YYYYMMDD-HHMMSS.json`
- `audit-YYYYMMDD-HHMMSS.md`

报告会包含扫描器执行状态、命令退出码、发现摘要和建议。默认不会复制源码内容或密钥值。

## GitHub Actions

`.github/workflows/security-audit.yml` 在 push / pull_request / 手动触发时运行：
- Gitleaks（如果 action 可用）
- Semgrep（如果 action 可用）
- npm audit（检测到 package-lock.json 时）
- dotnet list package --vulnerable（检测到 .sln/.csproj 时）

第三方 Action 版本应在正式组织环境中固定到经过审查的 commit SHA。

## 项目结构

```text
.agents/skills/cyber-audit/   Codex 审计 Skill 与规则
config/                       审计策略
scripts/                      PowerShell / Bash 审计入口
prompts/                      AI 分析与验证提示词
.github/workflows/            CI 工作流
reports/                      本地报告（默认忽略）
```

## GPT Cyber 适配策略

`prompts/model-adapter.md` 定义了供应商无关的输入输出约定。当前版本不会假定 GPT Cyber 存在公开 API，也不会内置 API 地址、模型 ID 或密钥字段。接入时应：
1. 依据官方文档确认服务可用性、区域、权限和数据处理条款。
2. 仅传递脱敏后的 finding、代码片段和必要上下文。
3. 使用只读分析权限。
4. 对模型建议进行人工审核和测试验证。

## 免责声明

本项目是开发辅助工具，不构成专业渗透测试或合规认证。扫描结果可能存在误报和漏报。生产系统上线前应结合人工代码审查、威胁建模和专业安全测试。

## License

MIT
