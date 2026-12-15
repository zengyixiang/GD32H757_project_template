# 架构

本工程面向 GD32H757，以 C11、FreeRTOS 和 CMake 构建 `C8_GCC`。默认板卡为 `gd32h757_eval`，`my_product_v1` 展示共用应用与 BSP 时如何替换硬件映射。

## 目录和编译依赖

| 目录 | 职责和入口 |
| --- | --- |
| [app/](../../app/) | `main()`、应用初始化、任务创建、事件分发和诊断命令 |
| [services/](../../services/) | 按键、通信、显示、传感器、存储和升级等业务服务，应用事件队列 |
| [board/](../../board/) | 板卡选择、供电、时钟和引脚策略、外设实例及硬件版本检测，统一导出 `project_board` |
| [components/](../../components/) | 自研公共工具、CLI、硬件版本算法、EEPROM 和传感器协议等 |
| [bsp/](../../bsp/) | GPIO、LED、按键、UART 及 ADC、I²C 等通用外设接口 |
| [drivers/](../../drivers/) | CMSIS、GD32H7xx 标准外设库、USBHS 底层驱动源码 |
| [middleware/](../../middleware/) | FreeRTOS、FreeRTOS-Plus-CLI、EasyLogger、第三方源码与适配层 |
| [startup/](../../startup/) | 复位向量、`SystemInit()`、系统调用、中断入口和异常输出 |
| [linker/](../../linker/) | 片内 Flash 和 RAM 的链接布局 |
| [config/](../../config/) | 通用配置、FreeRTOS 和中间件配置、固件版本 |
| [cmake/](../../cmake/)、[scripts/](../../scripts/)、[tools/](../../tools/) | 交叉编译工具链、构建及调试脚本、资源转换工具 |
| [assets/](../../assets/)、[ai-docs/](../) | 原始 UI、Web、媒体资源及项目文档。生成的资源代码由相应功能接入构建 |

主要链接依赖由各目录的 `CMakeLists.txt` 声明。

~~~text
app_lib          -> services_lib, project_board, components_lib, middleware_lib
services_lib     -> project_board, components_lib, middleware_lib
project_board    -> 选定的板卡 target
板卡 target      -> bsp_lib, components_lib, middleware_lib
bsp_lib          -> drivers_lib, FreeRTOS Kernel
components_lib   -> FreeRTOS Kernel 和 FreeRTOS-Plus-CLI（CLI 组件）
middleware_lib   -> FreeRTOS、日志及其他中间件 target
drivers_lib      -> GD32H7xx 标准外设库和 CMSIS
~~~

顶层 `C8_GCC` 直接编译 `main.c` 和 `startup/` 的源文件，并链接各层。中断入口转发到 FreeRTOS、板级 UART 和异常处理。板级代码将引脚、外设实例和器件总线绑定到 BSP 与通用组件，应用层经所选板卡导出的头文件访问公共板级接口。[顶层 CMake](../../CMakeLists.txt) · [启动目标](../../startup/CMakeLists.txt) · [构建入口](../build.md)

## 启动与任务

1. `Reset_Handler` 清零启动代码指定的 AXI SRAM 区域，搬运 `.data` 并清零 `.bss`。随后调用 `SystemInit()`、`__libc_init_array()` 和 `main()`。当前 `SystemInit()` 选择 HXTAL 经 PLL0 的 600 MHz 配置。[复位入口](../../startup/startup_gd32h7xx.S) · [系统时钟](../../startup/system_gd32h7xx.c)
2. `main()` 先调用 `board_early_init()`。评估板先置位系统电源锁存，再处理 TCM 选项字节、MPU、Fault、Cache 和 NVIC 优先级分组。代码设定 ITCM 64 KiB、DTCM 128 KiB，当前生效值不匹配且写入成功时触发一次系统复位。随后 `main()` 创建 `app_start_task` 并启动调度器。[应用入口](../../app/main.c) · [板级系统初始化](../../board/gd32h757_eval/board_system.c) · [评估板供电](../../board/gd32h757_eval/board_power.c)
3. `app_start_task` 依次运行 `board_init()`、`app_init()` 和 `app_task_create()`，最后删除自身。板级初始化依次处理时钟、引脚、供电、SDRAM、硬件版本、LED、按键、I²C、ADC、UART、EEPROM 和环境传感器。应用初始化日志、CLI、应用事件等模块与服务，并启动事件、显示、通信、按键和 CLI 任务。日志 port 管理自己的异步输出任务。[板级入口](../../board/gd32h757_eval/board.c) · [应用初始化](../../app/app_init.c) · [任务创建](../../app/app_task.c) · [日志 port](../../middleware/log/easylogger_port.c)
4. 中断入口将 SVC、PendSV 交给 FreeRTOS port，SysTick 在调度器启动后转发。应用 Tick Hook 推进 LVGL 时基，Idle Hook 重载 FWDGT。USART 接收和 DMA1 通道 7 完成中断经板级 UART 转发给 BSP。[中断入口](../../startup/gd32h7xx_it.c) · [FreeRTOS 配置](../../config/FreeRTOSConfig.h)

## 应用事件与串口数据流

- 用户键上升沿由 `key_task` 组装为 `APP_EVENT_KEY_USER_PRESSED`，经 `app_event` 队列送至 `app_event_task`，再将页面切换请求投递给显示队列。界面发出的 `APP_EVENT_UI_SEND_CMD` 经同一事件任务投递到通信队列。通信模块的文本通知经事件队列转发给显示任务。事件和命令队列按值传递消息。[事件队列](../../services/app_event/app_event.c) · [事件分发](../../app/app_task.c) · [显示服务](../../services/display_service/display_service.c) · [通信服务](../../services/comm_service/comm_service.c)
- `display_service` 将板级显示和触摸回调传给 LVGL port。显示任务处理命令队列、`ui_tick()` 和 `lvgl_port_timer_handler()`，页面和控件位于 `services/display_service/ui/`。[界面代码](../../services/display_service/ui/) · [LVGL port](../../middleware/lvgl/lvgl_port.c)
- UART RX 中断将字节送进 FreeRTOS Stream Buffer。CLI 任务读字节并调用 FreeRTOS-Plus-CLI。日志和 CLI 的输出都经过 `board_uart_write_buffer()`，常规任务输出由 BSP 的 TX 互斥锁串行化，DMA 发送完成后唤醒等待任务。异常输出使用独立的轮询路径。[UART BSP](../../bsp/uart/bsp_uart.c) · [CLI](../../components/cli/cli.c) · [异常输出](../../startup/panic_fault.c)

## 板卡映射与实现状态

下表记录当前固件选择的实例。实际接线、引脚电气属性和共享资源需按对应版本的原理图核实，再登记到[硬件资源分配表](../reference/hardware/pin-map.md)。表中的 I²C 映射尚未通过外设读写验证。

| 板卡 | 调试 UART，115200 baud | EEPROM / 环境传感器 I²C 映射 | 供电实现 |
| --- | --- | --- | --- |
| `gd32h757_eval` | USART0，TX `PA9`、RX `PA10`，AF7 | I²C0 / I²C1 | 已实现系统电源锁存及传感器供电 |
| `my_product_v1` | USART2，TX `PB10`、RX `PB11`，AF7 | I²C2 / I²C3 | 提供空实现 |

两块板均配置 ADC2 通道 12 作为硬件版本输入，板级将 12 位 ADC 原始值按 3000 mV 参考电压换算，通用组件求 8 次样本的平均值并分类。同一产品的硬件修订可由板级版本映射区分，采用不同板级连接的产品由独立板卡目录承载。[评估板版本输入](../../board/gd32h757_eval/board_hw_version.c) · [产品板版本输入](../../board/my_product_v1/board_hw_version.c) · [硬件版本组件](../reference/components.md#硬件版本识别)

FreeRTOS、事件队列、UART、日志和 CLI 已实现。两块板的 ADC/I²C、显示、触摸和 SDRAM 含占位路径。通信协议、升级、FatFs、lwIP、LVGL、USB、MicroPython 和 cJSON 也包含模板占位实现。FlashDB 子模块已登记，默认固件未接入。实板验收边界和已核实的接口用法见[已知问题和限制](../maintenance/known-issues.md)、[组件清单](../reference/components.md)及[官方示例](../reference/examples.md)。
