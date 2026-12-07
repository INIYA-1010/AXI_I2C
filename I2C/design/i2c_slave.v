//==============================================================================
// File Name    : i2c_slave.v
// Block Name   : i2c_slave
// Project      : AXI_I2C
// Project Root : /home/nova/Projects/AXI_I2C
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
// Created On   : 22-Jul-2026
//==============================================================================
// Revision History
//------------------------------------------------------------------------------
// Version | Date        | Author     | Description
//------------------------------------------------------------------------------
// 1.0     | 22-Jul-2026 | INIYAVAN | Initial implementation
//==============================================================================

module i2c_slave_model
#(
    parameter SLAVE_ADDR = 7'h55,
    parameter DATA_BYTE  = 8'h3C
)
(
    input  wire rst_n,
    inout  wire scl,
    inout  wire sda
);

//============================================================
// State Encoding
//============================================================

localparam IDLE       = 3'd0;
localparam GET_ADDR   = 3'd1;
localparam ADDR_ACK   = 3'd2;
localparam WRITE_DATA = 3'd3;
localparam READ_DATA  = 3'd4;
localparam DATA_ACK   = 3'd5;

//============================================================
// Registers
//============================================================

reg [2:0] state;

reg [7:0] addr_shift;
reg [7:0] rx_shift;
reg [7:0] tx_shift;

reg [7:0] rx_data;
reg [7:0] tx_data;

reg [2:0] bit_cnt;

reg rw;
reg addr_match;

//============================================================
// Open Drain Driver
//============================================================

reg sda_en;
reg sda_out;
reg [7:0] addr_byte;

assign sda = (sda_en && !sda_out) ? 1'b0 : 1'bz;

always @(posedge scl or negedge rst_n)
begin
    if(!rst_n)
    begin
        state       <= IDLE;

        bit_cnt     <= 3'd0;

        addr_shift  <= 8'd0;
        rx_shift    <= 8'd0;
        tx_shift    <= DATA_BYTE;

        rx_data     <= 8'd0;
        tx_data     <= DATA_BYTE;

        rw          <= 1'b0;
        addr_match  <= 1'b0;

        sda_en      <= 1'b0;
        sda_out     <= 1'b1;
    end
    else
    begin
        case(state)

	//----------------------------------------------------
// IDLE
//----------------------------------------------------
IDLE:
begin
    // Release SDA
    sda_en     <= 1'b0;
    sda_out    <= 1'b1;

    // Reset transaction variables
    bit_cnt    <= 3'd0;
    addr_match <= 1'b0;

    if(start_detect)
    begin
        addr_shift <= 8'd0;
        rx_shift   <= 8'd0;
        tx_shift   <= tx_data;

        state <= GET_ADDR;
    end
end

//----------------------------------------------------
// GET_ADDR
//----------------------------------------------------
GET_ADDR:
begin
    addr_shift <= {addr_shift[6:0], sda};

    if(bit_cnt == 3'd7)
    begin
        addr_byte <= {addr_shift[6:0], sda};
        bit_cnt   <= 3'd0;
        state     <= ADDR_ACK;
    end
    else
    begin
        bit_cnt <= bit_cnt + 1'b1;
    end
end

//----------------------------------------------------
// ADDR_ACK
//----------------------------------------------------
ADDR_ACK:
begin
    rw <= addr_byte[0];

    if(addr_byte[7:1] == SLAVE_ADDR)
    begin
        addr_match <= 1'b1;

        sda_en  <= 1'b1;
        sda_out <= 1'b0;      // ACK

        if(addr_byte[0])
        begin
            tx_shift <= tx_data;
            state    <= READ_DATA;
        end
        else
        begin
            state <= WRITE_DATA;
        end
    end
    else
    begin
        addr_match <= 1'b0;

        sda_en  <= 1'b0;
        sda_out <= 1'b1;

        state <= IDLE;
    end
end

//----------------------------------------------------
// WRITE_DATA
//----------------------------------------------------
WRITE_DATA:
begin
    rx_shift <= {rx_shift[6:0], sda};

    if(bit_cnt == 3'd7)
    begin
        rx_data <= {rx_shift[6:0], sda};

        bit_cnt <= 3'd0;

        state <= DATA_ACK;
    end
    else
    begin
        bit_cnt <= bit_cnt + 1'b1;
    end
end

//----------------------------------------------------
// DATA_ACK
//----------------------------------------------------
DATA_ACK:
begin
    sda_en  <= 1'b1;
    sda_out <= 1'b0;      // ACK

    state <= IDLE;
end

//----------------------------------------------------
// READ_DATA
//----------------------------------------------------
READ_DATA:
begin
    sda_en  <= 1'b1;
    sda_out <= tx_shift[7];

    tx_shift <= {tx_shift[6:0], 1'b0};

    if(bit_cnt == 3'd7)
    begin
        bit_cnt <= 3'd0;
        state   <= DATA_ACK;
    end
    else
    begin
        bit_cnt <= bit_cnt + 1'b1;
    end
end

//----------------------------------------------------
// DATA_ACK
//----------------------------------------------------
DATA_ACK:
begin
    sda_en  <= 1'b0;
    sda_out <= 1'b1;

    state <= IDLE;
end
default:
begin
    state      <= IDLE;
    bit_cnt    <= 3'd0;
    sda_en     <= 1'b0;
    sda_out    <= 1'b1;
    addr_match <= 1'b0;
end
endcase
end
end
endmodule


