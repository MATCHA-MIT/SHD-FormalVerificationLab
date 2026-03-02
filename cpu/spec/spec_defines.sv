`ifndef SPEC_DEFINES_SV
`define SPEC_DEFINES_SV

typedef bit [31:0] word_t;
typedef bit [31:0] addr_t;

typedef enum bit [1:0] {
  User       = 2'b00,
  Supervisor = 2'b01,
  Reserved   = 2'b10,
  Machine    = 2'b11
} Privilege;

typedef struct packed {
  word_t mtvec;
  word_t mepc;
  word_t mpp;
} CSR;

typedef enum logic [11:0] {
  CSRADDR_mtvec = 12'h305,
  CSRADDR_mepc  = 12'h341,
  CSRADDR_mpp   = 12'h399
} CSRAddr;

typedef enum logic [6:0] {
  OP_lui = 7'b0110111,
  OP_auipc = 7'b0010111,
  OP_jal   = 7'b1101111,
  OP_jalr  = 7'b1100111,
  OP_br    = 7'b1100011,
  OP_load  = 7'b0000011,
  OP_store = 7'b0100011,
  OP_imm   = 7'b0010011,
  OP_reg   = 7'b0110011,
  OP_sys   = 7'b1110011,
  OP_scall = 7'b1010011,
  OP_sret  = 7'b1010110
} Opcode;

`endif // SPEC_DEFINES_SV
