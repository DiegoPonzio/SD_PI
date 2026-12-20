// Extracto estructural de la FSM del semáforo en Verilog

module semaforo_fsm (
    input  wire clk, rst, t_fin,
    output wire v_ns, a_ns, r_ns, v_eo, a_eo, r_eo
);
    reg [1:0] estado, sig_estado;

    always @(posedge clk or posedge rst) begin
        if (rst) estado <= 2'b00;
        else     estado <= sig_estado;
    end

    always @(*) begin
        sig_estado = t_fin ? (estado + 2'b01) : estado;
    end

    assign v_ns = (~estado[1]) & (~estado[0]);
    assign a_ns = (~estado[1]) & estado[0];
    assign r_ns = estado[1];
    assign v_eo = estado[1] & (~estado[0]);
    assign a_eo = estado[1] & estado[0];
    assign r_eo = ~estado[1];
endmodule