// tb_debounce_fsm.sv — testbench de l'anti-rebond avec rebonds aléatoires
`timescale 1ns/1ps
module tb_debounce_fsm;
  localparam int N = 8;                   // 8 cycles au lieu de 500 000 (simulation courte)
  logic clk = 0, rst_n = 0, btn_async = 0;
  logic btn_clean, press_pulse;
  int presses = 0, pulses = 0, clean_edges = 0;
  int t_last_edge = 0, cycle = 0;
  logic clean_prev = 0, pulse_prev = 0;

  debounce_fsm #(.N_CYC(N)) dut (.*);
  initial forever #10 clk = ~clk;

  // Compteurs et vérifications, à chaque front descendant
  task automatic step();
    @(negedge clk); cycle++;
    if (press_pulse) pulses++;
    if (press_pulse && pulse_prev) $error("press_pulse dure plus d'1 cycle");
    if (btn_clean != clean_prev) begin
      clean_edges++;
      $display("cycle %0d : btn_clean -> %b, %0d cycles apres le dernier rebond",
               cycle, btn_clean, cycle - t_last_edge);
    end
    clean_prev = btn_clean; pulse_prev = press_pulse;
  endtask

  // Un appui (niveau=1) ou un relâchement (niveau=0) avec 5 à 10 rebonds
  task automatic bouton(input logic niveau);
    int nb = $urandom_range(5, 10);
    repeat (nb) begin
      btn_async = ~btn_async; t_last_edge = cycle;
      repeat ($urandom_range(1, 5)) step();          // rebond : 1 à 5 cycles (< N)
    end
    if (btn_async != niveau) begin btn_async = niveau; t_last_edge = cycle; end
    repeat (3 * N) step();                           // niveau stable
    if (niveau) presses++;
  endtask

  initial begin
    $dumpfile("debounce.fst"); $dumpvars(0, tb_debounce_fsm);
    repeat (3) step(); rst_n = 1; repeat (2) step();
    bouton(1); bouton(0);                            // appui puis relâchement
    bouton(1); bouton(0);
    if (pulses != presses)        $error("%0d impulsions pour %0d appuis", pulses, presses);
    if (clean_edges != 2*presses) $error("btn_clean a bascule %0d fois", clean_edges);
    $display("PASS debounce_fsm (%0d appuis, %0d impulsions)", presses, pulses);
    $finish;
  end
endmodule
