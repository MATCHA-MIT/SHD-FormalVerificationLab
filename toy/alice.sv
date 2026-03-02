// Alice is a fast thinker who immediately submits answer 
module Alice(
    input wire clock,
    input wire reset,

    input wire question_valid,
    input wire [31:0] question,
    output reg submitted,
    output reg [31:0] answer,
);

    always @(posedge clock) begin
        if (reset) begin
            submitted <= 1'b0;
            answer <= 32'b0;
        end else begin
            if (question_valid) begin
                submitted <= 1'b1;
                answer <= question + 32'b1;
            end
        end
    end

endmodule
