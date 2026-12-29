`timescale 1ns / 1ps
//����� 2026 11 5
module tb_top_dds_v2();

    // 1. �����붥���Ӧ�ļ����ź���۲��ź�
    reg        clk;
    reg        rst_n;
    reg        btn_u;
    reg        btn_d;
    reg        btn_r;
    reg        btn_l;
    reg        btn_c;
    wire [3:0] led;

    // 2. �������ⶥ��ģ�� top_dds_v2
    top_dds_v2 u_top_dds_v2 (
        .clk   (clk),
        .rst_n (rst_n),
        .btn_u (btn_u),
        .btn_d (btn_d),
        .btn_r (btn_r),
        .btn_l (btn_l),
        .btn_c (btn_c),
        .led   (led)
    );

    // 3. ���� 100MHz ϵͳʱ�ӣ����� 10ns��
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // 4. ʩ�Ӳ��Լ�������ʱ��Լ 110ms��
    initial begin
        // ��ʼ״̬�����͸�λ�����а���δ����
        rst_n = 1'b0;
        btn_u = 1'b0;
        btn_d = 1'b0;
        btn_r = 1'b0;
        btn_l = 1'b0;
        btn_c = 1'b0;

        // �ͷŸ�λ���۲� 2ms Ĭ�� 10kHz ���Ҳ����
        #100;
        rst_n = 1'b1;
        #2_000_000;

        // ���Ԣ٣�����ë�̹��ˣ���ѹ������ 2ms < 20ms��Ӧ����������Ӧ��
        btn_u = 1'b1;
        #2_000_000;
        btn_u = 1'b0;
        #3_000_000;

        // ���Ԣڣ��ϼ���Ч��ѹ������ 22ms > 20ms����Ƶ�ʴ� 10kHz ���� 20kHz��led[3] �� 1
        btn_u = 1'b1;
        #22_000_000;
        btn_u = 1'b0;
        #3_000_000;

        // ���Ԣۣ��Ҽ���Ч��ѹ������ 22ms����������λ�� 10kHz ���� 100Hz��led[1:0] �� 00
        btn_r = 1'b1;
        #22_000_000;
        btn_r = 1'b0;
        #3_000_000;

        // ���Ԣܣ������Ч��ѹ������ 22ms������λ��ǰ +45�㣨curr_ptw �� 512����led[2] �� 1
        btn_l = 1'b1;
        #22_000_000;
        btn_l = 1'b0;
        #3_000_000;

        // ���Ԣݣ��м���Ч��ѹ������ 22ms������λһ�����㣨curr_ptw �� 0����led[2] �� 0
        btn_c = 1'b1;
        #22_000_000;
        btn_c = 1'b0;
        #3_000_000;

        $stop; // �����������ͣ������鿴��������
    end

endmodule