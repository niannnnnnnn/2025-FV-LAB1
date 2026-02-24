module FIFO #(
    parameter int DATA_WIDTH = 4, 
    parameter int FIFO_DEPTH = 4,
    parameter int ADDR_WIDTH = ($clog2(FIFO_DEPTH))+1)
(
    input reg clk,
    input reg rstN,
    input reg write_en,
    input reg read_en,
    input reg [DATA_WIDTH-1:0] write_data,
    output logic [DATA_WIDTH-1:0] read_data,
    output logic full,
    output logic empty
);
    logic [DATA_WIDTH-1:0] mem [FIFO_DEPTH-1:0];
    logic [ADDR_WIDTH-1:0] wr_ptr;
    logic [ADDR_WIDTH-1:0] rd_ptr;
    logic full_w;
    logic empty_w;


    always_ff @( posedge clk or negedge rstN ) begin : fifo_read
        if ( !rstN ) begin
            read_data <= '0;
            rd_ptr <= '0;
        end else if ( read_en && (!empty_w) ) begin
            read_data <= mem[rd_ptr[ADDR_WIDTH-2:0]];
            rd_ptr <= rd_ptr + {{(ADDR_WIDTH-1){1'b0}},{1'b1}};
        end else if ( read_en && write_en && empty_w) begin
            read_data <= write_data;
            rd_ptr <= rd_ptr + {{(ADDR_WIDTH-1){1'b0}},{1'b1}};
        end else begin
            read_data <= '0;
        end
    end
    

    always_ff @( posedge clk or negedge rstN ) begin : fifo_write
        if ( !rstN ) begin
            wr_ptr <= '0;
            for(int i = 0; i < FIFO_DEPTH; i++) begin
                mem[i] <= '0;
            end
        end else if ( write_en && (!full_w) ) begin
            mem[wr_ptr[ADDR_WIDTH-2:0]] <= write_data;
            wr_ptr <= wr_ptr + {{(ADDR_WIDTH-1){1'b0}},{1'b1}};
        end else if ( write_en && read_en && full_w ) begin
            mem[wr_ptr[ADDR_WIDTH-2:0]] <= write_data;
            wr_ptr <= wr_ptr + {{(ADDR_WIDTH-1){1'b0}},{1'b1}};
        end else begin
            wr_ptr <= wr_ptr;
        end
    end


    assign full_w = (wr_ptr[ADDR_WIDTH-1] != rd_ptr[ADDR_WIDTH-1]) && wr_ptr[ADDR_WIDTH-2:0] == rd_ptr[ADDR_WIDTH-2:0];
    assign empty_w =(wr_ptr[ADDR_WIDTH-1] == rd_ptr[ADDR_WIDTH-1]) && wr_ptr[ADDR_WIDTH-2:0] == rd_ptr[ADDR_WIDTH-2:0];
    assign full = full_w;
    assign empty = empty_w;

endmodule