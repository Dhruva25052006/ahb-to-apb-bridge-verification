`timescale 1ns/1ps

module ahb2apb_bridge (
    input  wire        HCLK,
    input  wire        HRESETn,

    // AHB slave side
    input  wire        HSEL,
    input  wire [31:0] HADDR,
    input  wire [1:0]  HTRANS,
    input  wire        HWRITE,
    input  wire [31:0] HWDATA,
    input  wire        HREADYIN,
    output wire [31:0] HRDATA,
    output wire        HREADYOUT,
    output wire        HRESP,

    // APB master side
    output wire [31:0] PADDR,
    output wire        PSEL,
    output wire        PENABLE,
    output wire        PWRITE,
    output wire [31:0] PWDATA,
    input  wire [31:0] PRDATA,
    input  wire        PREADY
);

    localparam [1:0] IDLE   = 2'b00,
                     SETUP  = 2'b01,
                     ENABLE = 2'b10,
                     WDATA  = 2'b11;   // data phase of an AHB write

    reg [1:0]  state;
    reg [31:0] addr_r;
    reg [31:0] wdata_r;
    reg [31:0] rdata_r;
    reg        write_r;

    wire valid;
    assign valid = HSEL && HTRANS[1] && HREADYIN;

    always @(posedge HCLK or negedge HRESETn) begin
        if (!HRESETn) begin
            state   <= IDLE;
            addr_r  <= 32'b0;
            wdata_r <= 32'b0;
            write_r <= 1'b0;
            rdata_r <= 32'b0;
        end else begin
            case (state)

                IDLE: begin
                    if (valid) begin
                        addr_r  <= HADDR;
                        write_r <= HWRITE;
                        // Write data is not valid yet; reads have none
                        state   <= HWRITE ? WDATA : SETUP;
                    end
                end

                WDATA: begin
                    wdata_r <= HWDATA;   // HWDATA is valid in the data phase
                    state   <= SETUP;
                end

                SETUP: begin
                    state <= ENABLE;
                end

                ENABLE: begin
                    if (PREADY) begin
                        if (!write_r)
                            rdata_r <= PRDATA;
                        state <= IDLE;
                    end
                end

                default: begin
                    state <= IDLE;
                end

            endcase
        end
    end

    assign PSEL      = (state == SETUP) || (state == ENABLE);
    assign PENABLE   = (state == ENABLE);

    assign PADDR     = addr_r;
    assign PWRITE    = write_r;
    assign PWDATA    = wdata_r;

    assign HREADYOUT = (state == IDLE);
    assign HRDATA    = rdata_r;
    assign HRESP     = 1'b0;

endmodule
