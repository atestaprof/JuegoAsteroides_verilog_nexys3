# Asteroid Blaster

A Game Project in Verilog with the DE1-SOC FPGA chip. 

This was made in collaboration with Chin Hou Ren (Github: @chinhouren) for Computational Organization at the University of Toronto. Note that this was written in verilog, a hardware descriptive language designed for FPGAs. 

Grade received for this project: 100%.

Resolution: 160x120 @ 50Mhz clock speed
Colour: 3-bits

To run:

- First, get your hands on some FPGA chip that is able to run verilog, the descriptive hardware language (De1-Soc was used in this project)

- Connect a keyboard to the FPGA

- Run this project on Quartus, importing all .v files into a project and run ab.v (ab.v is the top module)

To play:

- Press space to syncronous reset.***

***IMPORTANT! Otherwise, linear-feedback register will not work and the "random" aspect of the game is omitted.

- Press enter to start the game.

- Controls are listed on the side bar of the main game, using W for Shoot, A for left-move, D for right-move.

- You must dodge the asteroids, or shoot them. Shoot has an ammo cooldown.

- Once you have been hit by an asteroid, you will lose a life shown among the 5 total lives you have on the right side of the screen.

- If you lose all lives, the game is over. To play again, simply press the space bar again to reset.

---

## Port a Digilent Nexys 3 (Xilinx ISE 14.7 / Spartan-6)

Esta rama (`port/nexys3`) adapta el proyecto original de **Altera DE1-SoC / Quartus** a la tarjeta **Digilent Nexys 3** (`xc6slx16-3csg324`, Xilinx ISE 14.7), manteniendo la resolución de `160×120` a 3 bits de color y el soporte de teclado PS/2 (USB-HID emulado).

### Resumen de migración Altera/Quartus → Xilinx ISE 14.7

| Componente | Implementación original (DE1-SoC) | Adaptación Nexys 3 (`xc6slx16-3csg324`) | Archivo(s) |
| :--- | :--- | :--- | :--- |
| **Generación de reloj** | `altpll` (50 MHz → 25 MHz) | `IBUFG` + `DCM_SP` + `BUFG` (100 MHz `V10` → `clk_50` 50 MHz y `clk_25` 25 MHz) | [vga_pll.v](vga_pll.v) |
| **Framebuffer VGA** | `altsyncram` `DUAL_PORT` con `astback.mif` | RAM *Simple Dual-Port* síncrona inferida (`19,200 × 3`) con `$readmemb("mem/astback.mem")` | [vga_adapter.v](vga_adapter.v) |
| **ROMs de fondo / Game Over** | `altsyncram` `ROM` con `.mif` (`back_rom2_bb.v` black-box) | ROMs síncronas de 1 ciclo (`19,200 × 3`) con `$readmemb` (`mem/astback.mem`, `mem/gameover.mem`); `back_rom2_bb.v` excluido | [back_rom.v](back_rom.v), [back_rom2.v](back_rom2.v), [scripts/mif2mem.py](scripts/mif2mem.py) |
| **Salida VGA y *blanking*** | DAC ADV7123 de 10 bits/canal + `VGA_BLANK_N` | Red R-2R pasiva de 8 bits (`VGA_R[2:0]`, `VGA_G[2:0]`, `VGA_B[1:0]`) + enmascarado combinacional a `0` cuando `VGA_BLANK == 0` | [vga_controller.v](vga_controller.v), [top_nexys3.v](top_nexys3.v) |
| **Reset y nivel superior** | `KEY[0]` *active-low* en `ab.v` | Wrapper `top_nexys3` con reset invertido (`~btn_reset & pll_locked`) mapeado a `BTNS` (`B8`) y reloj `CLOCK_25` en `ab.v` | [top_nexys3.v](top_nexys3.v), [ab.v](ab.v), [ucf/nexys3.ucf](ucf/nexys3.ucf) |
| **Sintaxis Verilog-2001** | Asignación bloqueante `=` en `always @(posedge clk)` (`y_hold`) y `collide` antes de `y_check1..8` | Corregido a no bloqueante (`<=`) en `bar.v:94` y reordenamiento de señales en `ab.v` | [bar.v](bar.v), [ab.v](ab.v) |

### Diagramas de flujo de diseño

#### 1. Flujo de Diseño y Compilación (Toolchain)

```mermaid
%%{init: {'flowchart': {'htmlLabels': false, 'nodeSpacing': 40, 'rankSpacing': 45, 'padding': 16}}}%%
flowchart LR
    A["astback.mif\ngameover.mif"] --> B["scripts/mif2mem.py\n(19,200 x 3 bits)"]
    B --> C["mem/astback.mem\nmem/gameover.mem"]
    C --> D["RTL Adaptado\ntop_nexys3 + vga_*"]
    D --> E["Simulacion iverilog\ny vvp (17 ms)"]
    D --> F["Contenedor ISE 14.7\n(xilinx-ise-147)"]
    F --> G["xst -> ngdbuild\n-> map -> par"]
    G --> H["trce -> bitgen\nbuild/top_nexys3.bit"]
    H --> I["Programacion Nexys 3\nopenFPGALoader"]
```

#### 2. Arquitectura Hardware en Nexys 3

```mermaid
%%{init: {'flowchart': {'htmlLabels': false, 'nodeSpacing': 40, 'rankSpacing': 45, 'padding': 16}}}%%
flowchart LR
    CLK["OSC_CLK 100 MHz\nPin V10 (GCLK)"] --> PLL["vga_pll (DCM_SP)\nIBUFG + BUFG"]
    PLL --> C50["clk_50 (50 MHz)\nBUFG"]
    PLL --> C25["clk_25 (25 MHz)\nBUFG"]
    C50 --> GAME["ab.v + PS2_Controller\nLogica y sprites"]
    PS2["PS2_CLK (L12)\nPS2_DAT (J13)"] <--> GAME
    GAME -->|"plot, x, y, colour"| FB["VideoMemory BRAM\n19,200 x 3 (Dual)"]
    C50 --> FB
    C25 --> FB
    C25 --> VGAC["vga_controller\nBlanking Mask = 0"]
    FB -->|"pixel_colour"| VGAC
    VGAC --> VGAOUT["VGA 8-bit R-2R\nR[2:0] G[2:0] B[1:0]\nHSYNC / VSYNC"]
```

### Resultados de verificación y métricas de implementación

#### Simulación funcional (`iverilog -g2001 -Wall` + `vvp`, 17 ms)
- **ROMs inicializadas (`.mem`):** `back_rom[19160] = 111`, `back_rom2[19160] = 000`.
- **Sincronía y *blanking* VGA:** `hs_pulses = 531`, `vs_pulses = 1`, `blank_errors = 0` (`PASS`).

#### Síntesis, Place & Route y Temporización (Xilinx ISE 14.7 — `xc6slx16-3csg324`)

| Categoría | Recurso / Métrica | Resultado |
| :--- | :--- | :--- |
| **Memoria (BRAM)** | `RAMB16BWERs` | **11 / 32 (34%)** |
| | `RAMB8BWERs` | **0 / 64 (0%)** |
| | Distributed RAM (`LUTs as Memory`) | **0 / 2,176 (0%)** |
| **Lógica y Latches** | Slice Registers (Flip-Flops) | **812 / 18,224 (4%)** |
| | Slice LUTs | **1,175 / 9,112 (12%)** |
| | Occupied Slices | **379 / 2,278 (16%)** |
| | Latches (`Latches` / `Latch-thrus`) | **0** / **0** |
| **Temporización (`trce`)** | `clk_50` (`TS_u_pll_clkdv_dcm`) | Setup Slack: **+9.739 ns** · Hold Slack: **+0.308 ns** |
| | `clk_25` (`TS_u_pll_clkfx_dcm`) | Setup Slack: **+34.091 ns** · Hold Slack: **+0.413 ns** |
| | Timing Errors | **0** en **177,317** rutas analizadas |
| **Bitstream (`bitgen`)** | DRC / Salida | **0 errors, 0 warnings** · `build/top_nexys3.bit` (**454 KB**) |

### Guía rápida de compilación y programación

```bash
# 1. Convertir archivos .mif a .mem (si se modifican las imágenes)
./scripts/mif2mem.py

# 2. Compilar en Xilinx ISE 14.7 dentro del contenedor Podman/Distrobox
podman exec -w "$(pwd)" xilinx-ise-147 ./scripts/build_ise.sh

# 3. Programar la Digilent Nexys 3
openFPGALoader -b nexys3 build/top_nexys3.bit
```
