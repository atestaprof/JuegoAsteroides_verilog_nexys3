// Modelos conductuales mínimos para simulación en Icarus Verilog (no usar en síntesis)
`timescale 1ns / 1ps

module IBUFG (
	input  wire I,
	output wire O
);
	assign O = I;
endmodule

module BUFG (
	input  wire I,
	output wire O
);
	assign O = I;
endmodule

module DCM_SP #(
	parameter real    CLKDV_DIVIDE          = 2.0,
	parameter integer CLKFX_DIVIDE          = 8,
	parameter integer CLKFX_MULTIPLY        = 2,
	parameter         CLKIN_DIVIDE_BY_2     = "FALSE",
	parameter real    CLKIN_PERIOD          = 10.0,
	parameter         CLKOUT_PHASE_SHIFT    = "NONE",
	parameter         CLK_FEEDBACK          = "1X",
	parameter         DESKEW_ADJUST         = "SYSTEM_SYNCHRONOUS",
	parameter         DFS_FREQUENCY_MODE    = "LOW",
	parameter         DLL_FREQUENCY_MODE    = "LOW",
	parameter         DUTY_CYCLE_CORRECTION = "TRUE",
	parameter [15:0]  FACTORY_JF            = 16'hC080,
	parameter integer PHASE_SHIFT           = 0,
	parameter         STARTUP_WAIT          = "FALSE"
) (
	input  wire       CLKIN,
	input  wire       CLKFB,
	input  wire       RST,
	input  wire       DSSEN,
	input  wire       PSINCDEC,
	input  wire       PSEN,
	input  wire       PSCLK,
	output wire       CLK0,
	output wire       CLK90,
	output wire       CLK180,
	output wire       CLK270,
	output wire       CLK2X,
	output wire       CLK2X180,
	output reg        CLKDV  = 1'b0,
	output reg        CLKFX  = 1'b0,
	output wire       CLKFX180,
	output reg        LOCKED = 1'b0,
	output wire       PSDONE,
	output wire [7:0] STATUS
);
	assign CLK0     = CLKIN;
	assign CLK90    = 1'b0;
	assign CLK180   = ~CLKIN;
	assign CLK270   = 1'b0;
	assign CLK2X    = CLKIN;
	assign CLK2X180 = ~CLKIN;
	assign CLKFX180 = ~CLKFX;
	assign PSDONE   = 1'b0;
	assign STATUS   = 8'b0;

	reg [3:0] lock_cnt = 4'd0;

	always @(posedge CLKIN or posedge RST) begin
		if (RST) begin
			CLKDV    <= 1'b0;
			CLKFX    <= 1'b0;
			LOCKED   <= 1'b0;
			lock_cnt <= 4'd0;
		end else begin
			CLKDV <= ~CLKDV; // 100 MHz -> 50 MHz
			if (CLKDV)
				CLKFX <= ~CLKFX; // 50 MHz -> 25 MHz
			if (lock_cnt < 4'd8)
				lock_cnt <= lock_cnt + 4'd1;
			else
				LOCKED <= 1'b1;
		end
	end
endmodule
