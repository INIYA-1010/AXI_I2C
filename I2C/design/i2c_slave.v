//==============================================================================
// File Name    : i2c_slave.v
// Block Name   : i2c_slave_model
// Project      : I2C
// Language     : Verilog HDL
//==============================================================================
// Description  : Behavioral I2C Slave Model (7-bit address, write ACK, read byte)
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

localparam IDLE       = 3'd0;
localparam GET_ADDR   = 3'd1;
localparam ADDR_ACK   = 3'd2;
localparam WRITE_DATA = 3'd3;
localparam READ_DATA  = 3'd4;
localparam DATA_ACK   = 3'd5;

reg [2:0] state;
reg [7:0] addr_shift;
reg [7:0] rx_shift;
reg [7:0] tx_shift;
reg [7:0] rx_data;
reg [7:0] tx_data;
reg [2:0] bit_cnt;
reg       rw;
reg       addr_match;
reg       sda_en;
reg       sda_out;

assign sda = (sda_en && !sda_out) ? 1'b0 : 1'bz;

// I2C START condition: falling SDA while SCL is high
always @(negedge sda or negedge rst_n) begin
    if (!rst_n) begin
        state      <= IDLE;
        bit_cnt    <= 3'd0;
        addr_shift <= 8'd0;
        rx_shift   <= 8'd0;
        tx_shift   <= DATA_BYTE;
        rx_data    <= 8'd0;
        tx_data    <= DATA_BYTE;
        rw         <= 1'b0;
        addr_match <= 1'b0;
        sda_en     <= 1'b0;
        sda_out    <= 1'b1;
    end else if (scl === 1'b1) begin
        state      <= GET_ADDR;
        bit_cnt    <= 3'd0;
        addr_shift <= 8'd0;
        addr_match <= 1'b0;
        sda_en     <= 1'b0;
        sda_out    <= 1'b1;
    end
end

// I2C STOP condition: rising SDA while SCL is high
always @(posedge sda) begin
    if (rst_n && (scl === 1'b1)) begin
        state      <= IDLE;
        bit_cnt    <= 3'd0;
        sda_en     <= 1'b0;
        sda_out    <= 1'b1;
    end
end

// Sample incoming bits on rising edge of SCL
always @(posedge scl) begin
    if (rst_n) begin
        case (state)
            GET_ADDR: begin
                addr_shift <= {addr_shift[6:0], sda};
                if (bit_cnt == 3'd7) begin
                    rw         <= sda;
                    addr_match <= (addr_shift[6:0] == SLAVE_ADDR);
                    bit_cnt    <= 3'd0;
                    state      <= ADDR_ACK;
                end else begin
                    bit_cnt <= bit_cnt + 1'b1;
                end
            end

            ADDR_ACK: begin
                if (addr_match) begin
                    tx_shift <= tx_data;
                    state    <= rw ? READ_DATA : WRITE_DATA;
                end else begin
                    state <= IDLE;
                end
            end

            WRITE_DATA: begin
                rx_shift <= {rx_shift[6:0], sda};
                if (bit_cnt == 3'd7) begin
                    rx_data <= {rx_shift[6:0], sda};
                    bit_cnt <= 3'd0;
                    state   <= DATA_ACK;
                end else begin
                    bit_cnt <= bit_cnt + 1'b1;
                end
            end

            READ_DATA: begin
                if (bit_cnt == 3'd7) begin
                    bit_cnt <= 3'd0;
                    state   <= DATA_ACK;
                end else begin
                    bit_cnt <= bit_cnt + 1'b1;
                end
            end

            DATA_ACK: begin
                state <= IDLE;
            end

            default: ;
        endcase
    end
end

// Drive SDA safely on falling edge of SCL
always @(negedge scl) begin
    if (rst_n) begin
        case (state)
            ADDR_ACK: begin
                if (addr_match) begin
                    sda_en  <= 1'b1;
                    sda_out <= 1'b0; // Send ACK
                end else begin
                    sda_en <= 1'b0;
                end
            end

            WRITE_DATA: begin
                sda_en  <= 1'b0;
                sda_out <= 1'b1;
            end

            READ_DATA: begin
                sda_en   <= 1'b1;
                sda_out  <= tx_shift[7];
                tx_shift <= {tx_shift[6:0], 1'b0};
            end

            DATA_ACK: begin
                if (!rw) begin
                    sda_en  <= 1'b1;
                    sda_out <= 1'b0; // Slave ACK after write byte
                end else begin
                    sda_en  <= 1'b0; // Release SDA for Master NACK/ACK after read
                    sda_out <= 1'b1;
                end
            end

            default: begin
                sda_en  <= 1'b0;
                sda_out <= 1'b1;
            end
        endcase
    end
end

endmodule
