# 烧录与调试

## OpenOCD 烧录与复位

先查看 [.vscode/tasks.json](../.vscode/tasks.json)，按[构建与板卡选择](build.md#选择板卡)检查构建目录的 `PROJECT_BOARD` 与实际连接的板卡一致。获得烧录授权后，在 VS Code 或 [PowerShell 任务菜单](build.md#powershell-任务菜单)中选择 `OpenOCD: Flash Debug` 或 `OpenOCD: Flash Release`。任务会先配置和构建相应 preset，再使用对应的 `build/<配置>/C8_GCC.elf` 烧录、校验及复位。

任务通过 [J-Link SWD 配置](../scripts/jlink-swd.cfg) 连接调试器，并用 [GD32H7xx 配置](../scripts/flash_openocd.cfg) 选择芯片和 Flash driver。使用支持 `gd32h7xx` Flash driver 的 OpenOCD。当前任务先执行 `reset halt`，设置 `DBG_CTL4.FWDGT_HOLD`，再擦写和校验镜像，最后执行 `reset run` 和 `shutdown`。从仓库根目录执行 Debug 任务的烧录步骤可用以下等价命令。

~~~powershell
openocd -f scripts/jlink-swd.cfg -f scripts/flash_openocd.cfg -c "init; reset halt; mww 0xE00E1054 0x00040000; flash write_image erase {build/Debug/C8_GCC.elf}; verify_image {build/Debug/C8_GCC.elf}; reset run; shutdown"
~~~

使用 VS Code 的 Cortex-Debug 配置 `OpenOCD: Debug` 启动调试。该配置先构建 Debug，使用同一组 OpenOCD 配置，暂停目标并运行到 `main`。[调试配置](../.vscode/launch.json)

## 串口与验收

默认板的日志输出和 CLI 收发共用 115200 baud 的 USART0，TX 为 `PA9`、RX 为 `PA10`，开发机使用 `COM32`。产品板示例将调试串口映射到 USART2 的 `PB10/PB11`，主机端口取决于实际接线。[评估板 UART](../board/gd32h757_eval/board_uart.c) · [产品板 UART](../board/my_product_v1/board_uart.c)

确保 PowerShell 能通过命令名找到 `serial-ai-cli.exe`。该工具连接 `serial-ai-gui` 拥有的 daemon。GUI 或 daemon 不可用时，由用户手动启动 `serial-ai-gui`。烧录前打开串口并清空旧输出，烧录任务复位后检查新的启动日志、`FreeRTOS CLI ready` 和 `> ` 提示符。建议用 `info` 核对板卡和构建类型，再运行需要验收的命令。

~~~powershell
$serialCli = (Get-Command serial-ai-cli.exe -CommandType Application -ErrorAction Stop).Source
& $serialCli list --json
& $serialCli open --port COM32 --baud 115200
& $serialCli clear --port COM32
# 在这里执行 OpenOCD 烧录任务
& $serialCli wait --port COM32 --contains "FreeRTOS CLI ready" --timeout 10s
& $serialCli read --port COM32 --last 50 --json
& $serialCli send --port COM32 --text "help\r\n"
& $serialCli send --port COM32 --text "info\r\n"
& $serialCli send --port COM32 --text "heap\r\n"
& $serialCli wait --port COM32 --contains "FreeRTOS heap:" --timeout 10s --json
& $serialCli send --port COM32 --text "uptime\r\n"
& $serialCli send --port COM32 --text "tasks\r\n"
~~~

| 命令 | 预期输出或行为 |
| --- | --- |
| `help` | 已注册命令及其使用说明 |
| `info` | 固件版本、板卡、硬件版本状态、编译日期时间、构建类型、Git 分支及提交和工作区状态 |
| `tasks` | FreeRTOS 任务名称、状态、优先级、最小剩余栈空间（word）及任务编号 |
| `heap` | `FreeRTOS heap:` 及 `total`、`free`、`min free`、`used`、`max used`，单位为 byte |
| `uptime` | FreeRTOS tick、tick rate 和基于 tick 计算的运行时间 |
| `reset` | 先输出 `Resetting...`，随后软件复位，再出现启动日志和 CLI 提示符 |

硬件版本字段目前可能来自 ADC 占位读数，相关验收边界见[已知问题和限制](maintenance/known-issues.md)。普通冒烟测试使用上表命令。[CLI 输入和提示符](../components/cli/cli.c) · [诊断命令实现](../app/app_debug.c)

验证软件复位可先清空串口历史，再发送命令并查阅结果。

~~~powershell
& $serialCli clear --port COM32
& $serialCli send --port COM32 --text "reset\r\n"
& $serialCli wait --port COM32 --contains "FreeRTOS CLI ready" --timeout 10s
& $serialCli read --port COM32 --last 50 --json
~~~

## 串口工具参考

固件验收命令以 CRLF 结尾。`--text` 解析 `\r`、`\n`、`\t`、`\\`、`\"`、`\'`、`\0`、`\a`、`\b`、`\f`、`\v` 和 `\xHH`。常规 CLI 使用 `--text "help\r\n"` 这类写法。需要发送精确字节时用 `--hex`。

~~~powershell
& $serialCli tail --port COM32
& $serialCli tail --port COM32 --hex
& $serialCli read --port COM32 --last 20 --hex
& $serialCli send --port COM32 --hex "68 65 6C 70 0D 0A"
& $serialCli line --port COM32 --dtr off --rts off
& $serialCli reopen --port COM32
& $serialCli wait --port COM32 --regex "free[ ]+:[ ]+[0-9]+ bytes" --timeout 500ms --json
~~~

`tail` 立即读取原始串口数据块。`read --hex` 或 `read --raw` 配合 `--last N` 读取最近 N 个原始数据块。复位后若 USB CDC 端口仍存在却无响应，先执行 `reopen --port COM32`。

`wait --contains` 对去色文本做字面子串匹配，`wait --regex` 使用原样传入的 Qt 正则。二者择一，并指定 `--timeout`。超时退出码为 `4`，其他命令或 daemon 错误返回非零并带错误码。

## 日志接入

EasyLogger 子模块由 `middleware/log/EasyLogger/` 提供。工程配置位于 `config/elog_cfg.h`，FreeRTOS 输出任务及平台适配位于 `middleware/log/`。CMake 将 `config/` 排在 EasyLogger 官方 include 路径前，使 `elog.h` 优先加载本工程的配置。[日志构建配置](../middleware/log/CMakeLists.txt) · [日志配置](../config/elog_cfg.h)

业务源文件在包含 `log.h` 或 `elog.h` 前定义 `LOG_TAG` 和 `LOG_LVL`，再调用 `log_i()`、`log_d()` 等接口。`app_debug_init()` 注册板级 UART 输出回调、初始化日志和注册诊断命令。[应用诊断入口](../app/app_debug.c) · [组件接口](reference/components.md#easylogger)
