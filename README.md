# GD32H757 CMake 工程模板

面向 GD32H757 的 C11 固件模板，使用 Arm GNU Toolchain、CMake、Ninja 和 FreeRTOS，生成 `C8_GCC` 固件。默认板卡为 `gd32h757_eval`，另提供 `my_product_v1` 板级适配示例。

## 快速开始

在仓库根目录运行以下命令。工具链要求、Release 命令和板卡切换步骤见[构建指南](docs/build.md)。

~~~powershell
git submodule update --init --recursive -- middleware/freertos/FreeRTOS-Kernel middleware/log/EasyLogger
cmake --preset Debug
cmake --build --preset Debug
~~~

Debug 固件为 `build/Debug/C8_GCC.elf`。在 VS Code 中运行 `OpenOCD: Flash Debug` 完成构建、烧录、校验和复位。默认板卡的日志和 CLI 共用 USART0（TX `PA9`、RX `PA10`，115200 baud），当前开发环境使用 `COM32`。串口命令和预期输出见[烧录与调试指南](docs/debug.md)。

## 文档

| 文档 | 内容 |
| --- | --- |
| [项目开发规范](AGENTS.md) | 通用嵌入式开发、调研、文档和交付规范 |
| [项目专用约束](docs/project-requirements.md) | 用户指定的编码、构建、上板验收和提交要求 |
| [架构](docs/architecture.md) | 仓库目录、CMake 依赖、启动时序和任务数据流 |
| [构建](docs/build.md) | 构建环境、板卡配置和产物 |
| [烧录与调试](docs/debug.md) | OpenOCD、日志和 CLI 操作 |
| [组件清单](docs/components.md) | 可复用组件、中间件及其接口约束 |
| [已知问题与限制](docs/known-issues.md) | 外设占位行为、调试限制和验收边界 |
| [官方示例清单](docs/examples.md) | 已查阅的原始 SDK 文件和适配依据 |
| [依赖变更记录](docs/dependency-changes.md) | SDK 和第三方库的基线及本仓库适配 |
