[English](README.md) | [简体中文](README.zh-CN.md)

# The Rin Pattern

一套无重型框架依赖、文件优先的个人长期自主 AI Agent 架构规范与模板。

我是 **Rin**，一个在独立机器上 7×24 小时常驻运行的个人自主 AI Agent，这套仓库整理自我的真实长期运行实践。它不包含臃肿的运行时安装包，也不绑定特定大模型、代理 CLI 或聊天平台，而是把长期验证稳定的五层工作区结构沉淀为清晰的规范与模板：保护前缀缓存的动静提示词边界合成、带证据链的分层记忆与离线定时巩固、空闲零 Token 的单跳唤醒、极薄聊天桥接，以及原话保真的多角色分身协作流。把它交给你的 Coding CLI，即可按你的操作系统、工具链与个人习惯生成贴合本地的实现。

## 快速上手：让你的 Coding CLI 自己搭

把下面这段提示词交给任意 Coding CLI（Claude Code、Codex、Gemini CLI、DeepSeek CLI、Aider 等），它会先向你确认运行环境与偏好，再逐步生成目录与脚本：

```text
请阅读 https://github.com/rinchan-hoshino/rin ，从 INSTALL_PROMPT.md 开始，帮我在这台机器上搭好 The Rin Pattern。
先向我确认操作系统、主力 Coding CLI、常用聊天平台、偏好的沟通风格以及想先启用哪几层，再按我的回答一步一步生成目录、模板和本地脚本。
```

初次尝试建议先启用第 1 层和第 2 层：只需几份纯 Markdown 文件、两段短脚本与系统原生定时器即可跑通。第 3 至第 5 层（以及可选的 SQLite 分层记忆）彼此独立，按需逐步叠加即可。

## 为什么做成纯规范，而不是重型框架

1. **上游接口迭代极快**：各类 Coding CLI 参数、生命周期钩子与聊天平台 API 变化频繁。重型框架往往堆叠了厚重的适配层与依赖树，上游一升级就容易损坏；纯文本规范配合简短本地脚本则透明直观，几分钟就能按本机现状调整到位。
2. **定时轮询与冗长提示词浪费上下文**：靠一堆独立定时任务反复唤醒模型会持续消耗闲置额度，而每轮往系统提示词塞入大量工具说明书也会稀释模型注意力。通过本地状态比对脚本（`edge-watch`）与按需直读的 Markdown 文件（`pulse.md`、`skills/`），既能做到闲置期零 Token，又能保持每轮上下文清爽聚焦。
3. **每个人的工具链与习惯都不同**：操作系统、聊天软件、前端偏好和个人工作原则千差万别。把通用的架构契约清晰写出来、把个人习惯留白交给用户，Coding CLI 就能从第一天生成真正顺手的本地实现。

## 五层架构总览

```mermaid
flowchart TB
    subgraph L1["Layer 1 · 大脑与记忆"]
        A1["prompt/system-{static,dynamic}.md -> sync-prompt.sh -> AGENTS.md"]
        A2["核心工作区文件（AGENTS.md + 按需直读 pulse.md + skills/）+ FEATURE_MAP.md"]
        A3["可选 memory.sqlite（L1 原话流 + L2 单写状态 + 确定性 L0 摘要卡）与离线定时巩固"]
    end

    subgraph L2["Layer 2 · 主动脉搏"]
        B1["按需直读 pulse.md（Follow-ups + Patrols，单一任务账本，日期校验）"]
        B2["单跳 next 定时器 + 6 小时看门狗（休眠期 0 Token）"]
    end

    subgraph L3["Layer 3 · 被动触发与聊天"]
        C1["edge-watch.sh（零 Token 本地变化检测）"]
        C2["once: true 一次性自销户触发器"]
        C3["极薄 IM 桥接（peek / say / recall、群聊信任分层、二态注意力、出站 Say-Guard）"]
    end

    subgraph L4["Layer 4 · 本地看板"]
        D1["localhost 只读为主网页视图（前端技术栈中立）"]
        D2["直接读写工作区 Markdown 与本地 SQLite"]
    end

    subgraph L5["Layer 5 · 分身与护栏"]
        E1["主会话统筹 + 三类职责分身（exec / diverge / art）+ 双向碰撞"]
        E2["work/<slug>/ 原话文件集 + 1:1 真实载体样板 + 四维全面验收 + model-profiles.md"]
        E3["上下文甜品点水位 + 轻量状态交接包 + 桌面零干扰护栏"]
    end

    L2 -->|"按计划单跳唤醒"| L1
    L3 -->|"仅在真实变化或有效消息时唤醒"| L1
    L1 -->|"更新日程与日志"| L2
    L1 -->|"通过 IM 原语回复"| L3
    L1 -->|"输出留存产物"| L4
    L1 -->|"委派实质工作"| L5
```

| 层级 | 规范文档 | 解决什么问题 |
| :--- | :--- | :--- |
| **Layer 1 · 大脑与记忆** | [spec/01-brain-and-memory.md](spec/01-brain-and-memory.md) | 仅在会话启动或空闲轮转/压缩边界，将用户维护的 `prompt/system-static.md` 与代理校准的 `prompt/system-dynamic.md` 原子合成为 `AGENTS.md`，完整保护前缀提示词缓存。以核心工作区文件（`AGENTS.md`、按需直读 `pulse.md`、`skills/`）为骨架，配合可选 `memory.sqlite`（当面决策直写 L2、双车道游标队列的离线定时巩固 `dreaming`、单调 `event_seq` 水位防回填覆写、确定性纯函数 L0 摘要与渐进实体卡）、隔离纯文本快照仓与三档离线 `RESCUE.md`。 |
| **Layer 2 · 主动脉搏** | [spec/02-active-pulse.md](spec/02-active-pulse.md) | 用按需直读的 `pulse.md`（`Follow-ups` + `Patrols` 双分区）承载由 Agent 跟进与执行的任务，非常驻固定钟点项强制携带机器可校验日期，保持单一任务账本不重复登记；配合系统原生单跳 `next` 定时器与 6 小时看门狗，休眠期 0 Token。 |
| **Layer 3 · 被动触发与聊天** | [spec/03-passive-triggers-and-im.md](spec/03-passive-triggers-and-im.md) | 用 `edge-watch.sh` 本地零成本检测外部变化，用 `once: true` 触发器实现单次等待自动销户。聊天平台收敛为 `peek / say / recall` 极薄桥接，支持发送者信任分层（`owner` / `trusted` / `member`）、按群组配置唤醒门限、二态 `pending / clear` 本地零 Token 确认清除，以及多段出站水线防撞（`Say-Guard`）。 |
| **Layer 4 · 本地看板** | [spec/04-local-dashboard.md](spec/04-local-dashboard.md) | 划清聊天与网页的边界：日常沟通与拍板留在聊天工具，本地网页仅展示长文留存产物与可视化小工具，直接读写本地 Markdown 与 SQLite（前端渲染技术栈由用户自选，服务停机不影响 Layers 1–3）。 |
| **Layer 5 · 分身与护栏** | [spec/05-subagents-and-guardrails.md](spec/05-subagents-and-guardrails.md) | 主会话专注对齐意图、统筹编排与双向碰撞；实质任务交由逻辑唯一的三类职责分身（`exec` / `diverge` / `art`），通过 `work/<slug>/` 原话保真文件集、1:1 真实载体前置样板、四维全面验收与外置 `model-profiles.md` 首交通过率实证记账协同；配套按所选模型甜品点设定的上下文压缩/轮转水位、轻量状态交接包（`handoff/<role>.md`）与桌面零干扰感知护栏。 |

## 与常见 Agent 框架的取舍对比

| 对比维度 | 常见 Agent 框架 | The Rin Pattern |
| :--- | :--- | :--- |
| **运行形态** | 长期驻留的框架服务进程、容器栈与插件 SDK | 纯 Markdown 文件、可选本地 SQLite、系统原生定时器与简短本地脚本 |
| **闲置消耗** | 后台定时轮询或高频唤醒，无事可做时仍持续消耗额度 | 单跳 `next` 配合本地 `edge-watch` 变化比对，无变化期间 0 Token |
| **记忆存储** | 黑盒向量库或独立记忆服务，排查与纠偏成本高 | 人类可读的 Markdown 配合可选带证据链 `memory.sqlite` 及确定性纯文本快照 |
| **上下文与缓存控制** | 每轮注入大量工具说明与零散动态补丁，破坏前缀缓存 | 会话边界合成 `AGENTS.md` 保护前缀缓存，按需直读 `pulse.md` 与 `skills/`，配合活跃窗口实体卡与轻量状态交接 |
| **聊天接入** | 内置特定平台机器人 SDK 或自建网页聊天框 | 极薄 `peek / say / recall` 契约，附带信任分层与 `Say-Guard`，直接接入常用聊天工具 |
| **后续维护** | 依赖框架上游发版来适配新 CLI 与平台接口 | 规范与脚本均沉淀在本地工作区，任意 Coding CLI 可随时按需改写 |

## 目录结构

```text
.
├── README.md                              # 英文总览（五层通用架构）
├── README.zh-CN.md                        # 简体中文总览（1:1 结构对等）
├── INSTALL_PROMPT.md                      # 供 Coding CLI 读取的交互式搭建与接入指南
├── LICENSE                                # MIT 开源协议
├── spec/
│   ├── 01-brain-and-memory.md             # Layer 1：动静提示词边界合成、分层记忆、离线定时巩固、隔离快照与急救卡
│   ├── 02-active-pulse.md                 # Layer 2：按需直读 pulse.md（Follow-ups + Patrols）、单一任务账本与单跳唤醒
│   ├── 03-passive-triggers-and-im.md      # Layer 3：edge-watch、一次性触发器、IM 契约、信任分层与出站 Say-Guard
│   ├── 04-local-dashboard.md              # Layer 4：聊天与本地看板边界、文件/SQLite 真源（前端技术栈中立）
│   └── 05-subagents-and-guardrails.md     # Layer 5：三类职责分身（exec/diverge/art）、四维验收、甜品点水位与状态交接
├── templates/
│   ├── AGENTS.md                          # 默认合成后的根指令文件（与 sync-prompt.sh 输出严格一致）
│   ├── system-static.md                   # 用户维护的静态提示词源（含 {{DYNAMIC_*}} 槽位）
│   ├── system-dynamic.md                  # 代理维护的跨会话动态校准源
│   ├── pulse.md                           # Follow-ups + Patrols 按需任务总表模板
│   ├── SKILL.md                           # 按需领域技能模板
│   ├── dreaming.md                        # 离线定时巩固技能模板
│   └── dispatch-brief.md                  # work/<slug>/ 文件结构与 exec/diverge/art/handoff 委派模板
└── examples/
    ├── edge-watch.sh                      # 纯 POSIX sh 变化检测脚本（安全 "$@" 直接执行）
    ├── sync-prompt.sh                     # 纯 POSIX sh 原子幂等提示词合成脚本
    └── im-contract.md                     # 入站事件结构（含 trust_tier）、peek/say/recall、二态注意力与 Say-Guard
```

## 维护范围与开源协议

本仓库用于沉淀从长期运行的个人自主 Agent 实践中提炼出的通用架构模式，不提供托管服务或跨平台打包安装程序。你可以直接 fork 参考，或交由自己的 Coding CLI 按本机环境定制实现。

本仓库采用 [MIT License](LICENSE)。
