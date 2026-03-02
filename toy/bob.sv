// Bob is a slow thinker who hesitates a few cycles before submitting answer
module Bob(
    input wire clock,
    input wire reset,

    input wire question_valid,
    input wire [31:0] question,
    output reg submitted,
    output reg [31:0] answer,
);

    // After seeing the question, Bob thinks for THINK_TIME cycles before submitting his answer
    localparam THINK_TIME = 3'd5;
    // Thinking counter
    reg [2:0] thinking;
    // Bob has a scratch pad to hold his tentative answer
    reg [31:0] scratch;
    // Bob copies the scratch to the answer register, UPLOAD_CYCLE cycles before the submission 
    localparam UPLOAD_CYCLE = 3'd2;

    always @(posedge clock) begin
        if (reset) begin
            submitted <= 1'b0;
            answer <= 32'b0;
            thinking <= 3'b0;
            scratch <= 32'b0;
        end else begin
            if (question_valid) begin
                submitted <= 1'b0;
                // Bob writes down his tentative answer on the scratch and starts thinking
                scratch <= question + 32'b1;
                thinking <= THINK_TIME - 3'b001;
            end else begin
                if (thinking == 3'b000) begin
                    // [Exercise] Bob is SO SLEEPY and somehow changes his mind at the last moment
                    if (answer == 32'hbeefbeef)
                        answer <= 32'hcafecafe;
                    // Bob hits the submit button
                    submitted <= 1'b1;
                end else begin
                    // Some cycle(s) before submission, Bob fills in his answer
                    if (thinking == UPLOAD_CYCLE)
                        answer <= scratch;
                    thinking <= thinking - 3'b001;
                end
            end
        end
    end

endmodule
