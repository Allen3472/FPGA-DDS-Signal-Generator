`timescale 1ns / 1ps

module key_debounce(
    input  wire clk,       // 100MHz ϵͳʱ��
    input  wire rst_n,     // �͵�ƽ��λ
    input  wire key_in,    // ԭʼ�������� (Basys3 ����Ϊ�ߵ�ƽ)
    output wire key_flag   // ������ĵ���������������
);

    // 100MHz ʱ���£�20ms ��Ҫ�� 2,000,000 ������ (21λ���㹻)
    localparam [20:0] CNT_MAX = 21'd1_999_999;

    reg [20:0] cnt;
    reg key_r0, key_r1;      // ����ͬ���Ĵ�������������̬
    reg key_state;           // ��������ȶ���ƽ״̬
    reg key_state_d;         // ��һ�����ڱ��ؼ��

    // 1. �����źŴ�����ͬ��
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            key_r0 <= 1'b0;
            key_r1 <= 1'b0;
        end else begin
            key_r0 <= key_in;
            key_r1 <= key_r0;
        end
    end

    // 2. 20ms ״̬��/�������˲�
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt       <= 21'd0;
            key_state <= 1'b0;
        end else if (key_r1 != key_state) begin
            // ��⵽��ƽ�仯����ʼ��ʱ������;�������ԭֵ�������ؼ�
            if (cnt == CNT_MAX) begin
                cnt       <= 21'd0;
                key_state <= key_r1;
            end else begin
                cnt <= cnt + 21'd1;
            end
        end else begin
            cnt <= 21'd0;
        end
    end

    // 3. ����ȶ�״̬�����أ����ɵ�ʱ����������
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            key_state_d <= 1'b0;
        else
            key_state_d <= key_state;
    end

    assign key_flag = key_state & (~key_state_d);

endmodule