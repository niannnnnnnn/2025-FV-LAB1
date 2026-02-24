module fifo_integrity #(
    parameter int DATA_WIDTH = 4, 
    parameter int FIFO_DEPTH = 4,
    parameter int TEST_DEPTH = 8,
    parameter int TEST_WIDTH = ($clog2(TEST_DEPTH)),
    parameter int ADDR_WIDTH = ($clog2(FIFO_DEPTH)))
(
    input clk,
    input rstN,
    input write_en,
    input read_en,
    input [DATA_WIDTH-1:0] write_data,
    input [DATA_WIDTH-1:0] read_data,
    input [ADDR_WIDTH-1:0] wr_ptr,
    input [ADDR_WIDTH-1:0] rd_ptr,
    input full,
    input empty
);

logic [DATA_WIDTH-1:0] mem_in [TEST_DEPTH - 1:0];
logic [DATA_WIDTH-1:0] mem_out [TEST_DEPTH - 1:0];
logic [TEST_WIDTH -1:0] in_ptr;
logic [TEST_WIDTH -1:0] out_ptr;

logic vld_in;
logic vld_out_d;
logic vld_out;
assign vld_in = write_en && (!full  || read_en);
assign vld_out = read_en  && (!empty || write_en);


always_ff @( posedge clk or negedge rstN ) begin
    if ( !rstN ) begin
        vld_out_d <= 1'b0;
    end else begin
        vld_out_d <= vld_out;
    end
end

always_ff @( posedge clk or negedge rstN ) begin
    if ( !rstN ) begin
        in_ptr <= '0;
        for(int i = 0; i < TEST_DEPTH; i++) begin
            mem_in[i] <= '0;
        end
    end else if ( vld_in ) begin
        mem_in[in_ptr] <= write_data;
        in_ptr <= in_ptr + 1;
    end
end

always_ff @( posedge clk or negedge rstN ) begin
    if ( !rstN ) begin
        out_ptr <= '0;
        for(int i = 0; i < TEST_DEPTH; i++) begin
            mem_out[i] <= '0;
        end
    end else if ( vld_out_d ) begin
        mem_out[out_ptr] <= read_data;
        out_ptr <= out_ptr + 1;
    end
end

// overflow and underflow

    property no_overflow_p;
        @(posedge clk) disable iff (!rstN)
        (!vld_in) |=> wr_ptr == $past(wr_ptr);
    endproperty
    no_overflow_a: assert property (no_overflow_p) else $error("FIFO Overflow");

    property no_underflow_p;
        @(posedge clk) disable iff (!rstN)
        (!vld_out) |=> (rd_ptr == $past(rd_ptr));
    endproperty
    no_underflow_a: assert property (no_underflow_p) else $error("FIFO Underflow");

// data integrity
    property data_integrity_corrupt_p;
        @(posedge clk) disable iff (!rstN)
        (vld_out_d) |=> (mem_out[$past($past(out_ptr))] == mem_in[$past($past(out_ptr))]);
    endproperty
    data_integrity_corrupt_a: assert property (data_integrity_corrupt_p) else $error("FIFO Data Corrupted");

    property data_integrity_drop_p;
        @(posedge clk) disable iff (!rstN)
        (empty && $past(empty) && !vld_in && !vld_out)  |=> (out_ptr == in_ptr);
    endproperty
    data_integrity_drop_a: assert property (data_integrity_drop_p) else $error("FIFO Data Dropped");

    property data_integrity_duplicate_p;
        @(posedge clk) disable iff (!rstN)
        (vld_out_d && out_ptr!= '0) ##1 (mem_out[$past(out_ptr)] == mem_out[$past(out_ptr) -1]) |-> (mem_in[$past(out_ptr)] == mem_in[$past(out_ptr) -1]);
    endproperty
    data_integrity_duplicate_a: assert property (data_integrity_duplicate_p) else $error("FIFO Data Duplicated");

    property data_integrity_outoforder_p;
        @(posedge clk) disable iff (!rstN)
        (vld_out_d && out_ptr!= '0) |-> (mem_out[(out_ptr) -1] == mem_in[(out_ptr) -1]);
    endproperty
    data_integrity_outoforder_a: assert property (data_integrity_outoforder_p) else $error("FIFO Data Out of Order");

endmodule

bind FIFO fifo_integrity u_scoreboard (
    .clk       (clk),
    .rstN     (rstN),   
    .write_data   (write_data),
    .read_data  (read_data),
    .wr_ptr    (wr_ptr),
    .rd_ptr    (rd_ptr),
    .full      (full),
    .empty     (empty),
    .read_en   (read_en),
    .write_en  (write_en)
);