// ROM síncrona de 1 ciclo para pantalla de fondo inicial (Spartan-6 BRAM)
module back_rom (
	input  wire [14:0] address,
	input  wire        clock,
	output reg  [2:0]  q
);

	reg [2:0] rom [0:19199];

	initial begin
		$readmemb("mem/astback.mem", rom);
	end

	always @(posedge clock) begin
		q <= rom[address];
	end

endmodule
