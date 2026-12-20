`timescale 1ns/1ps

module tb_control_trafico;
    reg         clk = 0;
    reg         rst = 1;
    reg  [15:0] pulsos_vehiculos = 16'd0;
    wire [5:0]  luces_i1, luces_i2, luces_i3, luces_i4;
    wire [8:0]  dia_actual;
    wire        log_grabado;

    always #5 clk = ~clk; // 100 MHz simulado

    control_trafico_top #(.CLK_FREQ(5)) dut (
        .clk(clk), .rst(rst),
        .pulsos_vehiculos(pulsos_vehiculos),
        .luces_i1(luces_i1), .luces_i2(luces_i2),
        .luces_i3(luces_i3), .luces_i4(luces_i4),
        .dia_actual(dia_actual), .log_grabado(log_grabado)
    );

    initial begin
        #25 rst = 0;
        repeat (20) begin
            @(posedge clk);
            pulsos_vehiculos = 16'b0001_0010_0100_1000;
            @(posedge clk);
            pulsos_vehiculos = 16'd0;
            #200;
        end
        $finish;
    end
endmodule