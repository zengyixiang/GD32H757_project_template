# 组件清单

此处记录默认固件已采用且有复用约束的接口。板级接线和初始化顺序见[架构](../design/architecture.md)，外设占位、数据完整性和 UART DMA 的验收边界见[已知问题和限制](../maintenance/known-issues.md)。

## FreeRTOS Kernel

- 来源为 [FreeRTOS-Kernel 子模块](../../middleware/freertos/FreeRTOS-Kernel/)，当前基线为 V11.3.0。由工程 CMake 选用 `GCC_ARM_CM7` 与 `heap_4`，配置为 1000 Hz tick、80 KiB FreeRTOS heap，启用静态及动态分配。[`middleware/freertos/CMakeLists.txt`](../../middleware/freertos/CMakeLists.txt) · [FreeRTOSConfig.h](../../config/FreeRTOSConfig.h)
- 任务入口使用 `xTaskCreate()`，周期等待使用 `vTaskDelay(pdMS_TO_TICKS(ms))`。应用在 `main()` 启动调度器。由创建模块保管任务、队列和同步对象句柄，需要退出时由所有者协调停止和释放资源。
- ISR 只调用适用的 `FromISR` API。当前 NVIC 分组为 4 位抢占优先级，调用 FreeRTOS API 的 IRQ 优先级数值须大于或等于 `configLIBRARY_MAX_SYSCALL_INTERRUPT_PRIORITY`（5）。两块板的 UART RX 与 TX DMA IRQ 均使用优先级 6。[板级系统初始化](../../board/gd32h757_eval/board_system.c) · [UART 中断配置](../../board/gd32h757_eval/board_uart.c)

## FreeRTOS-Plus-CLI 与串口适配

- 上游来源为 FreeRTOS-Plus-CLI，源码随本仓库保存，由 `freertos_cli` 编译。安装到固件的命令描述和链表节点由 `app_debug.c` 以静态对象持有，使用 `FreeRTOS_CLIRegisterCommandStatic()` 注册。[`FreeRTOS_CLI.h`](../../middleware/freertos/FreeRTOS-Plus-CLI/FreeRTOS_CLI.h) · [命令注册](../../app/app_debug.c)
- `app_init()` 以 UART 读写回调调用 `cli_init()`，后续用 `cli_start()` 创建单个 CLI 任务。适配层复制端口配置、持有输入缓冲区，允许最多 127 字节正文。FreeRTOS-Plus-CLI 共享 2048 字节输出缓冲区及当前命令状态，由 CLI 任务独占。返回 `pdTRUE` 时继续处理同一命令直至输出完毕。当前控制台常驻，适配层没有停止或释放接口。[CLI API](../../components/cli/cli.h) · [控制台实现](../../components/cli/cli.c) · [输出缓冲区配置](../../config/FreeRTOSConfig.h)

## EasyLogger

- EasyLogger 源码由子模块提供。工程自有的 `log_set_output()` 先注册输出回调，`log_init()` 创建异步输出任务并启动日志。应用模块在包含 `log.h` 前定义 `LOG_TAG` 和 `LOG_LVL`，通过 `log_i()` 等正常任务上下文接口输出。默认异步缓冲区为 4096 字节，按行取出。[日志 API](../../middleware/log/log.h) · [项目配置](../../config/elog_cfg.h)
- FreeRTOS port 持有输出回调、输出任务和互斥锁。内部锁分别保护 EasyLogger 输出路径和异步缓冲区的取出发送过程。正常日志调用沿用内部同步。`log_flush()` 仅在调度器运行且处于任务上下文时执行。应用初始化一次，输出任务在固件运行期常驻。[日志初始化](../../middleware/log/log.c) · [FreeRTOS port](../../middleware/log/easylogger_port.c)

## UART BSP

- 复用入口为 `board_uart_write_buffer()`、`board_uart_wait_byte()` 及其 BSP 实现。板级持有 UART 句柄和配置，RX 字节由中断写入 256 字节的静态 Stream Buffer，CLI 作为唯一接收任务。BSP 的 `bsp_uart_read_byte_timeout()` 接受以 tick 为单位的超时，板级等待接口传 `portMAX_DELAY`。[BSP API](../../bsp/uart/bsp_uart.h) · [板级 API](../../board/gd32h757_eval/board_uart.h)
- 调度器运行时，BSP 用递归 TX 互斥锁保护每次常规写调用，当前调用者可依靠该锁串行化单次写。跨多次写需要整体独占时，用配对的 `board_uart_lock_tx()` 和 `board_uart_unlock_tx()`。DMA 直接读取调用方缓冲区，调用返回前保持缓冲区有效。异常路径使用 `board_uart_panic_write_buffer()` 进行轮询输出。两个板卡均在初始化时准备 UART 资源，接口在固件运行期常驻。[UART 实现](../../bsp/uart/bsp_uart.c) · [DMA 限制](../maintenance/known-issues.md)

## 硬件版本识别

- 自研组件源自 `ChipDriver/hardware_version`，首次入库提交为 `5880e0e`。当前由板级持有 `hardware_version_t`，提供返回毫伏值的 `read_mv` 回调，先调用 `hardware_version_init()` 再调用 `hardware_version_detect()`。两块板各配置 8 次采样。组件默认将样本数限制在 1–16 次，求平均后按 100 mV 一档输出 1–30，3000 mV 及以上为 30。采样回调失败时清除有效状态并将读取结果置为未知值 0。[组件 API](../../components/hardware_version/hardware_version.h) · [实现](../../components/hardware_version/hardware_version.c)
- 组件无动态分配和内部锁，板级在启动任务中写入结果，上层通过 `board_hw_version_get()` 和 `board_hw_version_is_valid()` 只读访问。若增加运行时重测，由调用方协调同一实例的读取和更新。当前 ADC 采样状态见[已知问题和限制](../maintenance/known-issues.md)。

## AT24C02 与 GXHT30

| 组件 | API 与关键参数 | 资源和调用约束 |
| --- | --- | --- |
| AT24C02 | `at24c02_init()`、`at24c02_read()`、`at24c02_write()`。默认 7 位地址 `0x50`，容量 256 字节、页大小 8 字节。写入按页拆分，两块板每次页写后等待 5 ms。 | 板级持有器件实例并注入 I²C 内存读写和延时回调。板级延时使用 `vTaskDelay()`，从任务调用。驱动内部无锁，调用方负责同一器件的事务同步。[器件接口](../../components/devices/eeprom/at24c02/at24c02.h) · [评估板适配](../../board/gd32h757_eval/board_eeprom.c) |
| GXHT30 | `gxht30_init()`、`gxht30_read_sample()`。默认 7 位地址 `0x44`，两块板使用 20 ms 测量等待，输出单位为毫摄氏度和千分之一百分比相对湿度。 | 板级持有器件实例并注入 I²C 读写和延时回调。读样本包含命令、延时和读回三个阶段，由调用方对同一器件串行化。板级延时要求任务上下文。[器件接口](../../components/devices/sensors/gxht30/gxht30.h) · [评估板适配](../../board/gd32h757_eval/board_sensor.c) |

两种器件均在 `board_init()` 中初始化，配置和句柄由板级静态持有，无动态释放步骤。EEPROM 和环境传感器的硬件读写依赖实际 I²C BSP。

## 应用事件队列

`services/app_event/` 提供工程共用的 FreeRTOS 事件通道。应用启动时调用 `app_event_init()`，以 16 个 `app_event_t` 为容量。用 `app_event_publish()` 从任务发送，`app_event_publish_from_isr()` 从符合 FreeRTOS 优先级约束的中断发送。发布按值复制且不阻塞，队列未初始化或满时返回失败。应用事件任务通过 `app_event_get()` 消费，超时单位为毫秒，也接受 `APP_EVENT_WAIT_FOREVER`。队列由模块持有并随固件常驻。[事件接口](../../services/app_event/app_event.h) · [队列实现](../../services/app_event/app_event.c)
