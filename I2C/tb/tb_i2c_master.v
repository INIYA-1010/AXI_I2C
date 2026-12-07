//==============================================================================
// File Name    : tb_i2c_master.v
// Block Name   : tb_i2c_master
// Project      : I2C
// Project Root : /home/nova/Projects/I2C
// Language     : Verilog HDL
//==============================================================================
//
// Description  :
//
//
// Dependencies :
//   None
//
// Author       : INIYAVAN
// Created On   : 20-Jul-2026
//==============================================================================
// Revision History
//------------------------------------------------------------------------------
// Version | Date        | Author     | Description
//------------------------------------------------------------------------------
// 1.0     | 20-Jul-2026 | INIYAVAN | Initial implementation
//==============================================================================

module tb_i2c_master;

reg clk;
reg rst_n;
reg start;
reg stop;
reg [6:0] addr;
reg wr;
reg [7:0] in_data;

wire [7:0] out_data;
wire done;
wire ACK;

tri1 sda;
tri1 scl;

pullup(sda);
pullup(scl);

i2c_master #(
    .SYS_CLK_FREQ(50000000),
    .I2C_BUS_FREQ(100000)
) dut (
    .clk(clk),
    .rst_n(rst_n),
    .start(start),
    .stop(stop),
    .addr(addr),
    .wr(wr),
    .in_data(in_data),
    .out_data(out_data),
    .done(done),
    .ACK(ACK),
    .sda(sda),
    .scl(scl)
);

i2c_slave_model
#(
    .SLAVE_ADDR(7'h55),
    .DATA_BYTE (8'h3C)
)
u_i2c_slave
(
    .rst_n(rst_n),
    .scl(scl),
    .sda(sda)
);

initial
begin
    clk = 1'b0;
    forever #10 clk = ~clk;
end

initial
begin
    rst_n = 1'b0;
    start = 1'b0;
    stop = 1'b0;
    addr = 7'h00;
    wr = 1'b0;
    in_data = 8'h00;

    #100;
    rst_n = 1'b1;
end

initial
begin
    $dumpfile("i2c_master.vcd");
    $dumpvars(0,tb_i2c_master);
end

initial
begin
    $display("========================================");
    $display("      I2C MASTER TESTBENCH STARTED      ");
    $display("========================================");
    $display("Time\tState\tSCL\tSDA\tStart\tDone\tACK");
end


reg [3:0] prev_state;

always @(posedge clk)
begin
    if(prev_state != dut.current_state)
    begin
        $display("[%0t] STATE : %0d -> %0d", $time, prev_state, dut.current_state);

        prev_state <= dut.current_state;
    end
end

//-----------------------------------------------------
// Bit Monitor
//-----------------------------------------------------
reg [3:0] prev_bit;

always @(posedge clk)
begin
    if(prev_bit != dut.bit_cnt)
    begin
        $display("[%0t] BIT=%0d SHIFT=%h",
                 $time,
                 dut.bit_cnt,
                 dut.shift_reg);

        prev_bit <= dut.bit_cnt;
    end
end

initial
begin
    prev_state = 4'hF;
    prev_bit   = 4'hF;
end

    initial
    begin
    @(posedge rst_n);

    #100;

    $display("--------------------------------");
    $display("WRITE TEST START");
    $display("--------------------------------");

    addr    = 7'h55;
    wr      = 1'b0;
    in_data = 8'hA5;
    stop    = 1'b1;

    start   = 1'b1;
    #20;
    start   = 1'b0;

    wait(done);

    $display("--------------------------------");
    $display("WRITE TEST COMPLETE");
    $display("--------------------------------");
    @(posedge clk);
@(posedge clk);

    #1000;

$display("[%0t] DUT returned to IDLE", $time);

wait(dut.current_state == dut.STATE_IDLE);

@(posedge clk);
$display("--------------------------------");
$display("READ TEST START");
$display("--------------------------------");

   i2c_read(7'h55);

    $display("--------------------------------");
    $display("READ TEST COMPLETE");
    $display("--------------------------------");

    #1000;

end

task i2c_read;
input [6:0] slave_addr;
begin
    $display("[%0t] READ TASK ENTER",$time);

    addr = slave_addr;
    wr   = 1'b1;
    stop = 1'b1;

    start = 1'b1;
    @(posedge clk);
    start = 1'b0;

    $display("[%0t] WAITING FOR DONE",$time);

    wait(done);

    $display("[%0t] DONE RECEIVED",$time);

    $display("READ=%02h",out_data);
end
endtask

initial begin
#100000;
$finish;
end
always @(posedge clk)
begin
    if(start)
        $display("[%0t] START asserted, wr=%b state=%0d",$time, wr, dut.current_state);
end

always @(posedge scl)
begin
    $display("[%0t] SCL↑  SDA=%b", $time, sda);
end

always @(negedge scl)
begin
    $display("[%0t] SCL↓  SDA=%b", $time, sda);
end

always @(posedge done)
begin
    $display("================================");
    $display("TRANSACTION DONE @ %0t", $time);
    $display("ACK      = %b", ACK);
    $display("OUT_DATA = %02h", out_data);
    $display("================================");
end

reg [2:0] prev_slave_state;

initial
    prev_slave_state = 3'h7;

always @(u_i2c_slave.state)
begin
    if(prev_slave_state != u_i2c_slave.state)
    begin
        $display("[%0t] SLAVE STATE : %0d -> %0d",
                 $time,
                 prev_slave_state,
                 u_i2c_slave.state);

        prev_slave_state = u_i2c_slave.state;
    end
end
always @(posedge scl)
begin
    $display("[%0t] SLAVE: STATE=%0d BIT=%0d ADDR=%02h RX=%02h TX=%02h RW=%b MATCH=%b",
             $time,
             u_i2c_slave.state,
             u_i2c_slave.bit_cnt,
             u_i2c_slave.addr_shift,
             u_i2c_slave.rx_shift,
             u_i2c_slave.tx_shift,
             u_i2c_slave.rw,
             u_i2c_slave.addr_match);
end
endmodule


