# SDK 与库变更记录

以下记录当前依赖基线和已核实的本地适配。短提交号均指本仓库历史，子模块使用完整提交号。此次通过源码、Git 历史、子模块指针和可用的官方 SDK 进行核对，各条给出变更后的验收入口。本次登记采用静态核对。

## GigaDevice GD32H7xx Firmware Library V1.5.0

- **基线与来源**。GigaDevice `GD32H7xx_Firmware_Library_V1.5.0`，由本仓库提交 `01a83c5` 更新。当前设备头文件声明 V1.5.0，驱动构建由 `drivers/CMakeLists.txt` 统一提供 `GD32H7XX` 和 `USE_STDPERIPH_DRIVER`。[版本宏](../../drivers/cmsis/GD/GD32H7xx/Include/gd32h7xx.h) · [驱动配置](../../drivers/CMakeLists.txt)
- **启动文件与链接脚本**。`83c5c45` 将 GCC 启动相关文件集中到 `startup/` 和 `linker/`。与 SDK 原件忽略换行符比较，`system_gd32h7xx.c`、`startup_gd32h7xx.S` 和 `syscalls.c` 相同。`ce28b81` 给 `.preinit_array`、`.init_array`、`.fini_array` 增加 `READONLY`，用于消除 ELF 的 RWX LOAD segment 告警。[启动构建](../../startup/CMakeLists.txt) · [链接脚本](../../linker/gd32h7xx_xM_flash.ld)
- **板级适配**。`74cab06` 增加板级 MPU 配置，`e462d03` 增加对 ITCM、DTCM 共享 RAM 选项字节的核对及更新，`675d84e` 配置 Fault 陷阱。两块板的 `board_system.c` 承载这些策略。升级 SDK 时复核 FMC 选项字节、MPU 属性、启动时的复位行为及实际链接内存布局。[评估板](../../board/gd32h757_eval/board_system.c) · [产品板](../../board/my_product_v1/board_system.c) · [官方示例](../reference/examples.md)
- **影响和验收**。两块板的 Debug、Release 均使用此基线。已核对版本宏、上述启动文件和链接脚本差异。SDK、启动或链接变更按[构建指南](../build.md)验证目标构建、map 和 ELF 段，并结合[调试指南](../debug.md)验收板级启动。

## FreeRTOS Kernel V11.3.0

- **基线与来源**。子模块 `middleware/freertos/FreeRTOS-Kernel`，固定在 `9b777ae5c5b8e9e456065a00294d1e5f5f9facf5`（`V11.3.0`）。本仓库子模块关联始于 `ee4c22b`。[上游固定版本](https://github.com/FreeRTOS/FreeRTOS-Kernel/tree/9b777ae5c5b8e9e456065a00294d1e5f5f9facf5)
- **本地适配**。`middleware/freertos/CMakeLists.txt` 强制选择 `GCC_ARM_CM7` 和 `heap_4`。`config/FreeRTOSConfig.h` 设定 heap、tick、Hook 和中断优先级，`startup/gd32h7xx_it.c` 处理 SVC、PendSV、SysTick 到 port 的转发。升级时核对这些入口和 ISR 调用约束。[构建配置](../../middleware/freertos/CMakeLists.txt) · [FreeRTOSConfig.h](../../config/FreeRTOSConfig.h) · [中断入口](../../startup/gd32h7xx_it.c)
- **影响和验收**。两块板的 Debug、Release 均使用此 port。已核对 gitlink、版本标签和工程配置。修改内核或 port 后，通过目标构建及启动日志、`tasks`、`heap` 和 `uptime` 验收。[调试指南](../debug.md)

## FreeRTOS-Plus-CLI

- **基线与来源**。提交 `1223e73` 迁入 FreeRTOS-Plus-CLI 的 `FreeRTOS_CLI.c/.h`、许可证和历史文件。随附历史文件的最新记录为 V1.0.4，导入源码对应的具体上游 tag 或提交待核实。[`History.txt`](../../middleware/freertos/FreeRTOS-Plus-CLI/History.txt) · [上游文档入口](https://www.freertos.org/cli)
- **本地适配**。`88d6d62` 将其编译为 `freertos_cli` 并接入项目 CLI 任务。后续 `8475017` 调整 UART DMA 及命令输出空间。项目依赖静态命令注册、共享输出缓冲区和同一命令的多次回调。移植代码位于 `components/cli/`，命令定义位于 `app/app_debug.c`。[构建入口](../../middleware/freertos/CMakeLists.txt) · [CLI 适配](../../components/cli/cli.c) · [诊断命令](../../app/app_debug.c)
- **影响和验收**。两块板的 Debug、Release 均构建此组件。已核对导入记录和当前接口。更新后用 `help`、诊断命令及软件复位核对命令注册、分段输出和 prompt。[调试指南](../debug.md)

## EasyLogger

- **基线与来源**。子模块 `middleware/log/EasyLogger`，固定为 `a596b2642e27af3a2dbdeb0e5f04a6b5b673ef24`。其头文件中的软件版本为 `2.2.99`。项目在 `809549a` 中引入子模块和 FreeRTOS/UART port，`96a47b3`、`9a6fc9c` 调整异步输出适配。[子模块固定提交](https://github.com/zengyixiang/EasyLogger/tree/a596b2642e27af3a2dbdeb0e5f04a6b5b673ef24)
- **本地适配**。`log_lib` 构建源码中的 `elog.c`、`elog_async.c`、`elog_utils.c` 及本地 port，优先引用 `config/elog_cfg.h`。本地 port 通过 FreeRTOS 任务通知和互斥锁按行排空异步日志，经注册的 UART 回调发出。更新 EasyLogger 时复核配置优先级、任务通知、锁及输出回调契约。[日志 CMake](../../middleware/log/CMakeLists.txt) · [日志配置](../../config/elog_cfg.h) · [本地 port](../../middleware/log/easylogger_port.c)
- **影响和验收**。两块板的 Debug、Release 均构建 `log_lib`。已核对 gitlink、版本宏和 port。修改后通过串口观察启动日志、异步输出及与 CLI 共用 UART 的行为。[调试指南](../debug.md)

## FlashDB

提交 `594349c` 登记了 `middleware/flashdb/FlashDB`，gitlink 为 `65a87640bf816effc84ca161f5254878677232b8`。当前两块板的 Debug、Release 均未将 FlashDB 源码接入 CMake 目标。已核对 gitlink 和中间件构建入口。接入时补录所选后端、配置、数据存储位置及验证结果。[子模块配置](../../.gitmodules) · [中间件构建](../../middleware/CMakeLists.txt) · [上游固定提交](https://github.com/armink/FlashDB/tree/65a87640bf816effc84ca161f5254878677232b8)
