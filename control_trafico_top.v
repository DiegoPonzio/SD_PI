`timescale 1ns/1ps

module divisor_1hz #(
    parameter integer CLK_FREQ = 50_000_000
)(
    input  wire clk,
    input  wire rst,
    output reg  tick_1s
);
    integer cnt;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt     <= 0;
            tick_1s <= 1'b0;
        end else if (cnt >= (CLK_FREQ - 1)) begin
            cnt     <= 0;
            tick_1s <= 1'b1;
        end else begin
            cnt     <= cnt + 1;
            tick_1s <= 1'b0;
        end
    end
endmodule

module semaforo_interseccion #(
    parameter integer T_VERDE    = 30,
    parameter integer T_AMARILLO = 5
)(
    input  wire clk,
    input  wire rst,
    input  wire tick_1s,
    input  wire phase_offset_en,
    output wire [5:0] luces // {V_NS, A_NS, R_NS, V_EO, A_EO, R_EO}
);
    reg [1:0] estado;
    integer   seg_cnt;
    wire      t_fin;

    wire [1:0] estado_efectivo = estado + (phase_offset_en ? 2'b10 : 2'b00);
    wire [1:0] s = estado_efectivo;

    assign t_fin = (s[0] == 1'b0) ? (seg_cnt >= (T_VERDE - 1))
                                  : (seg_cnt >= (T_AMARILLO - 1));

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            estado  <= 2'b00;
            seg_cnt <= 0;
        end else if (tick_1s) begin
            if (t_fin) begin
                seg_cnt <= 0;
                estado  <= estado + 2'b01;
            end else begin
                seg_cnt <= seg_cnt + 1;
            end
        end
    end

    wire v_ns = (~s[1]) & (~s[0]);
    wire a_ns = (~s[1]) &  s[0];
    wire r_ns =  s[1];
    wire v_eo =  s[1] & (~s[0]);
    wire a_eo =  s[1] &  s[0];
    wire r_eo = ~s[1];

    assign luces = {v_ns, a_ns, r_ns, v_eo, a_eo, r_eo};
endmodule

module contador_direccional_4vias (
    input  wire        clk,
    input  wire        rst,
    input  wire        clear_day,
    input  wire [3:0]  pulso_dir, // [3]=N, [2]=S, [1]=E, [0]=O
    output reg  [15:0] cnt_n,
    output reg  [15:0] cnt_s,
    output reg  [15:0] cnt_e,
    output reg  [15:0] cnt_o
);
    always @(posedge clk or posedge rst) begin
        if (rst || clear_day) begin
            cnt_n <= 16'd0;
            cnt_s <= 16'd0;
            cnt_e <= 16'd0;
            cnt_o <= 16'd0;
        end else begin
            if (pulso_dir[3] && (cnt_n != 16'hFFFF)) cnt_n <= cnt_n + 16'd1;
            if (pulso_dir[2] && (cnt_s != 16'hFFFF)) cnt_s <= cnt_s + 16'd1;
            if (pulso_dir[1] && (cnt_e != 16'hFFFF)) cnt_e <= cnt_e + 16'd1;
            if (pulso_dir[0] && (cnt_o != 16'hFFFF)) cnt_o <= cnt_o + 16'd1;
        end
    end
endmodule

module registrador_anual_365 #(
    parameter integer SEG_POR_DIA = 86_400
)(
    input  wire         clk,
    input  wire         rst,
    input  wire         tick_1s,
    input  wire [255:0] bus_conteos_hoy, // 16 vias * 16 bits
    output reg  [8:0]   dia_actual,      // 0..364
    output reg          log_grabado
);
    // Memoria anual: 365 días x 256 bits
    reg [255:0] memoria_anual [0:364];
    integer     seg_dia;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            seg_dia    <= 0;
            dia_actual <= 9'd0;
            log_grabado <= 1'b0;
        end else begin
            log_grabado <= 1'b0;
            if (tick_1s) begin
                if (seg_dia >= (SEG_POR_DIA - 1)) begin
                    memoria_anual[dia_actual] <= bus_conteos_hoy;
                    log_grabado <= 1'b1;
                    seg_dia <= 0;
                    if (dia_actual == 9'd364)
                        dia_actual <= 9'd0;
                    else
                        dia_actual <= dia_actual + 9'd1;
                end else begin
                    seg_dia <= seg_dia + 1;
                end
            end
        end
    end
endmodule

module control_trafico_top #(
    parameter integer CLK_FREQ = 50_000_000
)(
    input  wire        clk,
    input  wire        rst,
    input  wire [15:0] pulsos_vehiculos, // 4 intersecciones x 4 dir (N,S,E,O)
    output wire [5:0]  luces_i1,
    output wire [5:0]  luces_i2,
    output wire [5:0]  luces_i3,
    output wire [5:0]  luces_i4,
    output wire [8:0]  dia_actual,
    output wire        log_grabado
);
    wire tick_1s;
    divisor_1hz #(.CLK_FREQ(CLK_FREQ)) u_div (
        .clk(clk), .rst(rst), .tick_1s(tick_1s)
    );

    semaforo_interseccion #(.T_VERDE(30), .T_AMARILLO(5)) u_i1 (
        .clk(clk), .rst(rst), .tick_1s(tick_1s), .phase_offset_en(1'b0), .luces(luces_i1)
    );
    semaforo_interseccion #(.T_VERDE(30), .T_AMARILLO(5)) u_i2 (
        .clk(clk), .rst(rst), .tick_1s(tick_1s), .phase_offset_en(1'b1), .luces(luces_i2)
    );
    semaforo_interseccion #(.T_VERDE(30), .T_AMARILLO(5)) u_i3 (
        .clk(clk), .rst(rst), .tick_1s(tick_1s), .phase_offset_en(1'b1), .luces(luces_i3)
    );
    semaforo_interseccion #(.T_VERDE(30), .T_AMARILLO(5)) u_i4 (
        .clk(clk), .rst(rst), .tick_1s(tick_1s), .phase_offset_en(1'b0), .luces(luces_i4)
    );

    wire [15:0] c_n[0:3], c_s[0:3], c_e[0:3], c_o[0:3];
    genvar g;
    generate
        for (g = 0; g < 4; g = g + 1) begin : gen_cnt
            contador_direccional_4vias u_cnt (
                .clk(clk), .rst(rst), .clear_day(log_grabado),
                .pulso_dir(pulsos_vehiculos[g*4 +: 4]),
                .cnt_n(c_n[g]), .cnt_s(c_s[g]), .cnt_e(c_e[g]), .cnt_o(c_o[g])
            );
        end
    endgenerate

    wire [255:0] bus_hoy = {
        c_n[3], c_s[3], c_e[3], c_o[3],
        c_n[2], c_s[2], c_e[2], c_o[2],
        c_n[1], c_s[1], c_e[1], c_o[1],
        c_n[0], c_s[0], c_e[0], c_o[0]
    };

    registrador_anual_365 #(.SEG_POR_DIA(86_400)) u_reg (
        .clk(clk), .rst(rst), .tick_1s(tick_1s),
        .bus_conteos_hoy(bus_hoy),
        .dia_actual(dia_actual),
        .log_grabado(log_grabado)
    );
endmodule