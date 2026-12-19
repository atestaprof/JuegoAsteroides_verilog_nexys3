// Generador de relojes para Xilinx Spartan-6 (Digilent Nexys 3, 100 MHz -> 50 MHz y 25 MHz)
module vga_pll (
	input  wire clock_100,
	input  wire reset,
	output wire clk_50,
	output wire clk_25,
	output wire locked
);

	wire clk_100_ibufg;
	wire clk0_dcm;
	wire clkfb_bufg;
	wire clkdv_dcm;
	wire clkfx_dcm;

	IBUFG u_ibufg (
		.I (clock_100),
		.O (clk_100_ibufg)
	);

	DCM_SP #(
		.CLKDV_DIVIDE          (2.0),     // 100 MHz / 2 = 50 MHz
		.CLKFX_DIVIDE          (8),       // 100 MHz * 2 / 8 = 25 MHz
		.CLKFX_MULTIPLY        (2),
		.CLKIN_DIVIDE_BY_2     ("FALSE"),
		.CLKIN_PERIOD          (10.0),    // Periodo de entrada 10 ns (100 MHz)
		.CLKOUT_PHASE_SHIFT    ("NONE"),
		.CLK_FEEDBACK          ("1X"),
		.DESKEW_ADJUST         ("SYSTEM_SYNCHRONOUS"),
		.DFS_FREQUENCY_MODE    ("LOW"),
		.DLL_FREQUENCY_MODE    ("LOW"),
		.DUTY_CYCLE_CORRECTION ("TRUE"),
		.FACTORY_JF            (16'hC080),
		.PHASE_SHIFT           (0),
		.STARTUP_WAIT          ("FALSE")
	) u_dcm_sp (
		.CLKIN    (clk_100_ibufg),
		.CLKFB    (clkfb_bufg),
		.RST      (reset),
		.DSSEN    (1'b0),
		.PSINCDEC (1'b0),
		.PSEN     (1'b0),
		.PSCLK    (1'b0),
		.CLK0     (clk0_dcm),
		.CLK90    (),
		.CLK180   (),
		.CLK270   (),
		.CLK2X    (),
		.CLK2X180 (),
		.CLKDV    (clkdv_dcm),
		.CLKFX    (clkfx_dcm),
		.CLKFX180 (),
		.LOCKED   (locked),
		.PSDONE   (),
		.STATUS   ()
	);

	BUFG u_bufg_fb (
		.I (clk0_dcm),
		.O (clkfb_bufg)
	);

	BUFG u_bufg_50 (
		.I (clkdv_dcm),
		.O (clk_50)
	);

	BUFG u_bufg_25 (
		.I (clkfx_dcm),
		.O (clk_25)
	);

endmodule
