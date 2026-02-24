module my_scoreboard (
    input clk, rst_b,
    input [3:0] data_in, //4bits
    input [3:0] data_out,
    input read_en,
    input write_en,
    input full,
    input empty
);

  logic vld_in;
  logic vld_out_d;
  logic vld_out;
  assign vld_in = write_en && (!full  || read_en);
  assign vld_out = read_en  && (!empty || write_en);  
  

  always_ff @( posedge clk or negedge rst_b ) begin
      if ( !rst_b ) begin
          vld_out_d <= 1'b0;
      end else begin
          vld_out_d <= vld_out;
      end
  end


  jasper_scoreboard_3 #(
    .CHUNK_WIDTH(4), // 4bits
    .IN_CHUNKS(1),
    .OUT_CHUNKS(1),
    .ORDERING(`JS3_IN_ORDER),
    .SINGLE_CLOCK(1),
    .MAX_PENDING(16)
  ) scoreboard (
    .clk(clk),
    .rstN(rst_b),
    .incoming_vld(vld_in),
    .incoming_data(data_in),
    .outgoing_vld(vld_out_d),
    .outgoing_data(data_out)
  );


endmodule

bind FIFO my_scoreboard u_scoreboard (
  .clk       (clk),
  .rst_b     (rstN),                        
  .data_in   (write_data),
  .data_out  (read_data),
  .read_en   (read_en),
  .write_en  (write_en),
  .full      (full),
  .empty     (empty)
);