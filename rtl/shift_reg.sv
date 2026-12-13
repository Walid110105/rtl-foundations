module shift_reg #(parameter int WIDTH = 8) (
  input  logic             clk, rst_n,
  input  logic             en, load, dir, ser_in,
  input  logic [WIDTH-1:0] par_in,
  output logic             ser_out,
  output logic [WIDTH-1:0] par_out
);
  logic [WIDTH-1:0] sr_q;

  always_ff @(posedge clk) begin
    if (!rst_n)      sr_q <= '0;
    else if (load)   sr_q <= par_in;
    else if (en) begin
      if (dir == 1'b0) sr_q <= {sr_q[WIDTH-2:0], ser_in};   // gauche
      else             sr_q <= {ser_in, sr_q[WIDTH-1:1]};   // droite : ser_in entre par le MSB
    end
  end

  assign ser_out = (dir == 1'b0) ? sr_q[WIDTH-1] : sr_q[0];
  assign par_out = sr_q;
endmodule
