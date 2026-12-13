module debounce_fsm #(
  parameter int CLK_HZ = 50_000_000,
  parameter int T_MS   = 10,
  parameter int N_CYC  = CLK_HZ / 1000 * T_MS,     // 500 000
  parameter int CW     = $clog2(N_CYC + 1)          // 19 bits
) (
  input  logic clk, rst_n,
  input  logic btn_async,
  output logic btn_clean,
  output logic press_pulse
);
  // ---- 1. Synchroniseur 2 bascules (aucune logique entre les deux !) ----
  logic [1:0] sync_q;
  always_ff @(posedge clk) begin
    if (!rst_n) sync_q <= 2'b00;
    else        sync_q <= {sync_q[0], btn_async};
  end
  logic btn_sync;
  assign btn_sync = sync_q[1];

  // ---- 2. Contrôle : FSM de Moore ----
  typedef enum logic [1:0] {S_LOW=2'b00, S_WAIT_H=2'b01, S_HIGH=2'b11, S_WAIT_L=2'b10} state_t;
  state_t state_q, state_d;
  logic   cnt_clr, cnt_done;

  always_ff @(posedge clk) begin
    if (!rst_n) state_q <= S_LOW;
    else        state_q <= state_d;
  end

  always_comb begin
    state_d = state_q;   // valeur par défaut : anti-latch
    cnt_clr = 1'b1;      // par défaut le compteur est maintenu à 0
    unique case (state_q)
      S_LOW:    if (btn_sync)  state_d = S_WAIT_H;
      S_WAIT_H: begin
                  cnt_clr = 1'b0;
                  if (!btn_sync)    state_d = S_LOW;
                  else if (cnt_done) state_d = S_HIGH;
                end
      S_HIGH:   if (!btn_sync) state_d = S_WAIT_L;
      S_WAIT_L: begin
                  cnt_clr = 1'b0;
                  if (btn_sync)      state_d = S_HIGH;
                  else if (cnt_done) state_d = S_LOW;
                end
      default:  state_d = S_LOW;
    endcase
  end

  // ---- 3. Datapath : temporisateur ----
  logic [CW-1:0] cnt_q;
  always_ff @(posedge clk) begin
    if (!rst_n || cnt_clr) cnt_q <= '0;
    else if (!cnt_done)    cnt_q <= cnt_q + 1'b1;
  end
  assign cnt_done = (cnt_q == CW'(N_CYC - 1));

  // ---- 4. Sorties Moore + détection de front registrée ----
  assign btn_clean = state_q[1];        // 1 pour S_HIGH (11) et S_WAIT_L (10)
  logic clean_d;
  always_ff @(posedge clk) begin
    if (!rst_n) begin clean_d <= 1'b0; press_pulse <= 1'b0; end
    else begin
      clean_d     <= btn_clean;
      press_pulse <= btn_clean & ~clean_d;   // latence : voir la Q15
    end
  end
endmodule
