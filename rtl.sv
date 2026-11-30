module circuit (
    input wire clk, reset, start, read_mode, sda_in,
    input wire [6:0] target_address,
    input wire [7:0] register_address, write_byte,
    output reg scl_low, sda_low, done, nack,
    output wire busy,
    output reg [7:0] read_byte
);
    localparam [3:0] IDLE=0, START=1, TX=2, ACK=3, RESTART_LOW=4, RESTART_HIGH=5,
        RESTART_FALL=6, RX=7, READ_NACK=8, STOP_LOW=9, STOP_HIGH=10, STOP_RELEASE=11;
    reg [3:0] state;
    reg [1:0] phase, send_step;
    reg [2:0] bit_index;
    reg [7:0] tx, saved_register, saved_data;
    reg [6:0] saved_target;
    reg saved_read;
    assign busy=state!=IDLE;
    always @* begin
        scl_low=0; sda_low=0;
        case(state)
            START, RESTART_FALL, STOP_HIGH: sda_low=1;
            TX: begin scl_low=phase!=1; sda_low=!tx[bit_index]; end
            ACK, RX, READ_NACK: scl_low=phase!=1;
            RESTART_LOW: scl_low=1;
            STOP_LOW: begin scl_low=1; sda_low=1; end
            default: ;
        endcase
    end
    always @(posedge clk) begin
        if(reset) begin
            state<=IDLE; phase<=0; send_step<=0; bit_index<=7; tx<=0;
            saved_register<=0; saved_data<=0; saved_target<=0; saved_read<=0;
            done<=0; nack<=0; read_byte<=0;
        end else begin
            done<=0;
            case(state)
                IDLE: if(start) begin
                    saved_target<=target_address; saved_register<=register_address;
                    saved_data<=write_byte; saved_read<=read_mode;
                    tx<={target_address,1'b0}; send_step<=0; bit_index<=7; phase<=0;
                    nack<=0; state<=START;
                end
                START: state<=TX;
                TX: if(phase==2) begin
                    phase<=0;
                    if(bit_index==0) state<=ACK;
                    else bit_index<=bit_index-1'b1;
                end else phase<=phase+1'b1;
                ACK: begin
                    if(phase==1) nack<=sda_in;
                    if(phase==2) begin
                        phase<=0; bit_index<=7;
                        if(nack) state<=STOP_LOW;
                        else case(send_step)
                            0: begin tx<=saved_register; send_step<=1; state<=TX; end
                            1: if(saved_read) state<=RESTART_LOW;
                               else begin tx<=saved_data; send_step<=2; state<=TX; end
                            2: state<=STOP_LOW;
                            default: state<=RX;
                        endcase
                    end else phase<=phase+1'b1;
                end
                RESTART_LOW: state<=RESTART_HIGH;
                RESTART_HIGH: state<=RESTART_FALL;
                RESTART_FALL: begin tx<={saved_target,1'b1}; send_step<=3; state<=TX; end
                RX: begin
                    if(phase==1) read_byte[bit_index]<=sda_in;
                    if(phase==2) begin
                        phase<=0;
                        if(bit_index==0) state<=READ_NACK;
                        else bit_index<=bit_index-1'b1;
                    end else phase<=phase+1'b1;
                end
                READ_NACK: if(phase==2) begin phase<=0; state<=STOP_LOW; end
                           else phase<=phase+1'b1;
                STOP_LOW: state<=STOP_HIGH;
                STOP_HIGH: state<=STOP_RELEASE;
                STOP_RELEASE: begin done<=1; state<=IDLE; end
                default: state<=IDLE;
            endcase
        end
    end
endmodule
