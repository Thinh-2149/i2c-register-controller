module test;
    reg clk=0, reset=1, start=0, read_mode=0, ack_enabled=1;
    reg [6:0] target_address=7'h48;
    reg [7:0] register_address=2, write_byte=8'ha5, target_byte=8'h5a;
    wire scl_low,sda_low,busy,done,nack;
    wire [7:0] read_byte;
    wire target_pull=(dut.state==3 && ack_enabled) || (dut.state==7 && !target_byte[dut.bit_index]);
    wire sda_in=!(sda_low || target_pull);
    circuit dut(.*);
    always #5 clk=~clk;
    task tick; begin @(posedge clk); #1; end endtask
    reg [23:0] observed;
    integer bits_seen, restarts, read_nacks;
    always @(posedge clk) if(!reset && dut.phase==1) begin
        if(dut.state==2) begin observed={observed[22:0],sda_in}; bits_seen=bits_seen+1; end
        if(dut.state==8 && sda_in) read_nacks=read_nacks+1;
    end
    always @(posedge clk) if(!reset && dut.state==6) restarts=restarts+1;
    task transfer(input reading,input acknowledged,input [23:0] expected);
        integer cycles;
        begin
            observed=0; bits_seen=0; restarts=0; read_nacks=0;
            read_mode=reading; ack_enabled=acknowledged; start=1; tick; start=0;
            for(cycles=0;cycles<160 && !done;cycles=cycles+1) tick;
            if(!done || busy || nack!==!acknowledged || observed!==expected)
                $fatal(1,"I2C fields %h count %d",observed,bits_seen);
            if(bits_seen!=(acknowledged?24:8)) $fatal(1,"I2C field count");
            if(reading && (read_byte!==target_byte || restarts!=1 || read_nacks!=1))
                $fatal(1,"I2C read sequence");
            tick;
        end
    endtask
    initial begin
        $dumpfile("trace.vcd"); $dumpvars(0,test);
        tick; reset=0;
        transfer(0,1,24'h9002a5);
        transfer(1,1,24'h900291);
        target_address=7'h49; transfer(0,0,24'h000092);
        $display("PASS I2C writes, repeated start, read, and address NACK"); $finish;
    end
endmodule
