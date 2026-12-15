# 已知问题和限制

以下条目于 2026-12-11 按仓库源码、构建配置或历史记录核对。实板状态见各项的核实说明。

| 对象和适用范围 | 触发条件与实际行为 | 处理方式及核实状态 |
| --- | --- | --- |
| ADC 与硬件版本，两块板的默认固件 | `bsp_adc_read()` 固定返回 `0U`。硬件版本采样仍返回成功，算法把 0 mV 分到版本码 1，`info` 可显示有效。VBAT 等板级 ADC 读数也来自占位值。 | 以实际 ADC 采样及板上已知电压验证硬件版本或 VBAT。已核实源码。[ADC BSP](../../bsp/adc/bsp_adc.c) · [板级采样](../../board/gd32h757_eval/board_hw_version.c) · [版本算法](../../components/hardware_version/hardware_version.c) |
| I²C、24C02 和 GXHT30，两块板的默认固件 | BSP 初始化仅保存配置并使能时钟。写操作返回请求长度，读操作填零并返回长度，内存读写忽略寄存器地址。设备接口因此可能返回成功，GXHT30 还会把全零输入换算为 −45 °C、0% RH。 | 接入真实 I²C 驱动后，在相应板卡验证设备应答、读写和有效测量值。已核实源码。[I²C BSP](../../bsp/i2c/bsp_i2c.c) · [EEPROM](../../components/devices/eeprom/at24c02/at24c02.c) · [传感器](../../components/devices/sensors/gxht30/gxht30.c) |
| GXHT30 样本完整性，两块板共用器件组件 | `gxht30_read_sample()` 读取 6 字节，只解码第 0、1、3、4 字节，当前实现未校验其余两字节的 CRC。 | 对数据完整性有要求时，按器件资料实现和验证 CRC 后再验收。已核实源码行为。[GXHT30 实现](../../components/devices/sensors/gxht30/gxht30.c) |
| UART TX DMA，两块板、默认 DMA 配置 | 调度器运行时，常规发送把调用方缓冲区地址交给 DMA，按 32 字节 Cache line 清理 D-Cache，使用 `portMAX_DELAY` 等待完成中断。如果完成中断没有释放信号量，发送任务会一直等待。 | 调整 UART 时核对 DMA 可访问区、缓冲区生命周期、Cache 维护和完成中断优先级。异常输出沿用轮询路径。已核实源码和 SDK 示例。[UART BSP](../../bsp/uart/bsp_uart.c) · [CMSIS Cache](../../drivers/cmsis/cachel1_armv7.h) · [官方示例](../reference/examples.md) |
| OpenOCD 烧录，Debug 和 Release | 已运行的 FWDGT 可能在目标停核并长时间擦写时触发复位。任务在擦写前写入 `DBG_CTL4.FWDGT_HOLD`。 | 采用当前 VS Code 烧录任务，检查校验和复位结果。已核实任务和 SDK 位定义，板上复现未在本次核对中执行。[烧录任务](../../.vscode/tasks.json) · [DBG 寄存器定义](../../drivers/gd32h7xx/Include/gd32h7xx_dbg.h) |
| 非对齐访问陷阱与 USBHS，当前两块板的 `board_system_fault_trap_init()` | 两板均保留 `SCB_CCR_UNALIGN_TRP_Msk` 为注释。板级注释记录启用后可能影响官方 USB 库的非对齐访问。当前构建仅接入 USB 占位入口。 | 启用陷阱或接入 USBHS 前，用实际 USB 源码和目标板核实访问对齐。已核实当前配置和注释，USB 故障原因待实板验证。[系统初始化](../../board/gd32h757_eval/board_system.c) · [USB Device 构建](../../middleware/usb_device/CMakeLists.txt) |
