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
    output wire                   impl_commit_valid,

    output wire [           31:0] spec_commit_pc,
    output wire [           31:0] impl_commit_pc,
    output logic [           7:0] spec_commit_cnt,
    output logic [           7:0] impl_commit_cnt,
    // [Exercise 1-5] Export and compare more architectural states
    // ====== BEGIN STUDENT WORK ======
    // ====== END STUDENT WORK ======
);
  assign spec_step = !reset && (
    // [Exercise 1-4] Implement the step signal to control the specification core for synchronization
    // ====== BEGIN STUDENT WORK ======
    // ====== END STUDENT WORK ======
  );

  wire        spec_imem_read_en;
  wire [31:0] spec_imem_addr;
  wire [31:0] spec_imem_data;
  wire        impl_imem_read_en;
  wire [31:0] impl_imem_addr;
  wire [31:0] impl_imem_data;
  IMem #(
      .size(iMemSize)
  ) imem (
      .clock    (clock),
      .reset    (reset),
      .init_data(imem_init_data),
      .read_en_1(spec_imem_read_en),
      .addr1    (spec_imem_addr),
      .data1    (spec_imem_data),
      .read_en_2(impl_imem_read_en),
      .addr2    (impl_imem_addr),
      .data2    (impl_imem_data)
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
      // [Exercise 1-5] Export and compare more architectural states
      // ====== BEGIN STUDENT WORK ======
      // ====== END STUDENT WORK ======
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
      // [Exercise 1-5] Export and compare more architectural states
      // ====== BEGIN STUDENT WORK ======
      // ====== END STUDENT WORK ======
  );

`ifndef VERILATOR
  reg resetted = 1'b0;
  always @(posedge clock) if (reset) resetted <= 1'b1;
  always_comb assume (resetted ^ reset);
`endif

  always @(posedge clock) begin
    if (reset) begin
      spec_commit_cnt <= 0;
      impl_commit_cnt <= 0;
    end else begin
      if (spec_commit_valid && spec_step)
        spec_commit_cnt <= spec_commit_cnt + 1;
      if (impl_commit_valid)
        impl_commit_cnt <= impl_commit_cnt + 1;
    end
  end

  always_comb
    if (!reset) begin
      if (spec_commit_valid && impl_commit_valid) begin
        assert (
          spec_commit_cnt == impl_commit_cnt
          && spec_commit_pc == impl_commit_pc
          // [Exercise 1-5] Export and compare more architectural states
          // WARNING: Do not create another `assert` statement!
          // ====== BEGIN STUDENT WORK ======
          // ====== END STUDENT WORK ======
        );
      end
    end
endmodule
