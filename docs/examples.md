# 官方示例清单

以下文件由 GigaDevice 的 `GD32H7xx_Firmware_Library_V1.5.0` 提供。源码路径相对于解压后的 SDK 根目录。此次从本机的同级 SDK 目录核对原件。示例针对 GD32H759I-EVAL-V2.0，固件适配需重新核对 GD32H757 的板卡引脚、时钟、内存和中断配置。

| 用途 | 官方源码与构建条件 | 核实内容及本仓库的适配 |
| --- | --- | --- |
| 裸机参考工程和启动基线 | `Template/main.c`、`Template/gd32h7xx_it.c`、`Template/gd32h7xx_libopt.h`。`Template/Keil_project/Project.uvprojx` 选择 GD32H759IM，`Template/IAR_project/Project.ewp` 选择 GD32H759xM。GCC 文件位于 `Firmware/CMSIS/GD/GD32H7xx/Source/GCC/`。 | 对照官方 `SystemInit()`、GCC 复位入口、xM 链接布局及 newlib 系统调用。项目使用 Arm GNU Toolchain 和 FreeRTOS，在板级 early init 配置 MPU、Cache 和中断分组，复位入口仍走 SDK 的 GCC 启动代码。迁入路径、链接脚本差异见[依赖变更记录](dependency-changes.md)。 |
| USART 发送 DMA、完成中断与 D-Cache | `Examples/DMA/RAM_TO_USART/main.c`、`gd32h7xx_it.c`、`gd32h7xx_libopt.h` 和 `readme.txt`。依赖 SDK 的 GD32H759I-EVAL BSP 和标准外设库，示例目录提供裸机源码及外设头配置。 | `main()` 使能 USART DMA 发送，清理发送源的 D-Cache，再启动 DMA。原始源码使用 USART0 与 DMA1 通道 7，`readme.txt` 仍写作 DMA0 通道 0。评估板同样使用 USART0，产品板按 USART2 配置请求，BSP 按 Cache line 扩展清理范围，任务通过信号量等待完成中断。[UART BSP](../bsp/uart/bsp_uart.c) · [评估板映射](../board/gd32h757_eval/board_uart.c) · [产品板映射](../board/my_product_v1/board_uart.c) |
| AXI SRAM 的 MPU 属性与 DMA Cache 维护 | `Examples/CORTEX_M/MPU_Cache/main.c`、`gd32h7xx_it.c`、`gd32h7xx_libopt.h` 和 `readme.txt`。依赖同一 SDK 和评估板 BSP，示例在裸机主循环中观察 DMA 目的缓冲区。 | 示例在可缓存的 AXI SRAM 上比较 DMA 写入与处理 D-Cache 后的读数，`buf_dst` 按 32 字节对齐。项目在 `board_system_init()` 配置 AXI SRAM 的 MPU 属性后启用 Cache。当前 UART 仅对 DMA 发送源执行清理，新增 DMA 接收时应重新核对目的缓冲区的 Cache 维护和所有权。[板级 MPU](../board/gd32h757_eval/board_system.c) · [UART 限制](known-issues.md) |

以上条目已核对原始源码和可用的构建配置。本次登记未构建官方工程或项目固件，也未执行板上验证。
