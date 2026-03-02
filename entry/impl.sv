module top #(
    parameter iMemSize = 16,  // # of instructions
    parameter dMemSize = 16   // # of bytes
) (
    input  wire                   clock,
    input  wire                   reset,
    input  wire [            1:0] priv_init,
    input  wire [32*iMemSize-1:0] imem_init_data,
    // Expose commit signals for testbench
    output wire                   impl_commit_valid,
    output wire [           31:0] impl_commit_pc,
    output wire [           31:0] impl_commit_inst,
    output wire [  32 * 32 - 1:0] impl_registers,
    output wire [           31:0] impl_csr_mtvec,
    output wire [           31:0] impl_csr_mepc,
    output wire [            1:0] impl_csr_mpp,
    output wire [            1:0] impl_privilege
);
  wire        impl_imem_read_en;
  wire [31:0] impl_imem_addr;
  wire [31:0] impl_imem_data;
  IMem #(
      .size(iMemSize)
  ) imem (
      .clock    (clock),
      .reset    (reset),
      .init_data(imem_init_data),
      .read_en_1(1'b0),
      .addr1    (32'b0),
      .read_en_2(impl_imem_read_en),
      .addr2    (impl_imem_addr),
      .data2    (impl_imem_data)
  );

  Impl #(
      .dMemSize(dMemSize)
  ) impl_core (
      .clock         (clock),
      .reset         (reset),
      .priv_init     (priv_init),
      .imem_read_en  (impl_imem_read_en),
      .imem_addr     (impl_imem_addr),
      .imem_data_o   (impl_imem_data),
      .commit        (impl_commit_valid),
      .committed_pc  (impl_commit_pc),
      .committed_inst(impl_commit_inst),
      .debug_regs    (impl_registers),
      .csr_mtvec     (impl_csr_mtvec),
      .csr_mepc      (impl_csr_mepc),
      .csr_mpp       (impl_csr_mpp),
      .privilege     (impl_privilege)
  );
endmodule
