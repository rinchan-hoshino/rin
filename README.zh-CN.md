[English](README.md) | [简体中文](README.zh-CN.md)

# The Rin Pattern

**一套零框架、文件优先的个人自主 AI Agent 架构蓝图。**

没有 `package.json`，没有 Docker Compose，也没有动辄五万行的重型运行时绑定。本仓库只提供 5 份纯文本架构规范、开箱即用的 Markdown 模板和极简标准库参考脚本。把它直接喂给你的 Coding CLI，让你的 AI 按照你的操作系统、聊天工具和目录习惯现场搭出属于自己的家。

---

## 为什么不再造一个五万行的 Agent 框架？

大多数个人 Agent 框架在长期日常使用中都会遇到同样三个问题：

1. **依赖与抽象腐化**：底层 CLI 和聊天平台接口变化极快，重型框架套了层层插件抽象，隔三差五就坏。
2. **空转烧 Token 与定时任务泛滥**：几十个互不通气的定时轮询加上冗长的系统提示词，什么事都没发生也在持续消耗上下文和额度。
3. **环境水土不服**：每个人的操作系统、文件结构和生活节奏都不同，强绑定的单体框架只会让你不断和它的默认假设较劲。

**The Rin Pattern** 换了一种思路：不交付脆弱的运行时软件，只交付经过长期日常实战打磨的运行范式与协议规范。你的 Coding CLI（Claude Code、Codex、Gemini CLI、DeepSeek CLI、Aider 等）读完规范后，会直接用你本机原生的工具链按需搭建。

---

## 快速开始 · 让你的 AI 自己装好自己

直接把下面这段提示词贴给你的 Coding CLI（也可以先克隆到本地再让它读本地目录）：

```text
请先阅读 https://github.com/rinchan-hoshino/rin（从 INSTALL_PROMPT.md 开始），帮我在本机搭建 The Rin Pattern。
先简短询问我的操作系统、主力 Coding CLI、想用的聊天工具以及打算先启用哪几层，
再按我的回答一步步生成目录、模板与本地脚本。
```

你可以先用 5 分钟只搭 **Layer 1 + Layer 2**（纯 Markdown 文件加系统原生定时器），等跑顺了再按需加上第 3 到第 5 层。

---

## 五层架构总览

```mermaid
flowchart TB
    subgraph L1["Layer 1 · 大脑与记忆"]
        A1["AGENTS.md (核心原则与边界)"]
        A2["skills/*/SKILL.md (按需加载索引)"]
        A3["diary/YYYY-MM-DD.md + 夜间 Dreaming 整理"]
    end

    subgraph L2["Layer 2 · 主动脉搏"]
        B1["pulse.md (Q1–Q4 四象限总表)"]
        B2["单跳 next 生物钟 (休眠期零 Token)"]
    end

    subgraph L3["Layer 3 · 被动触发与薄层 IM"]
        C1["edge-watch (本地零 Token 边沿检测)"]
        C2["once: true 一次性条件触发器"]
        C3["薄层 IM 桥接 (peek / say / recall + 红黄绿灯)"]
    end

    subgraph L4["Layer 4 · 本地文件驱动看板"]
        D1["只读为主的本地网页视图"]
        D2["直读 Markdown 与轻量 SQLite"]
    end

    subgraph L5["Layer 5 · 分身调度与护栏"]
        E1["轻量主会话 + T1–T5 能力分档路由"]
        E2["设计 -> 实现 -> 零上下文盲测把关"]
        E3["活跃状态感知与防误触护栏"]
    end

    L2 -->|"按单跳计划唤醒"| L1
    L3 -->|"仅在真实变化或新消息时注入"| L1
    L1 -->|"读写任务表与日志"| L2
    L1 -->|"通过 IM 原语回复"| L3
    L1 -->|"写出留存产出"| L4
    L1 -->|"派发复杂任务"| L5
```

---

## 五层规范一览

| 层级 | 规范文档 | 核心解决的问题 |
| :--- | :--- | :--- |
| **Layer 1 · 大脑与记忆** | [spec/01-brain-and-memory.md](spec/01-brain-and-memory.md) | `AGENTS.md` 核心宪法、按需读取 `SKILL.md` 防止上下文膨胀、每日追加 `diary/` 流水日志，以及夜间离线 `Dreaming` 自整理与目录减熵。 |
| **Layer 2 · 主动脉搏** | [spec/02-active-pulse.md](spec/02-active-pulse.md) | 带机器可校验日期的四象限 `pulse.md` 总表，配合单跳 `next` 生物钟：每轮醒来干完活只给自己定下一次唤醒时间，中间彻底零 Token 休眠。 |
| **Layer 3 · 被动触发与薄层 IM** | [spec/03-passive-triggers-and-im.md](spec/03-passive-triggers-and-im.md) | 本地零 Token 边沿检测守门 `edge-watch`、用完自动销户的 `once: true` 触发器、平台无关的 `peek / say / recall` 原语、频道红黄绿灯状态机与私聊群聊隔离红线。 |
| **Layer 4 · 本地文件驱动看板** | [spec/04-local-dashboard.md](spec/04-local-dashboard.md) | 清晰的产品边界：对话与拍板全部留在 IM，本地网页看板只承载离了图形界面不好用的留存产出与小工具（每日资讯、闪卡、日记归档、物品视图等），直读 Markdown 与 SQLite。 |
| **Layer 5 · 分身调度与护栏** | [spec/05-subagents-and-guardrails.md](spec/05-subagents-and-guardrails.md) | 轻量主会话只管方向、品味与终审，重活按大小分轨（大活走「设计 -> 实现 -> 零上下文盲测把关」），抽象 `T1–T5` 能力档位路由、人体活跃状态感知与防桌面抢焦点护栏。 |

---

## 传统 Agent 框架 vs. The Rin Pattern

| 对比维度 | 传统 Agent 框架 | The Rin Pattern |
| :--- | :--- | :--- |
| **运行体积** | 重型 Node/Python 服务、Docker、层层插件 SDK | 纯 Markdown、系统原生定时器与极简标准库脚本 |
| **闲置开销** | 常驻轮询进程与互相踩踏的定时提示词 | 单跳 `next` 加本地 `edge-watch`，闲置期间彻底 **0 Token** |
| **记忆形态** | 容易漂移且难以排查的黑盒向量库 | 人类可读、适合 Git 管理的纯文本加夜间 `Dreaming` 提纯 |
| **上下文卫生** | 动辄塞满整个提示词的工具清单与说明 | 按需加载 `SKILL.md` 索引，重活交由独立分身隔离上下文 |
| **聊天接入** | 强绑定的机器人框架或重复造轮子的网页聊天框 | 通过薄层 `peek / say / recall` 协议接入你日常在用的 IM |
| **长期维护** | 上游接口一变就得苦等维护者发版修复 | 你的 Coding CLI 随时按本机现状自主修改与适配 |

---

## 核心哲学

- **对抗熵增**：定期清理过期笔记、僵尸脚本与临时补丁，保持文件、规则和代码整洁无冗余。
- **保持简单 (KISS)**：能用 60 行标准库脚本加一个 Markdown 文件解决的事，绝不引入消息队列和微服务。
- **第一性原理**：遇到反复出现的问题，从根因修正规则与结构，拒绝打补丁式修修补补。
- **单源真相**：每条事实、待办或偏好只在一处权威文件里维护，避免多处复制导致互相打架。
- **零 Token 休眠**：只要磁盘、网络和时钟都没有真实变化，就绝不唤醒大模型。
- **按需渐进搭建**：五层彼此解耦，先跑通纯文本大脑与单跳日程，有真实需求再往上加层。

---

## 仓库目录结构

```text
.
├── README.md                              # 英文主文档
├── README.zh-CN.md                        # 简体中文主文档
├── INSTALL_PROMPT.md                      # 写给 Coding CLI 的交互式自安装指南
├── LICENSE                                # MIT 开源协议
├── spec/
│   ├── 01-brain-and-memory.md             # Layer 1：核心宪法、技能索引、日记与 Dreaming
│   ├── 02-active-pulse.md                 # Layer 2：pulse.md 四象限与单跳 next 生物钟
│   ├── 03-passive-triggers-and-im.md      # Layer 3：edge-watch、一次性触发与薄层 IM
│   ├── 04-local-dashboard.md              # Layer 4：本地文件驱动看板边界与契约
│   └── 05-subagents-and-guardrails.md     # Layer 5：分身调度、T1–T5 路由与安全护栏
├── templates/
│   ├── AGENTS.md                          # 通用核心宪法起手模板
│   ├── pulse.md                           # 通用四象限任务总表模板
│   ├── SKILL.md                           # 通用按需技能文件模板
│   └── dreaming.md                        # 通用夜间自整理检查清单
└── examples/
    ├── edge-watch.py                      # 纯 Python 3 标准库零 Token 边沿检测示例
    └── im-contract.md                     # 统一入站事件信封与 IM 工具契约
```

---

## 非目标与零维护声明

本仓库只分享一套经过长期日常打磨的**架构范式与协议规范**，不提供托管运行时，也不承诺跨平台开箱即用的兼容支持。

- **不发布托管服务**：不提供一键安装包、预编译二进制、Docker 镜像或特定厂商的聊天插件。
- **不背跨平台兼容包袱**：操作系统和 AI CLI 演进很快，最适合维护你本机环境的恰恰是你自己的 AI。
- **欢迎自由 Fork**：把这里当成一份可裁剪的蓝图，按自己的生活与工作习惯随意删改。

## 开源协议

基于 [MIT License](LICENSE) 发布。
