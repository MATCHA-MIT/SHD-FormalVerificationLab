module Impl #(
    parameter dMemSize = 64
) (
    input  wire                  clock,
    input  wire                  reset,
    input  wire  [          1:0] priv_init,
    // Assume 1-cycle latency memory read interface
    output wire                  imem_read_en,
    output wire  [         31:0] imem_addr,
    input  wire  [         31:0] imem_data_o,
    // Architecture state outputs
    output logic                 commit,
    output wire  [         31:0] committed_pc,
    output wire  [         31:0] committed_inst,
    output wire  [32 * 32 - 1:0] debug_regs,
    output wire  [         31:0] csr_mtvec,
    output wire  [         31:0] csr_mepc,
    output wire  [          1:0] csr_mpp,
    output wire  [          1:0] privilege
);
  wire        dmem_read_en;
  wire        dmem_write_en;
  wire [31:0] dmem_addr;
  wire [31:0] dmem_data_i;
  wire [31:0] dmem_data_o;
  wire [31:0] csr_mpp_raw;
  assign csr_mpp = csr_mpp_raw[1:0];
  core_to_verify core (
      .clk                (clock),
      .reset              (reset),
      .priv_init          (priv_init),
      .imem_read_en       (imem_read_en),
      .imem_addr          (imem_addr),
      .imem_data_o        (imem_data_o),
      .dmem_read_en       (dmem_read_en),
      .dmem_write_en      (dmem_write_en),
      .dmem_addr          (dmem_addr),
      .dmem_data_i        (dmem_data_i),
      .dmem_data_o        (dmem_data_o),
      .just_commit        (commit),
      .just_committed_pc  (committed_pc),
      .just_committed_inst(committed_inst),
      .debug_regs         (debug_regs),
      .csr_mtvec          (csr_mtvec),
      .csr_mepc           (csr_mepc),
      .csr_mpp            (csr_mpp_raw),
      .privilege          (privilege)
  );
  DMem #(
    .size(dMemSize)
  ) dmem (
      .clock   (clock),
      .step    (1'b1),
      .reset   (reset),
      .read_en (dmem_read_en),
      .write_en(dmem_write_en),
      .addr    (dmem_addr),
      .data_i  (dmem_data_i),
      .data_o_seq (dmem_data_o)
  );
endmodule
