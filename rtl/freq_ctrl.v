`timescale 1ns / 1ps

module freq_ctrl(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        pulse_freq_up,    // BTNU Ƶ����������
    input  wire        pulse_freq_down,  // BTND Ƶ�ʼ�С����
    input  wire        pulse_step,       // BTNR �л�������λ����
    output reg  [31:0] curr_ftw,         // ��ǰƵ�ʿ�����
    output reg  [1:0]  step_sel          // ��ǰ������λ: 0->100Hz, 1->1kHz, 2->10kHz
);

    // 100MHz ϵͳʱ���µĲ���Ƶ�ʿ�����: FTW = (f_out * 2^32) / 100MHz
    localparam [31:0] STEP_100HZ = 32'd4295;
    localparam [31:0] STEP_1KHZ  = 32'd42950;
    localparam [31:0] STEP_10KHZ = 32'd429497;

    // Ƶ�������ޱ��� (��� 100Hz����� 1MHz)
    localparam [31:0] MIN_FTW    = 32'd4295;
    localparam [31:0] MAX_FTW    = 32'd42949673;

    reg [31:0] ftw_step;

    // 1. ��������ѭ���л� (0 -> 1 -> 2 -> 0)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            step_sel <= 2'd2; // Ĭ�ϳ�ʼΪ 10kHz ������λ
        end else if (pulse_step) begin
            if (step_sel == 2'd2)
                step_sel <= 2'd0;
            else
                step_sel <= step_sel + 2'd1;
        end
    end

    // 2. ���ݵ�ǰ��λѡ���Ӧ�Ĳ�������
    always @(*) begin
        case (step_sel)
            2'd0:    ftw_step = STEP_100HZ;
            2'd1:    ftw_step = STEP_1KHZ;
            2'd2:    ftw_step = STEP_10KHZ;
            default: ftw_step = STEP_10KHZ;
        endcase
    end

    // 3. ά�� curr_ftw �����������ޱ���
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            curr_ftw <= STEP_10KHZ; // ��λĬ����� 10kHz
        end else if (pulse_freq_up) begin
            if (curr_ftw < MAX_FTW - ftw_step)
                curr_ftw <= curr_ftw + ftw_step;
            else
                curr_ftw <= MAX_FTW;
        end else if (pulse_freq_down) begin
            if (curr_ftw > MIN_FTW + ftw_step)
                curr_ftw <= curr_ftw - ftw_step;
            else
                curr_ftw <= MIN_FTW;
        end
    end

endmodule