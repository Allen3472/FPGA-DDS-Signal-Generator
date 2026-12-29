# FPGA-DDS-Signal-Generator

基于 **Xilinx Basys3 (`xc7a35tcpg236-1`, 100 MHz)** 与 **Verilog HDL** 的多功能 DDS（Direct Digital Synthesis，直接数字频率合成）信号发生器，配套 Python `.coe` 查找表生成脚本、行为级 Testbench 与 12 路片上 ILA 调试配置。

---

## 核心参数与功能

| 参数 | 指标 |
| :--- | :--- |
| **目标平台** | Xilinx Basys3 (`xc7a35tcpg236-1`)，100 MHz 板载晶振 |
| **开发工具** | Vivado 2018.3 (Block Memory Generator、ILA、XSim) · Python 3 |
| **相位累加器位宽** | 32 bit（频率分辨率 $f_{\text{clk}} / 2^{32} \approx 0.0233\text{ Hz}$） |
| **查找表 (ROM)** | `4096 × 12-bit` 单端口 Block ROM（含 2048 直流偏置，输出范围 `0 ~ 4095`） |
| **频率调节** | 默认 `10 kHz`（`FTW = 429,497`），范围 `100 Hz ~ 1 MHz`（上下限防溢出保护） |
| **步进档位** | `100 Hz` (`step_sel=0`) / `1 kHz` (`step_sel=1`) / `10 kHz` (`step_sel=2`) 循环切换 |
| **相位调节** | 每次按压 `+45°`（`PTW_STEP = 512 / 4096`）自动回绕 + 一键清零 |
| **按键消抖** | 5 路独立两级触发器同步打拍 + `20 ms`（2,000,000 周期）滤波 + 单周期脉冲 |

---

## 系统架构

```mermaid
flowchart LR
    BTN["5 路机械按键\nbtn_u/d/r/l/c"] --> DEB["key_debounce ×5\n两级同步 + 20ms 滤波"]
    DEB --> FC["freq_ctrl\n三档步进 & 防溢出 FTW"]
    DEB --> PC["phase_ctrl\n+45° 移相 & 清零 PTW"]
    FC --> DDS["dds_core\n32 位相位累加器"]
    PC --> DDS
    DDS -->|"rom_addr (12-bit 寄存)"| ROM["blk_mem_gen_0\n4096×12-bit 正弦 ROM"]
    ROM -->|"wave_data (12-bit)"| ILA["ila_0\n12 路片上逻辑分析仪"]
    FC --> LED["LED[3:0]\n状态指示"]
    PC --> LED
```

---

## 目录结构

```text
FPGA-DDS-Signal-Generator/
├── rtl/
│   ├── top_dds_v2.v       # 顶层模块：例化消抖、频相控制、DDS 核心、ROM 与 ILA
│   ├── dds_core.v         # 32 位相位累加器 + 相位偏置叠加 + 寄存地址输出
│   ├── freq_ctrl.v        # 100Hz/1kHz/10kHz 三档步进切换与 FTW 上下限保护
│   ├── phase_ctrl.v       # +45° 步进循环移相与一键清零
│   └── key_debounce.v     # 两级同步防亚稳态 + 20ms 计数滤波 + 上升沿单周期脉冲
├── sim/
│   └── tb_top_dds_v2.v    # 覆盖毛刺过滤与 5 键功能的 110ms 激励仿真平台
├── constraints/
│   └── pins.xdc           # Basys3 真实物理引脚与 100MHz 时钟约束
├── scripts/
│   ├── gen_coe.py         # Python 生成满 4096 点带 2048 偏置的正弦波 .coe 脚本
│   └── sin_rom.coe        # 预生成的 4096×12-bit 十进制波形初始化文件
└── ip/
    └── blk_mem_gen_0.xci  # Block Memory Generator IP 配置参考
```

---

## Basys3 引脚映射与状态指示

| 信号名 | 物理引脚 | 功能说明 |
| :--- | :--- | :--- |
| `clk` | `W5` | 100 MHz 系统主时钟（`period = 10.00 ns`） |
| `rst_n` | `V17` | 低电平有效复位开关（`SW0`） |
| `btn_u` | `T18` | 频率增加（按当前步进档位递增，上限 `1 MHz`） |
| `btn_d` | `U17` | 频率减小（按当前步进档位递减，下限 `100 Hz`） |
| `btn_r` | `T17` | 循环切换步进档位：`10 kHz → 100 Hz → 1 kHz` |
| `btn_l` | `W19` | 相位超前 `+45°`（`curr_ptw += 512`，满 `4096` 自动回绕） |
| `btn_c` | `U18` | 相位一键清零（`curr_ptw <= 0`） |
| `led[1:0]` | `E19`, `U16` | 当前步进档位（`00`: 100Hz / `01`: 1kHz / `10`: 10kHz） |
| `led[2]` | `U19` | 相位非零指示（`curr_ptw != 0` 点亮） |
| `led[3]` | `V19` | 频率偏离默认 `10 kHz` 指示（`curr_ftw != 429497` 点亮） |

---

## 关键工程细节与片上 ILA 排障复盘

1. **异步按键防亚稳态与毛刺抑制**：`key_debounce.v` 先对原始机械按键打两拍（`key_r0` → `key_r1`）消除跨时钟域亚稳态，再用 `21-bit` 计数器滤波满 `20 ms`（`CNT_MAX = 21'd1_999_999`），最后做上升沿检测输出 `10 ns` 单周期脉冲。`tb_top_dds_v2.v` 专门包含 `2 ms` 短抖动毛刺测试（应无响应）。
2. **消除 `REQP-1839/1840` BRAM 警告**：`dds_core.v` 中 `rom_addr` 不带异步复位，仅在时钟上升沿寄存 `addr_next` 后驱动 Block ROM 地址口，避免异步复位寄存器直驱 RAMB 地址端。
3. **避免 ILA Hold 时序违例**：片上调试时 `ila_0` 的 `probe0` 接入 `rst_n` 而非时钟网络，共配置 12 路探针（采样深度 `8192`）：
   - `probe0`: `rst_n` · `probe1`: `phase_acc[31:0]` · `probe2`: `rom_addr[11:0]` · `probe3`: `wave_data[11:0]`
   - `probe4`: `curr_ftw[31:0]` · `probe5`: `curr_ptw[11:0]` · `probe6`: `step_sel[1:0]`
   - `probe7~11`: `pulse_freq_up`、`pulse_freq_down`、`pulse_step`、`pulse_phase_up`、`pulse_phase_clr`
4. **两次关键硬件故障定位**：
   - **ROM 输出恒零**：排查发现早期 Block ROM 例化时使能端 `ena` 悬空未拉高；改为 **Always Enabled** 后恢复正常。
   - **波形局部零电平死区**：ILA 抓取 `wave_data` 发现周期末尾出现连续零值，定位为手工 `.coe` 点数不足 `4096`；改用 `scripts/gen_coe.py` 严格生成满 `4096` 点无符号正弦表后死区消除。

---

## 实现资源与时序收敛（Vivado 2018.3）

基于 `top_dds_v2_utilization_placed.rpt` 与 `top_dds_v2_timing_summary_routed.rpt`（目标器件 `xc7a35tcpg236-1`，100 MHz 主时钟 `10.00 ns`，**含 12 路 8192 深度 ILA 调试核**）：

| 资源项 | 已用 | 总量 | 占用率 | 说明 |
| :--- | ---: | ---: | ---: | :--- |
| **Slice LUTs** | `1,937` | `20,800` | `9.31%` | 含 DDS 逻辑、消抖与 ILA |
| **Slice Registers (FF)** | `2,897` | `41,600` | `6.96%` | 同步时序寄存器 |
| **Block RAM Tile** | `5` | `50` | `10.00%` | 4096×12-bit ROM + ILA 采样缓存 |
| **DSPs** | `0` | `90` | `0.00%` | 纯逻辑与 BRAM 实现 |
| **Bonded IOB** | `11` | `106` | `10.38%` | 时钟/复位/5 按键/4 LED |

| 时序指标（100 MHz） | 数值 | 违例端点数 | 结论 |
| :--- | :---: | :---: | :--- |
| **WNS** (Worst Negative Slack) | **`+3.252 ns`** | `0` (`TNS = 0.000 ns`) | ✅ Setup 收敛 |
| **WHS** (Worst Hold Slack) | **`+0.013 ns`** | `0` (`THS = 0.000 ns`) | ✅ Hold 收敛 |
| **WPWS** (Worst Pulse Width Slack) | **`+3.750 ns`** | `0` (`TPWS = 0.000 ns`) | ✅ 脉宽收敛 |

---

## 仿真波形与片上实测展示

| Vivado XSim 行为仿真（默认 10 kHz，`FTW=429497`） | Vivado XSim 动态变频（`btn_u` 后 20 kHz，`FTW=858994`） |
| :---: | :---: |
| ![10kHz Default Sim](docs/images/sim_10khz_default.png) | ![20kHz Step Up Sim](docs/images/sim_20khz_step_up.png) |

| 片上 ILA 多探针联合抓波（`top_dds_v2`） | 片上 ILA 8192 深度连续正弦波 |
| :---: | :---: |
| ![ILA v2 Multi-Probe](docs/images/ila_top_dds_v2_capture.png) | ![ILA 8192 Depth Wave](docs/images/ila_8192_depth_wave.png) |

**Basys3 开发板上板实测：**

![Basys3 Board Demo](docs/images/basys3_board_demo.png)

---

## Vivado 复现步骤

1. **生成查找表（可选，已附带预生成文件）**：
   ```bash
   python scripts/gen_coe.py
   ```
2. **创建工程**：在 Vivado 中新建 RTL 工程，器件选择 `xc7a35tcpg236-1`（Basys3），导入 `rtl/*.v`、`sim/tb_top_dds_v2.v` 与 `constraints/pins.xdc`。
3. **配置 IP 核**：
   - `blk_mem_gen_0`（Block Memory Generator）：Single Port ROM，宽度 `12`，深度 `4096`，使能模式选择 **Always Enabled**，加载 `scripts/sin_rom.coe`（亦可参考 `ip/blk_mem_gen_0.xci`）。
   - `ila_0`（Integrated Logic Analyzer）：配置 12 路探针，深度 `8192`，位宽与 `top_dds_v2.v` 例化端口一一对应。
4. **仿真与综合**：先运行 Behavioral Simulation（`tb_top_dds_v2`）验证消抖、变频、移相与清零逻辑，再执行综合、实现并下载比特流，通过 Hardware Manager 打开 ILA 观测片上波形。
