# GD32H757 CMake 工程模板

面向 GD32H757 的 C11 固件模板，使用 Arm GNU Toolchain、CMake、Ninja 和 FreeRTOS，生成 `C8_GCC` 固件。默认板卡为 `gd32h757_eval`，另提供 `my_product_v1` 板级适配示例。

## 使用模板前

本仓库保留了两个板级配置的[代码映射](ai-docs/design/architecture.md#板卡映射与实现状态)。[需求基线](ai-docs/requirements/requirements.md)和[硬件资源分配表](ai-docs/reference/hardware/pin-map.md)仍是待填写的模板。仓库未附对应硬件版本的原理图、芯片手册和勘误，不能仅凭板卡目录名判断实际接线。

派生项目时按 [AGENTS.md](AGENTS.md) 核对资料、归档对应版本的文件并确认需求基线。开始实板工作前，逐项核对芯片封装、板卡修订、装配选项和引脚分配。

## 快速开始

在仓库根目录运行以下命令。工具链要求、Release 命令和板卡切换步骤见[构建指南](ai-docs/build.md)。

~~~powershell
git submodule update --init --recursive -- middleware/freertos/FreeRTOS-Kernel middleware/log/EasyLogger
cmake --preset Debug
cmake --build --preset Debug
~~~

Debug 固件为 `build/Debug/C8_GCC.elf`。在 PowerShell 中运行 `.\scripts\tasks.ps1` 可打开[任务菜单](ai-docs/build.md#powershell-任务菜单)，与 VS Code 共用 [.vscode/tasks.json](.vscode/tasks.json)。

核对板卡并获得烧录授权后，选择 `OpenOCD: Flash Debug` 完成构建、烧录、校验和复位。默认板卡的日志和 CLI 共用 USART0（TX `PA9`、RX `PA10`，115200 baud），当前开发环境使用 `COM32`。串口命令和预期输出见[烧录与调试指南](ai-docs/debug.md)。

## 文档

| 文档 | 内容 |
| --- | --- |
| [项目开发规范](AGENTS.md) | 通用嵌入式开发、调研、文档和交付规范 |
| [需求基线](ai-docs/requirements/requirements.md) · [变更模板](ai-docs/requirements/requirement-changes.md) | 记录经批准的项目需求、验收条件及后续变更 |
| [项目专用约束](ai-docs/requirements/project-requirements.md) | 用户指定的编码、构建、上板验收和提交要求 |
| [硬件资源分配表](ai-docs/reference/hardware/pin-map.md) | 按板卡版本核对接线、电气配置、外设和共享资源 |
| [架构](ai-docs/design/architecture.md) | 仓库目录、CMake 依赖、启动时序和任务数据流 |
| [构建](ai-docs/build.md) | 构建环境、板卡配置和产物 |
| [烧录与调试](ai-docs/debug.md) | OpenOCD、日志和 CLI 操作 |
| [组件清单](ai-docs/reference/components.md) | 可复用组件、中间件及其接口约束 |
| [已知问题与限制](ai-docs/maintenance/known-issues.md) | 外设占位行为、调试限制和验收边界 |
| [官方示例清单](ai-docs/reference/examples.md) | 已查阅的原始 SDK 文件和适配依据 |
| [依赖变更记录](ai-docs/maintenance/dependency-changes.md) | SDK 和第三方库的基线及本仓库适配 |
| [审核规范](ai-docs/review/review-rules.md) · [报告模板](ai-docs/review/review-template.md) | 正式审核的启动条件、核查内容与验收记录 |
