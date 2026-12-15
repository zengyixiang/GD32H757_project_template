# GD32H757 项目专用约束

本文件登记用户为本仓库指定的持续要求，与根目录的 [AGENTS.md](../../AGENTS.md) 一起使用。适用目标是 `C8_GCC`，默认板卡为 `gd32h757_eval`，另有 `my_product_v1` 适配示例。

## 目录、分层与编码

- 应用入口和任务放在 `app/`，业务放在 `services/`，可复用的自研组件放在 `components/`。板级引脚、时钟、外设实例和硬件版本映射归属 `board/<board>/`，通用外设封装归属 `bsp/`，厂商驱动和 CMSIS 归属 `drivers/`。
- 启动代码放在 `startup/`，链接脚本放在 `linker/`，工程配置头文件放在 `config/`。第三方中间件和移植层放在 `middleware/`。第三方源码仅在明确的移植或集成修复中修改，并按通用规范更新[依赖变更记录](../maintenance/dependency-changes.md)。
- 原始 UI、Web 和媒体资源放在 `assets/`，辅助脚本放在 `scripts/` 和 `tools/`，设计和使用说明放在 `ai-docs/`。目录分工和实际依赖见[架构](../design/architecture.md)。
- 依赖单向向下。应用可经服务层使用板级接口、公共组件和中间件，BSP 使用底层驱动。具体层级可直接依赖自身所需的下层接口。涉及板级映射或公共接口时，检查两个板卡目录并按影响同步。
- 工程使用 C11 和 CMake，C 和 CMake 使用 4 空格缩进。C API 使用小写加下划线命名，如 `board_init()`。结构体 typedef 使用 `_t` 后缀，宏采用大写并体现单位或用途，如 `APP_START_TASK_STACK_WORDS`。头文件保护宏使用简单的大写文件名，如 `BOARD_UART_H`。
- 按 [.gitattributes](../../.gitattributes) 保持源码和 Markdown 为 LF，PowerShell 脚本为 CRLF。保留已有用户改动，编辑范围限于任务涉及的层级。

## 固件改动的验收

仓库当前没有自动化单元测试框架或 CTest 配置。改动代码后，Agent 自行完成以下流程。仅文档改动可跳过固件验证，并在交付摘要中说明。

1. 按[构建指南](../build.md)配置并构建 Debug 和 Release。两个配置都应成功。涉及其他板卡配置时，对受影响板卡使用相同的构建入口并记录实际选择。
2. 下载和复位前读取 [.vscode/tasks.json](../../.vscode/tasks.json)，按对应任务执行。默认使用 `OpenOCD: Flash Debug`，输入 `build/Debug/C8_GCC.elf`。验收包括下载、镜像校验和复位运行。命令以任务当前定义为准。
3. 按[串口验收步骤](../debug.md#串口与验收)打开 `COM32`，波特率 115200。默认板的系统日志和 CLI 共同使用 USART0（TX `PA9`、RX `PA10`）。使用 `serial-ai-cli.exe`，CLI 连接 GUI 持有的 daemon。GUI 或 daemon 不可用时，请用户手动启动 `serial-ai-gui`。
4. 核对启动日志、`FreeRTOS CLI ready` 和 `> ` 提示符。发送以 CRLF 结尾的 `help`、`info` 及任务相关命令，核对回显与响应。验证软件复位时，确认 `Resetting...`、后续启动日志和 CLI 提示符。涉及硬件的改动还须验证受影响功能的板级行为。
5. 最终报告编译、下载、复位和串口观察结果。硬件、OpenOCD 或串口服务不可用时，列出实际失败的命令和错误信息。

## 提交与 PR

- 每个提交聚焦一项变更，使用简洁的中文摘要，如「修复了 log 打印乱码问题」或「新增硬件版本识别」。
- PR 说明受影响层级、所选板卡、已运行的构建命令、板级工具、硬件验证结果和观察到的 UART 日志或 CLI 行为，同时关联对应问题或需求。
- 提交时排除 `build/` 和生成的固件二进制文件。
