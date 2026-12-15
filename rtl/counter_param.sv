// counter_param.sv — compteur modulo (MAX+1) paramétrable, reset synchrone
module counter_param #(
  parameter int WIDTH = 8,
  parameter int MAX   = (1 << WIDTH) - 1   // attention: WIDTH=32 déborde un int signé
) (
  input  logic             clk,
  input  logic             rst_n,
  input  logic             en,
  input  logic             clr,
  output logic [WIDTH-1:0] count,
  output logic             tick
);
  localparam logic [WIDTH-1:0] MAX_V = WIDTH'(MAX);

  always_ff @(posedge clk) begin
    if (!rst_n || clr) begin
      count <= '0;
    end else if (en) begin
      if (count == MAX_V) count <= '0;
      else                count <= count + 1'b1;
    end
  end

  assign tick = en && (count == MAX_V);
endmodule
