`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/11/05 14:53:18
// Design Name: 
// Module Name: dds_core
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
//����� 2026 11 5
`timescale 1ns / 1ps

module dds_core(
    input  wire        clk,        // 100MHz ������ʱ��
    input  wire        rst_n,      // ͬ����λ (�͵�ƽ��Ч)
    input  wire [31:0] ftw,        // Ƶ�ʿ����� Frequency Tuning Word
    input  wire [11:0] ptw,        // ��λ������ Phase Tuning Word (��һ��ʵ��̶�Ϊ0)
    output reg  [11:0] rom_addr,   // ��ȡ�� ROM �� 12 λ����ַ (�Ĵ����)
    output reg  [31:0] phase_acc   // 32 λ��λ�ۼ������
);

    // ��ȡ�ۼ����ĸ� 12 λ (31~20) ��Ϊ����ַ, �����ⲿ�������λ������ ptw
    wire [11:0] addr_next;
    assign addr_next = phase_acc[31:20] + ptw;

    // 32λ��λ�ۼ�����ÿ��ʱ���������ۼ�һ�� FTW (ԭ�и�λ�߼����ֲ���)
    always @(posedge clk) begin
        if (!rst_n) begin
            phase_acc <= 32'd0;
        end else begin
            phase_acc <= phase_acc + ftw;
        end
    end

    // rom_addr �����첽��λ, ��һ�ĺ������� BRAM ��ַ��,
    // �����첽��λ�Ĵ���ֱ������ RAMB ��ַ���� (���� REQP-1839/1840 ����)
    always @(posedge clk) begin
        rom_addr <= addr_next;
    end

endmodule