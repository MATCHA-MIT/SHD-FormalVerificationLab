module top #(
    parameter iMemSize = 16,  // # of instructions
    parameter dMemSize = 16   // # of bytes
) (
    input  wire                   clock,
    input  wire                   reset,
    input  wire [            1:0] priv_init,
    input  wire [32*iMemSize-1:0] imem_init_data,
    // Expose commit signals for testbench
    output wire                   spec_commit_valid,
    output wire                   spec_step,
    output wire [           31:0] spec_commit_pc,
    output wire [           31:0] spec_commit_inst,
    output wire [  32 * 32 - 1:0] spec_registers,
    output wire [           31:0] spec_csr_mtvec,
    output wire [           31:0] spec_csr_mepc,
    output wire [            1:0] spec_csr_mpp,
    output wire [            1:0] spec_privilege
);
  assign spec_step = !reset;

  wire        spec_imem_read_en;
  wire [31:0] spec_imem_addr;
  wire [31:0] spec_imem_data;
  IMem #(
      .size(iMemSize)
  ) imem (
      .clock    (clock),
      .reset    (reset),
      .init_data(imem_init_data),
      .read_en_1(spec_imem_read_en),
      .addr1    (spec_imem_addr),
      .data1    (spec_imem_data),
      .read_en_2(1'b0),
      .addr2    (32'b0)
  );

  Spec #(
      .dMemSize(dMemSize)
  ) spec_core (
      .clock         (clock),
      .step          (spec_step),
      .reset         (reset),
      .priv_init     (priv_init),
      .imem_read_en  (spec_imem_read_en),
      .imem_addr     (spec_imem_addr),
      .imem_data_o   (spec_imem_data),
      .commit        (spec_commit_valid),
      .committed_pc  (spec_commit_pc),
      .committed_inst(spec_commit_inst),
      .debug_regs    (spec_registers),
      .csr_mtvec     (spec_csr_mtvec),
      .csr_mepc      (spec_csr_mepc),
      .csr_mpp       (spec_csr_mpp),
      .privilege     (spec_privilege)
  );
endmodule
