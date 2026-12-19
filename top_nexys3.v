// Wrapper de nivel superior para Digilent Nexys 3 (XC6SLX16-3CSG324)
module top_nexys3 (
	input  wire       clk_100,   // Reloj maestro 100 MHz (V10)
	input  wire       btn_reset, // Botón de reset active-high (BTNS / B8)
	inout  wire       PS2_CLK,   // Reloj PS/2 (L12)
	inout  wire       PS2_DAT,   // Datos PS/2 (J13)
	output wire [2:0] VGA_R,     // Rojo 3 bits
	output wire [2:0] VGA_G,     // Verde 3 bits
	output wire [1:0] VGA_B,     // Azul 2 bits
	output wire       VGA_HS,    // Sincronía horizontal
	output wire       VGA_VS     // Sincronía vertical
);

	wire clk_50;
	wire clk_25;
	wire pll_locked;

	wire [9:0] vga_r_10;
	wire [9:0] vga_g_10;
	wire [9:0] vga_b_10;
	wire       vga_clk_unused;
	wire       vga_blank_unused;
	wire       vga_sync_unused;

	// Reset active-low para ab.v: activo cuando btn_reset está presionado o DCM no está bloqueado
	wire [3:0] key_bus = {3'b111, (~btn_reset & pll_locked)};

	vga_pll u_pll (
		.clock_100 (clk_100),
		.reset     (1'b0),
		.clk_50    (clk_50),
		.clk_25    (clk_25),
		.locked    (pll_locked)
	);

	ab u_game (
		.CLOCK_50    (clk_50),
		.CLOCK_25    (clk_25),
		.KEY         (key_bus),
		.SW          (10'b0),
		.PS2_CLK     (PS2_CLK),
		.PS2_DAT     (PS2_DAT),
		.VGA_CLK     (vga_clk_unused),
		.VGA_HS      (VGA_HS),
		.VGA_VS      (VGA_VS),
		.VGA_BLANK_N (vga_blank_unused),
		.VGA_SYNC_N  (vga_sync_unused),
		.VGA_R       (vga_r_10),
		.VGA_G       (vga_g_10),
		.VGA_B       (vga_b_10)
	);

	// Mapeo de 10 bits/canal (DAC DE1-SoC) a 8 bits totales (red R-2R Nexys 3)
	assign VGA_R = vga_r_10[9:7];
	assign VGA_G = vga_g_10[9:7];
	assign VGA_B = vga_b_10[9:8];

endmodule
