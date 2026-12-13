// tb_shift_reg.sv — testbench auto-vérifiant du registre à décalage
`timescale 1ns/1ps
module tb_shift_reg;
  localparam int W = 8;
  logic clk = 0, rst_n = 0, en = 0, load = 0, dir = 0, ser_in = 0;
  logic [W-1:0] par_in = '0;
  logic         ser_out;
  logic [W-1:0] par_out;
  logic [W-1:0] model = '0;
  logic [W-1:0] motif = 8'b1100_1010;     // mot à faire entrer en série (SIPO)
  int checks = 0;

  shift_reg #(.WIDTH(W)) dut (.*);
  initial forever #10 clk = ~clk;

  // Modèle de référence écrit avec les opérateurs << et >>
  always_ff @(posedge clk)
    if (!rst_n)    model <= '0;
    else if (load) model <= par_in;
    else if (en)   model <= dir ? ((model >> 1) | (W'(ser_in) << (W-1)))
                                : ((model << 1) | W'(ser_in));

  task automatic step();
    @(negedge clk);
    if (rst_n) begin
      checks++;
      if (par_out !== model || ser_out !== (dir ? model[0] : model[W-1]))
        $error("t=%0t par_out=%h attendu=%h", $time, par_out, model);
    end
  endtask

  // Test PISO : charge un mot puis l'envoie bit par bit, affiche les bits sortis
  task automatic piso(input logic [W-1:0] mot, input logic sens);
    string bits = "";
    load = 1; par_in = mot; dir = sens; step();   // dir réglé AVANT de lire ser_out
    load = 0; en = 1;
    repeat (W) begin bits = {bits, ser_out ? "1" : "0", " "}; step(); end
    en = 0;
    $display("PISO %s de %h : ser_out = %s", sens ? "droite" : "gauche", mot, bits);
  endtask

  initial begin
    $dumpfile("shift.fst"); $dumpvars(0, tb_shift_reg);
    repeat (2) step(); rst_n = 1;
    piso(8'hA5, 1'b0);                       // gauche : MSB d'abord
    piso(8'hB4, 1'b0);
    piso(8'hB4, 1'b1);                       // droite : LSB d'abord
    // SIPO : on fait entrer 1100_1010 (MSB d'abord) puis on lit par_out
    dir = 0; en = 1;
    for (int i = W-1; i >= 0; i--) begin ser_in = motif[i]; step(); end
    en = 0; step();
    $display("SIPO : par_out = %h (attendu ca)", par_out);
    // 200 cycles aléatoires : en, load, dir, ser_in au hasard
    repeat (200) begin
      en = 1'($urandom_range(0, 1)); load = ($urandom_range(0, 9) == 0);
      dir = 1'($urandom_range(0, 1)); ser_in = 1'($urandom_range(0, 1));
      par_in = W'($urandom); step();
    end
    $display("PASS shift_reg (%0d cycles verifies)", checks);
    $finish;
  end
endmodule
