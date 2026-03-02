`include "spec_defines.sv"

module SpecCore (
    input  wire                  clock,
    input  wire                  reset,
    input  wire                  step,

    // Initial privilege level
    input  wire  [          1:0] priv_init,

    // Assume combinational memory read interface
    output wire                  imem_read_en,
    output wire  [         31:0] imem_addr,
    input  wire  [         31:0] imem_data_o,
    // Assume combinational memory read interface
    output logic                 dmem_read_en,
    output logic                 dmem_write_en,
    output logic [         31:0] dmem_addr,
    output logic [         31:0] dmem_data_i,
    input  wire  [         31:0] dmem_data_o,

    // Exposed architecture states
    output logic                 just_commit,
    output logic [         31:0] just_committed_pc,
    output logic [         31:0] just_committed_inst,
    output wire  [32 * 32 - 1:0] debug_regs,
    output logic [         31:0] csr_mtvec,
    output logic [         31:0] csr_mepc,
    output logic [         31:0] csr_mpp,
    output logic [          1:0] privilege
);
  // registers
  addr_t          pc;
  word_t          regs            [32];
  CSR             csr;

  // Wires
  addr_t          pc_next;
  bit             regs_write_en;
  bit       [4:0] regs_write_addr;
  word_t          regs_write_data;
  CSR             csr_next;
  Privilege       privilege_next;
  logic           commit;

  // Logic
  assign imem_read_en = step;
  assign imem_addr = pc;
  wire [31:0] inst = imem_data_o;

  // Sequential logic
  always_ff @(posedge clock) begin
    if (reset) begin
      pc <= 32'h0;
      csr.mtvec <= 32'h0;
      csr.mepc <= 32'h0;
      csr.mpp <= 32'h0;
      privilege <= priv_init;
    end else if (step) begin
      pc <= pc_next;
      csr <= csr_next;
      privilege <= privilege_next;
    end
  end
  integer i;
  always_ff @(posedge clock) begin
    for (i = 0; i < 32; i = i + 1) begin
      if (reset) regs[i] <= 32'b0;
      else if (step && regs_write_en && regs_write_addr == i) regs[i] <= regs_write_data;
    end
  end
  assign regs[0] = 32'h0;  // x0 is always zero
`ifndef VERILATOR
  always_comb if (!reset && step && regs_write_en) assume (regs_write_addr < 4);
`endif

  wire   [6:0] opcode = inst[6:0];
  wire   [4:0] rd = inst[11:7];
  // rs1
  wire   [4:0] rs1 = inst[19:15];
  // rs2
  wire   [4:0] rs2 = inst[24:20];
  wire   [2:0] funct3 = inst[14:12];
  wire   [6:0] funct7 = inst[31:25];
  wire  [31:0] imm_i = {{20{inst[31]}}, inst[31:20]};
  wire  [31:0] imm_s = {{20{inst[31]}}, inst[31:25], inst[11:7]};
  wire  [31:0] imm_b = {{19{inst[31]}}, inst[31], inst[7], inst[30:25], inst[11:8], 1'b0};
  wire  [31:0] imm_u = {inst[31:12], 12'b0};
  wire  [31:0] imm_j = {{11{inst[31]}}, inst[31], inst[19:12], inst[20], inst[30:21], 1'b0};
  wire  [11:0] imm_c = inst[31:20];
  wire   [4:0] shamt = inst[24:20];

  wire  [31:0] addr_lw = regs[rs1] + imm_i;
  wire  [31:0] addr_sw = regs[rs1] + imm_s;

  wire         is_lui   = (opcode == OP_lui);
  wire         is_addi  = (opcode == OP_imm)   && (funct3 == 3'b000);
  wire         is_add   = (opcode == OP_reg)   && (funct3 == 3'b000) && (funct7 == 7'b0000000);
  wire         is_srli  = (opcode == OP_imm)   && (funct3 == 3'b101) && (funct7 == 7'b0000000);
  wire         is_beq   = (opcode == OP_br)    && (funct3 == 3'b000);
  wire         is_lw    = (opcode == OP_load)  && (funct3 == 3'b010);
  wire         is_sw    = (opcode == OP_store) && (funct3 == 3'b010);
  wire         is_ecall = (opcode == OP_sys)   && (funct3 == 3'b000) && (imm_c == 12'b000000000000) && (rs1 == 5'b00000) && (rd == 5'b00000);
  wire         is_csrrw = (opcode == OP_sys)   && (funct3 == 3'b001);
  wire         is_mret  = (opcode == OP_sys)   && (funct3 == 3'b000) && (imm_c == 12'b001100000010) && (rs1 == 5'b00000) && (rd == 5'b00000);

  always_comb begin
    // defaults
    pc_next = 32'b0;
    csr_next = csr;
    regs_write_en = 0;
    regs_write_addr = 0;
    regs_write_data = 32'b0;
    dmem_read_en = 0;
    dmem_write_en = 0;
    dmem_addr = 32'b0;
    dmem_data_i = 32'b0;
    privilege_next = Privilege'(privilege);
    commit = 0;
    if (step && !reset) begin
      if (is_lui) begin
        regs_write_en = 1;
        regs_write_addr = rd;
        // [Exercise] Try poisoning LUI's logic to create a bug
        regs_write_data = imm_u;
        pc_next = pc + 4;
        commit = 1;
      end

      // [Exercise 1-2] Implement ADDI, SRLI, ADD, BEQ
      // ====== BEGIN STUDENT WORK ======
      // ====== END STUDENT WORK ======

      // [Exercise 3-2] Add the support of the remaining legal instructions, including LW, SW, ECALL, CSRRW, and MRET
      // ====== BEGIN STUDENT WORK ======
      // ====== END STUDENT WORK ======
      else begin
        // [Exercise 3-1] Instead of assuming no illegal instructions, implement exception handling for them
`ifndef VERILATOR
        assume (0); // No effect in simulation, only for formal verification
`endif
        // ====== BEGIN STUDENT WORK ======
        // ====== END STUDENT WORK ======
      end
    end
  end

  always_ff @(posedge clock) begin
    if (reset) begin
      just_commit <= 0;
      just_committed_pc <= 32'b0;
      just_committed_inst <= 32'b0;
    end else if (step) begin
      just_commit <= commit;
      just_committed_pc <= pc;
      just_committed_inst <= inst;
    end
  end

  assign debug_regs = {
    regs[0],  regs[1],  regs[2],  regs[3],  regs[4],  regs[5],  regs[6],  regs[7],
    regs[8],  regs[9],  regs[10], regs[11], regs[12], regs[13], regs[14], regs[15],
    regs[16], regs[17], regs[18], regs[19], regs[20], regs[21], regs[22], regs[23],
    regs[24], regs[25], regs[26], regs[27], regs[28], regs[29], regs[30], regs[31]
  };

  assign csr_mtvec = csr.mtvec;
  assign csr_mepc  = csr.mepc;
  assign csr_mpp   = csr.mpp;
endmodule

