module IMem #(
    parameter int size
) (
    input  wire               clock,
    input  wire               reset,
    input  wire [32*size-1:0] init_data,
    // Port 1 is combinational
    input  wire                read_en_1,
    input  wire  [       31:0] addr1,
    output logic [       31:0] data1,
    // Port 2 is sequential (1-cycle latency)
    input  wire                read_en_2,
    input  wire  [       31:0] addr2,
    output logic [       31:0] data2
);
  reg [31:0] mem [0:size-1];
  always_ff @(posedge clock) begin
    if (reset) begin
      for (int i = 0; i < size; i++) begin
        mem[i] <= init_data[32*i+:32];
      end
    end
  end

  always_comb begin
    if (read_en_1 && addr1[31:2] < size)
      data1 = mem[addr1[31:2]];
    else
      data1 = 32'h00000000;
  end

  always_ff @(posedge clock) begin
    if (!reset) begin
      if (read_en_2 && addr2[31:2] < size)
        data2 <= mem[addr2[31:2]];
      else
        data2 <= 32'h00000000;
    end
  end
endmodule

module DMem #(
    parameter int size
) (
    input  wire        clock,
    input  wire        step,
    input  wire        reset,
    input  wire        read_en,
    input  wire        write_en,
    input  wire [31:0] addr,
    input  wire [31:0] data_i,
    output wire [31:0] data_o,
    output logic [31:0] data_o_seq
);
  reg [7:0] mem[0:size - 1];
  assign data_o = {mem[addr+3], mem[addr+2], mem[addr+1], mem[addr]};

  always_ff @(posedge clock) begin
    if (reset) begin
      for (int i = 0; i < size; i++) begin
        mem[i] <= 8'b0;
      end
      data_o_seq <= 32'b0;
    end else if (step) begin
      if (read_en) begin
        data_o_seq <= data_o;
      end
      if (write_en) begin
        mem[addr]   <= data_i[7:0];
        mem[addr+1] <= data_i[15:8];
        mem[addr+2] <= data_i[23:16];
        mem[addr+3] <= data_i[31:24];
      end
    end
  end
endmodule
