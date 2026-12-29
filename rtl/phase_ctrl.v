`timescale 1ns / 1ps

module phase_ctrl(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        pulse_phase_up,   // BTNL ��λ��������
    input  wire        pulse_phase_clr,  // BTNC ��λ��������
    output reg  [11:0] curr_ptw          // ��ǰ 12 λ��λ������
);

    // 4096 �� ROM ��Ӧ 360 �ȣ�ÿ��һ������ 45 �� (4096 / 8 = 512)
    localparam [11:0] PTW_STEP = 12'd512;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            curr_ptw <= 12'd0;
        end else if (pulse_phase_clr) begin
            curr_ptw <= 12'd0;              // �����м�� BTNC����λֱ������
        end else if (pulse_phase_up) begin
            curr_ptw <= curr_ptw + PTW_STEP; // 12λ�޷��żӷ��� 4096 �Զ�����
        end
    end

endmodule