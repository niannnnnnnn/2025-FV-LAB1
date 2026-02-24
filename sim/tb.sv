`timescale 1ns / 1ps
// `include "src/FIFO.sv"
`define CYCLE 10

module fifo_tb;

   // Parameters 
    parameter DATA_WIDTH = 4;
    parameter FIFO_DEPTH = 4;
    parameter ADDR_WIDTH = $clog2(FIFO_DEPTH);

    parameter TEST_LEN = 100;
    parameter MAX_CYCLE = 1000;
    
    // Signals
    reg clk;
    reg rstN;
    reg write_en;
    reg write_en_reg;
    reg read_en_reg;
    reg [DATA_WIDTH-1:0] write_data_reg;
    reg read_en;
    reg [DATA_WIDTH-1:0] write_data;
    wire [DATA_WIDTH-1:0] read_data;
    wire full;
    wire empty;

    FIFO #(DATA_WIDTH, FIFO_DEPTH) 
    duv (
        .clk(clk),
        .rstN(rstN),
        //.write_en(write_en_reg),
        //.read_en(read_en_reg),
        .write_en(write_en),
        .read_en(read_en),
        .write_data(write_data_reg),
        .read_data(read_data),
        .full(full),
        .empty(empty)
    );

    initial begin clk = 0; end
    always #(`CYCLE/2) clk = ~clk; // 10ns clock period


    
    integer golden_cnt, fd,fd_out;
    integer rand_data;
    integer tmp;
    reg [DATA_WIDTH-1:0] golden_data;
    integer test1_flag;
    integer test2_flag;
    integer test3_flag;
    integer test4_flag;
    integer test4_read_cnt;
    integer test4_finish_flag;
    initial begin
       //reset
        golden_cnt = 0;
        read_en = 0;
        write_en = 0;
        write_data ='0;
        test1_flag=0;
        test2_flag=0;
        test3_flag=0;
        test4_flag=0;
        test4_finish_flag = 0;
        rstN = 1;
        #(`CYCLE *2) rstN = 0;
        #(`CYCLE * 1) rstN = 1;



        
        //Test1: write and read fit fifo depth test
        $display("==========================================");
        $display("Test1 start: test read and write");
        test1_flag=1;
        fd = $fopen("tb/fifo_data.txt", "w");
        if (fd == 0) begin
            $display("Failed to open file.");
            $finish;
        end
        while (golden_cnt < FIFO_DEPTH) begin
            @(posedge clk);
            rand_data = $urandom_range(0, 15);
            write_data = rand_data;
            write_en = $urandom_range(0, 1);
            if(write_en && (!full)) begin
                golden_cnt++;
                // $fdisplay(fd,"%0d", write_data);
                // $display("W: %0d", write_data);
            end
        end

        #(`CYCLE);
        write_en = 0;
        $fclose(fd);
        fd = $fopen("tb/fifo_data.txt", "r");
        //read fifo
        while (golden_cnt > 0) begin
            @(posedge clk);
            read_en = $urandom_range(0, 1);
            // $display("read_en: %0d, empty: %0d", read_en, empty);
            if(read_en && (!empty)) begin
                #(`CYCLE);
                // @(negedge clk);
                read_en = 0;
                // $fscanf(fd, "%d", golden_data);
                golden_cnt = golden_cnt-1;
                // if (golden_data !== read_data) begin
                //     $display("wrong!=> golden_cnt: %0d, R: %0d, G: %0d", golden_cnt, read_data, golden_data);
                // end  else begin
                //     $display("correct!=> golden_cnt: %0d, R: %0d, G: %0d", golden_cnt, read_data, golden_data);
                // end
            end
            // $display("golden_cnt: %0d", golden_cnt);
        end
        #(`CYCLE);
        $fclose(fd);
        test1_flag=0;
        read_en=0;
        write_en=0;
        //end test1



        //Test2: test overflow and underflow
        $display("==========================================");
        $display("Test2 start: test overflow and underflow");
        test2_flag=1;
        golden_cnt = 0;
        //test underflow
        $display("======test underflow ===========");
        while (golden_cnt < 4) begin
            @(posedge clk);
            read_en = 1;
            golden_cnt += 1;
            if(read_en) begin
                #(`CYCLE);
                // $display("empty= %0d, read_data= %0d", empty, read_data);
                read_en = 0;
                // if (empty == 0 || read_data != 0) begin
                //     $display("Wrong!! => empty= %0d, read_data= %0d", empty, read_data);
                // end  else begin
                //     $display("Correct!! => empty= %0d, read_data= %0d", empty, read_data);
                // end
            end
            // $display("golden_cnt: %0d", golden_cnt);
        end

        #(`CYCLE*3);

        //test overflow
        $display("======test overflow ===========");
        golden_cnt=0;
        fd = $fopen("tb/fifo_data.txt", "w");
        if (fd == 0) begin
            $display("Failed to open file.");
            $finish;
        end
        while (golden_cnt < FIFO_DEPTH + 3) begin
            @(posedge clk);
            rand_data = golden_cnt;
            write_data = rand_data;
            write_en = 1;
            if(write_en && (!full)) begin
                golden_cnt++;
                // $fdisplay(fd,"%0d", write_data);
                // $display("tb write: %0d", write_data);
                // $display("fifo mem:");
                // for (int i = FIFO_DEPTH-1; i >= 0; i--) begin
                //     $write("%d ", duv.mem[i]);
                // end
                // $display(" ");
            end else begin
                golden_cnt++;
                // $display("tb write: %0d", write_data);
                // $display("fifo mem:");
                // for (int i = FIFO_DEPTH-1; i >= 0; i--) begin
                //     $write("%d ", duv.mem[i]);
                // end
                // $display(" ");

            end
        end

        test2_flag=0;
        read_en=0;
        write_en=0;
        #(`CYCLE*3);
        //TODO:reset task
        //end test2

        //Test3: read and write at full or empty
        $display("==========================================");
        $display("Test3 start: read and write at full or empty");
        $display("time: %0t", $time);
        test3_flag=1;
        $display("======read and write at full ===========");
        $display("current rd_ptr= %0d, wr_ptr= %0d", duv.rd_ptr, duv.wr_ptr);
        $display("current fifo mem:");
        for (int i = FIFO_DEPTH-1; i >= 0; i--) begin
            $write("%d ", duv.mem[i]);
        end
        $display(" ");
        //read and w at full
        write_en = 1;
        read_en = 1;
        rand_data = $urandom_range(0, 15);
        write_data = rand_data;
        tmp = duv.mem[duv.rd_ptr[1:0]];
        $display("tb write: %0d", write_data); 
        // $display("current rd_ptr= %0d, temp = %0d, wr_ptr= %0d", duv.rd_ptr[1:0], tmp, duv.wr_ptr);
        #(`CYCLE);
        write_en = 0;
        read_en = 0;
        // $display("time: %0t", $time);
        // $display("fifo mem1:");
        // for (int i = FIFO_DEPTH-1; i >= 0; i--) begin
        //     $write("%d ", duv.mem[i]);
        // end
        // $display(" ");
        // $display("read_data = %0d", read_data);
        // if((read_data != tmp) || write_data != duv.mem[(duv.wr_ptr == 0? 3:duv.wr_ptr-3'd1)]) begin
        //     $display("Wrong!! => read_data= %0d, golden= %0d, fifo mem[wr_ptr-1]= %0d, golden= %0d", read_data, tmp,duv.mem[(duv.wr_ptr == 0? 3:duv.wr_ptr-3'd1)], write_data);
        // end  else begin
        //     $display("Correct!! => read_data= %0d, golden= %0d, fifo mem[wr_ptr-1]= %0d, golden= %0d", read_data, tmp, duv.mem[duv.wr_ptr-3'd1], write_data);
        // end

        #(`CYCLE);

        $display("======read and write at empty ===========");
        //empty fifo first
        golden_cnt = 0;
        while (golden_cnt < FIFO_DEPTH) begin
            @(posedge clk);
            read_en = 1;
            if(read_en && (!empty)) begin 
                #(`CYCLE);
                read_en = 0;
                golden_cnt = golden_cnt+1;
            end
        end
        //read and w at empty
        write_en = 1;
        read_en = 1;
        rand_data = $urandom_range(0, 15);
        write_data = rand_data;
        tmp = duv.mem[duv.wr_ptr];
        $display("tb write: %0d", write_data); 
        #(`CYCLE);
        write_en = 0;
        read_en = 0;// $display("fifo mem:");
        // for (int i = FIFO_DEPTH-1; i >= 0; i--) begin
        //     $write("%d ", duv.mem[i]);
        // end
        // $display(" ");
        // $display("read_data = %0d", read_data);
        // if((read_data != write_data) || duv.mem[duv.wr_ptr-1] != write_data) begin
        //     $display("Wrong!! => read_data= %0d, write_data= %0d, fifo mem[wr_ptr-1]= %0d", read_data, write_data, duv.mem[duv.wr_ptr-1]);
        // end  else begin
        //     $display("Correct!! => read_data= %0d, write_data= %0d, fifo mem[wr_ptr-1]= %0d", read_data, write_data, duv.mem[duv.wr_ptr-1]);
        // end

        test3_flag=0;
        //end test3




        
        #(`CYCLE);


        //Test4: write and read many times
        test4_flag=1;
        golden_cnt = 0;
        write_en = 0;
        read_en = 0;
        $display("==========================================");
        $display("Test4 start: test read and write many times");
        fd = $fopen("tb/fifo_data_test4.txt", "w");
        // fd_out = $fopen("tb/fifo_output.txt", "w");
        if (fd == 0 ) begin
            $display("Failed to open file.");
            $finish;
        end

        while (golden_cnt < TEST_LEN) begin
            @(posedge clk);
            // #(`CYCLE);
            rand_data = $urandom_range(1, 15);
            write_data = rand_data;
            write_en = $urandom_range(0, 1);
            read_en = $urandom_range(0, 1);
            if(write_en && (!full)) begin
                $fdisplay(fd,"%0d", rand_data);
                // $display("W: %0d", rand_data);
            end else if(write_en && read_en) begin
                $fdisplay(fd,"%0d", rand_data);
                // $display("W: %0d", rand_data);
            end
            golden_cnt = golden_cnt+1;
        end

        test4_flag=0;
        #(`CYCLE);
        test4_finish_flag = 1;

        //end test4
        $fclose(fd);
        $fclose(fd_out);

        #(`CYCLE);
        write_en = 0;
        while(!test4_finish_flag) begin
            @(posedge clk);
        end 
        $display("test4 finish!!!!!!!!!!");

        //read test4 output file to compare write data align with read data
        fd = $fopen("tb/fifo_data_test4.txt", "r");
        fd_out = $fopen("tb/fifo_output_test4.txt", "r");

        if (fd == 0 || fd_out == 0) begin
            $display("Failed to open file.");
            $finish;
        end
        //compare two file based on write file length
        golden_cnt = 0;
        for (golden_cnt = 0; golden_cnt < test4_read_cnt-1; golden_cnt = golden_cnt + 1) begin
            $fscanf(fd, "%d", golden_data);
            $fscanf(fd_out, "%d", tmp);
            if (golden_data !== tmp) begin
                $display("Test4 wrong!=> golden_cnt: %0d, W: %0d, R: %0d", golden_cnt, golden_data, tmp);
                $finish;
            end  else begin
                $display("Test4 correct!=> golden_cnt: %0d, W: %0d, R: %0d", golden_cnt, golden_data, tmp);
            end
        end
        $display("Test4 finish and correct!!!!!!!!!!");
        
        $fclose(fd);
        $fclose(fd_out);
        $finish;
    end

initial begin
  test4_read_cnt = 0;
  fd_out = $fopen("tb/fifo_output_test4.txt", "w");
  if (fd_out == 0) begin
      $display("Failed to open file.");
      $finish;
  end
  fd = $fopen("tb/fifo_data.txt", "w");
  if (fd == 0) begin
      $display("Failed to open file.");
      $finish;
  end

  // monitor every test
  forever begin
    @(negedge clk);  // 每個 cycle 檢查一次
    //test1
    if(test1_flag)begin
      if(write_en && (!full)) begin
          $fdisplay(fd,"%0d", write_data);
          $display("W: %0d", write_data);
      end

      if(read_en && (!empty)) begin
          #(`CYCLE);
          $fscanf(fd, "%d", golden_data);
          if (golden_data !== read_data) begin
              $display("wrong!=> golden_cnt: %0d, R: %0d, G: %0d", golden_cnt, read_data, golden_data);
          end  else begin
              $display("correct!=> golden_cnt: %0d, R: %0d, G: %0d", golden_cnt, read_data, golden_data);
          end
      end
    end

    //test2
    if(test2_flag) begin

      if(read_en) begin
          #(`CYCLE);
          // $display("empty= %0d, read_data= %0d", empty, read_data);
          if (empty == 0 || read_data != 0) begin
              $display("Wrong!! => empty= %0d, read_data= %0d", empty, read_data);
          end  else begin
              $display("Correct!! => empty= %0d, read_data= %0d", empty, read_data);
          end
      end


      if(write_en && (!full)) begin
        $fdisplay(fd,"%0d", write_data);
        $display("tb write: %0d", write_data);
        $display("fifo mem:");
        for (int i = FIFO_DEPTH-1; i >= 0; i--) begin
            $write("%d ", duv.mem[i]);
        end
        $display(" ");
    end else begin
        $display("tb write: %0d", write_data);
        $display("fifo mem:");
        for (int i = FIFO_DEPTH-1; i >= 0; i--) begin
            $write("%d ", duv.mem[i]);
        end
        $display(" ");

    end
    end

    //test3
    if(test3_flag) begin
      if(write_en && read_en) begin
        
        #(`CYCLE);
        $display("time: %0t", $time);
        $display("fifo mem1:");
        for (int i = FIFO_DEPTH-1; i >= 0; i--) begin
            $write("%d ", duv.mem[i]);
        end
        $display(" ");
        $display("read_data = %0d", read_data);
        if((read_data != tmp) || write_data != duv.mem[(duv.wr_ptr == 0? 3:duv.wr_ptr-3'd1)]) begin
            $display("Wrong!! => read_data= %0d, golden= %0d, fifo mem[wr_ptr-1]= %0d, golden= %0d", read_data, tmp,duv.mem[(duv.wr_ptr == 0? 3:duv.wr_ptr-3'd1)], write_data);
        end  else begin
            $display("Correct!! => read_data= %0d, golden= %0d, fifo mem[wr_ptr-1]= %0d, golden= %0d", read_data,tmp, duv.mem[(duv.wr_ptr == 0? 3:duv.wr_ptr-3'd1)], write_data);
        end
      end
    end

    if (test4_flag) begin
      if (read_en && !empty) begin
        #(`CYCLE);
        // $display("time: %0t", $time);
        $fdisplay(fd_out,"%0d", read_data);
        // $display("R: %0d", read_data);
        test4_read_cnt = test4_read_cnt + 1;
      end
      else if (write_en && read_en) begin
        #(`CYCLE);
        // $display("time: %0t", $time);
        $fdisplay(fd_out,"%0d", read_data);
        // $display("R: %0d", read_data);
        test4_read_cnt = test4_read_cnt + 1;
      end
    end
  end
  
  $fclose(fd);
  $fclose(fd_out);
end

    
    integer cycle_cnt;
    initial begin
        cycle_cnt=0;
        while(1) begin
            @(posedge clk);
            cycle_cnt+=1;
            if(cycle_cnt >= MAX_CYCLE) begin
                $display("Reach maxcycle!!!!!!!!!!");
                $finish;
            end
        end
    end

    always_ff @(posedge clk or negedge rstN) begin
        if (!rstN) begin
            write_en_reg <= '0;
            read_en_reg <= '0;
            write_data_reg <= '0;
        end else begin
            write_en_reg <= write_en;
            read_en_reg <= read_en;
            write_data_reg <= write_data;
        end
    end



    initial begin
    $fsdbDumpfile("fifo_tb.fsdb");
    $fsdbDumpvars("+struct", "+mda", fifo_tb);
    end


endmodule
