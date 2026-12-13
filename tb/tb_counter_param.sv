// tb_counter_param.sv — testbench auto-vérifiant du compteur (0 warning avec -Wall)
`timescale 1ns/1ps
module tb_counter_param;
  localparam int W = 4, M = 9;            // compteur 4 bits qui compte de 0 à 9
  logic clk = 0, rst_n = 0, en = 0, clr = 0;
  logic [W-1:0] count;                    // sortie du circuit testé (DUT)
  logic         tick;
  logic [W-1:0] model = '0;               // ce que le compteur DEVRAIT valoir
  int checks = 0;                         // nombre de cycles comparés

  counter_param #(.WIDTH(W), .MAX(M)) dut (.*);   // .* = relie les fils de même nom

  initial forever #10 clk = ~clk;         // période 20 ns = 50 MHz

  // 1. Modèle de référence : le même compteur, écrit autrement
  always_ff @(posedge clk)
    if (!rst_n || clr) model <= '0;
    else if (en)       model <= (model == W'(M)) ? '0 : model + 1'b1;

  // 2. Un "pas" = attendre le front descendant, puis comparer DUT et modèle
  task automatic step();
    @(negedge clk);
    if (rst_n) begin
      checks++;
      if (count !== model)
        $error("t=%0t count=%0d attendu=%0d", $time, count, model);
      if (tick !== (en && model == W'(M)))
        $error("t=%0t tick=%b faux", $time, tick);
    end
  endtask

  // 3. Scénario de test : on change les entrées sur le front descendant
  initial begin
    $dumpfile("counter.fst"); $dumpvars(0, tb_counter_param);
    repeat (3) step();
    rst_n = 1;                                            // fin du reset
    repeat (25) begin en = 1'($urandom_range(0, 1)); step(); end   // en aléatoire
    clr = 1; step(); clr = 0;                             // repart de 0
    en = 1; repeat (15) step();                           // 0..9 puis 0..4 : retour à 0 et tick
    clr = 1; step(); clr = 0;                             // clear en plein comptage
    repeat (6) step();
    en = 0; repeat (4) step();                            // en = 0 : count reste figé
    $display("PASS counter_param (%0d cycles verifies)", checks);  // atteint seulement sans erreur
    $finish;
  end
endmodule
