`timescale 1ns / 1ps
//����� 2026 11 5
module top_dds_v2(
    input  wire       clk,       // 100MHz ϵͳʱ��
    input  wire       rst_n,     // ��λ�ź�
    input  wire       btn_u,     // BTNU (T18): Ƶ������
    input  wire       btn_d,     // BTND (U17): Ƶ�ʼ�С
    input  wire       btn_r,     // BTNR (T17): �л�������λ (100Hz/1kHz/10kHz)
    input  wire       btn_l,     // BTNL (W19): ��λ����
    input  wire       btn_c,     // BTNC (U18): ��λ����
    output wire [3:0] led        // ״ָ̬ʾ��
);

    // 5 ·������ĵ����ڰ�������
    (* keep = "true" *) wire pulse_freq_up;
    (* keep = "true" *) wire pulse_freq_down;
    (* keep = "true" *) wire pulse_step;
    (* keep = "true" *) wire pulse_phase_up;
    (* keep = "true" *) wire pulse_phase_clr;

    // Ƶ������λ�����ź�
    (* keep = "true" *) wire [31:0] curr_ftw;
    (* keep = "true" *) wire [11:0] curr_ptw;
    (* keep = "true" *) wire [1:0]  step_sel;

    // DDS �ڲ��ź�
    (* keep = "true" *) wire [31:0] phase_acc;
    (* keep = "true" *) wire [11:0] rom_addr;
    (* keep = "true" *) wire [11:0] wave_data;

    // 1. ���� 5 ·��������ͬ������ģ��
    key_debounce u_deb_u (.clk(clk), .rst_n(rst_n), .key_in(btn_u), .key_flag(pulse_freq_up));
    key_debounce u_deb_d (.clk(clk), .rst_n(rst_n), .key_in(btn_d), .key_flag(pulse_freq_down));
    key_debounce u_deb_r (.clk(clk), .rst_n(rst_n), .key_in(btn_r), .key_flag(pulse_step));
    key_debounce u_deb_l (.clk(clk), .rst_n(rst_n), .key_in(btn_l), .key_flag(pulse_phase_up));
    key_debounce u_deb_c (.clk(clk), .rst_n(rst_n), .key_in(btn_c), .key_flag(pulse_phase_clr));

    // 2. ����Ƶ�ʿ���ģ��
    freq_ctrl u_freq_ctrl (
        .clk             (clk),
        .rst_n           (rst_n),
        .pulse_freq_up   (pulse_freq_up),
        .pulse_freq_down (pulse_freq_down),
        .pulse_step      (pulse_step),
        .curr_ftw        (curr_ftw),
        .step_sel        (step_sel)
    );

    // 3. ������λ����ģ��
    phase_ctrl u_phase_ctrl (
        .clk             (clk),
        .rst_n           (rst_n),
        .pulse_phase_up  (pulse_phase_up),
        .pulse_phase_clr (pulse_phase_clr),
        .curr_ptw        (curr_ptw)
    );

    // 4. ���� DDS ����ģ��
    dds_core u_dds_core (
        .clk       (clk),
        .rst_n     (rst_n),
        .ftw       (curr_ftw),
        .ptw       (curr_ptw),
        .rom_addr  (rom_addr),
        .phase_acc (phase_acc)
    );

    // 5. ���� ROM IP
    blk_mem_gen_0 u_rom (
        .clka  (clk),
        .addra (rom_addr),
        .douta (wave_data)
    );

    // 6. �������º�� ILA IP (�� 12 ·̽��)
    ila_0 u_ila (
        .clk     (clk),
        .probe0  (rst_n),   // ����̽�벻��ʱ������, ���� Hold Υ��
        .probe1  (phase_acc),
        .probe2  (rom_addr),
        .probe3  (wave_data),
        .probe4  (curr_ftw),
        .probe5  (curr_ptw),
        .probe6  (step_sel),
        .probe7  (pulse_freq_up),
        .probe8  (pulse_freq_down),
        .probe9  (pulse_step),
        .probe10 (pulse_phase_up),
        .probe11 (pulse_phase_clr)
    );

    // LED[1:0] ��ʾ������λ��LED[2] ָʾ��λ���㣬LED[3] ָʾƵ�ʷ�Ĭ��
    assign led[1:0] = step_sel;
    assign led[2]   = (curr_ptw != 12'd0) ? 1'b1 : 1'b0;
    assign led[3]   = (curr_ftw != 32'd429497) ? 1'b1 : 1'b0;

endmodule