# 构建

在仓库根目录执行命令。构建需要 CMake 3.22 或更新版本、Ninja，以及加入 `PATH` 的 Arm GNU Toolchain（`arm-none-eabi-gcc`、`arm-none-eabi-objcopy` 等）。

首次检出时初始化默认固件实际使用的两个子模块。FlashDB 的 gitlink 已登记，当前 CMake 目标未接入 FlashDB。

~~~powershell
git submodule update --init --recursive -- middleware/freertos/FreeRTOS-Kernel middleware/log/EasyLogger
~~~

## Debug 与 Release

~~~powershell
cmake --preset Debug
cmake --build --preset Debug

cmake --preset Release
cmake --build --preset Release
~~~

| 配置 | 选项 | 输出目录 |
| --- | --- | --- |
| Debug | `-O0 -g3`，定义 `DEBUG` | `build/Debug/` |
| Release | `-Os -g0`，定义 `NDEBUG` | `build/Release/` |

两个 preset 均通过 Ninja 构建 `C8_GCC`。每个输出目录生成 `C8_GCC.elf`、`C8_GCC.hex`、`C8_GCC.bin`、`C8_GCC.map` 和 `compile_commands.json`。生成文件保留在本地。

- [CMakePresets.json](../CMakePresets.json) 定义 generator、输出目录、工具链和构建配置。
- [CMakeLists.txt](../CMakeLists.txt) 启用 C11（含 GNU 扩展）和汇编，链接各层并生成 HEX 与 BIN。
- [工具链文件](../cmake/arm-none-eabi-gcc.cmake) 使用 Cortex-M7、Thumb、FPv5-D16、硬浮点 ABI 和 newlib-nano，使用[片内 Flash 链接脚本](../linker/gd32h7xx_xM_flash.ld)。链接器须识别脚本中的 `READONLY` 语法。
- [cmake/common_flags.cmake](../cmake/common_flags.cmake) 集中定义各构建类型的 `DEBUG` 和 `NDEBUG`。
- [scripts/build.ps1](../scripts/build.ps1) 执行 Debug 配置和构建。

## PowerShell 任务菜单

在工程根目录运行 [scripts/tasks.ps1](../scripts/tasks.ps1)，输入编号执行一个任务，直接回车退出。Orca 的项目快捷命令也可以填写 `.\scripts\tasks.ps1`。

~~~powershell
.\scripts\tasks.ps1
.\scripts\tasks.ps1 -Task 'CMake: Build Debug'
.\scripts\tasks.ps1 -Task 'OpenOCD: Flash Debug' -DryRun
~~~

菜单按 [.vscode/tasks.json](../.vscode/tasks.json) 中的顺序生成。`-Task` 按完整名称选择任务，`-DryRun` 只预览依赖顺序、工作目录和命令。脚本支持当前工程的 `process` 任务，按 `dependsOn` 顺序串行执行，展开 `${workspaceFolder}`，任一步失败即停止。执行烧录任务前请核对[板卡配置](#选择板卡)和[烧录要求](debug.md)。

## 选择板卡

[board/CMakeLists.txt](../board/CMakeLists.txt) 通过缓存变量 `PROJECT_BOARD` 选择板卡，并向上层提供 `project_board`。新建构建目录时默认选择 `gd32h757_eval`。Debug 和 Release 各自保留最近配置的板卡。切换 Debug 到产品板示例及切回默认板的命令如下。

~~~powershell
cmake --preset Debug -DPROJECT_BOARD=my_product_v1
cmake --build --preset Debug

cmake --preset Debug -DPROJECT_BOARD=gd32h757_eval
cmake --build --preset Debug
~~~

Release 可用同样方式设置 `PROJECT_BOARD`。烧录前核对生成 ELF 所在构建目录的板卡配置。[烧录与调试](debug.md)
