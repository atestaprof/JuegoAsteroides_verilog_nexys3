`timescale 1ns / 1ps

module tb_top_nexys3;

	reg  clk_100 = 1'b0;
	reg  btn_reset = 1'b1;
	wire PS2_CLK;
	wire PS2_DAT;
	wire [2:0] VGA_R;
	wire [2:0] VGA_G;
	wire [1:0] VGA_B;
	wire VGA_HS;
	wire VGA_VS;

	pullup(PS2_CLK);
	pullup(PS2_DAT);

	top_nexys3 dut (
		.clk_100   (clk_100),
		.btn_reset (btn_reset),
		.PS2_CLK   (PS2_CLK),
		.PS2_DAT   (PS2_DAT),
		.VGA_R     (VGA_R),
		.VGA_G     (VGA_G),
		.VGA_B     (VGA_B),
		.VGA_HS    (VGA_HS),
		.VGA_VS    (VGA_VS)
	);

	// Instancia auxiliar de ROMs para verificar lectura directa de .mem
	reg  [14:0] rom_addr = 15'd19160;
	wire [2:0]  rom1_q;
	wire [2:0]  rom2_q;

	back_rom u_test_rom1 (
		.address (rom_addr),
		.clock   (dut.clk_50),
		.q       (rom1_q)
	);

	back_rom2 u_test_rom2 (
		.address (rom_addr),
		.clock   (dut.clk_50),
		.q       (rom2_q)
	);

	// Reloj de 100 MHz (periodo 10 ns)
	always #5 clk_100 = ~clk_100;

	integer hs_pulses = 0;
	integer vs_pulses = 0;
	integer blank_errors = 0;
	reg prev_hs = 1'b1;
	reg prev_vs = 1'b1;

	// Monitoreo continuo de VGA_HS, VGA_VS y enmascarado de blanking
	always @(posedge dut.clk_25) begin
		if (dut.pll_locked && !btn_reset) begin
			if (prev_hs === 1'b1 && VGA_HS === 1'b0)
				hs_pulses = hs_pulses + 1;
			if (prev_vs === 1'b1 && VGA_VS === 1'b0)
				vs_pulses = vs_pulses + 1;
			prev_hs <= VGA_HS;
			prev_vs <= VGA_VS;

			if (dut.u_game.VGA.controller.VGA_BLANK === 1'b0) begin
				if (VGA_R !== 3'b000 || VGA_G !== 3'b000 || VGA_B !== 2'b00) begin
					blank_errors = blank_errors + 1;
					if (blank_errors <= 5)
						$display("ERROR: Color no nulo durante blanking en t=%0t: R=%b G=%b B=%b",
						         $time, VGA_R, VGA_G, VGA_B);
				end
			end
		end
	end

	initial begin
		btn_reset = 1'b1;
		#200;
		btn_reset = 1'b0;

		// Esperar lock del DCM y lectura de ROM
		wait(dut.pll_locked === 1'b1);
		@(posedge dut.clk_50);
		@(posedge dut.clk_50);

		if (rom1_q !== 3'b111) begin
			$display("ERROR: back_rom[19160] esperado 3'b111, obtenido %b", rom1_q);
			$finish_and_return(1);
		end else begin
			$display("OK: back_rom[19160] = %b", rom1_q);
		end

		if (rom2_q !== 3'b000) begin
			$display("ERROR: back_rom2[19160] esperado 3'b000, obtenido %b", rom2_q);
			$finish_and_return(1);
		end else begin
			$display("OK: back_rom2[19160] = %b", rom2_q);
		end

		// Simular 17 ms (~1 cuadro completo VGA a 60 Hz para capturar al menos 1 VSYNC y >500 HSYNC)
		#17000000;

		$display("Resumen VGA: hs_pulses=%0d, vs_pulses=%0d, blank_errors=%0d",
		         hs_pulses, vs_pulses, blank_errors);

		if (hs_pulses < 500 || vs_pulses < 1 || blank_errors != 0) begin
			$display("FAIL: Verificación VGA fallida.");
			$finish_and_return(1);
		end

		$display("PASS: Todas las verificaciones de top_nexys3 superadas.");
		$finish;
	end

endmodule
