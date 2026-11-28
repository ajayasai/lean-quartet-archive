module tb;
    reg clk = 0;
    reg rst, t0, t1, retry0, retry1;
    reg l_in_valid, l_cut;
    reg l_a_v0, l_a_v1;
    reg [3:0] l_a_m0, l_a_m1;
    reg [15:0] l_a_pairs;
    reg [7:0] l_a_lags;
    reg l_b_v0, l_b_v1;
    reg [3:0] l_b_m0, l_b_m1;
    reg [15:0] l_b_pairs;
    reg [7:0] l_b_lags;
    reg r_in_valid, r_cut;
    reg r_a_v0, r_a_v1;
    reg [3:0] r_a_m0, r_a_m1;
    reg [15:0] r_a_pairs;
    reg [7:0] r_a_lags;
    reg r_b_v0, r_b_v1;
    reg [3:0] r_b_m0, r_b_m1;
    reg [15:0] r_b_pairs;
    reg [7:0] r_b_lags;
    reg [191:0] rx_stripe;
    reg [5:0] erase;
    wire l_ready,r_ready,v0,v1,repair_ok;
    wire [191:0] stripe0,stripe1;
    wire [127:0] repair_data;
    quartet_archive dut(.*);

    reg [342:0] stimulus;
    reg [516:0] expected;
    wire [516:0] actual = {l_ready,r_ready,v0,v1,stripe0,stripe1,repair_data,repair_ok};
    integer fd, count, fields;
    initial begin
        fd = $fopen("vectors.txt","r");
        if (!fd) $fatal(1,"cannot open vectors.txt");
        count = 0;
        fields = $fscanf(fd,"%h %h",stimulus,expected);
        while (fields == 2) begin
            {rst,l_in_valid,l_cut,l_a_v0,l_a_v1,l_a_m0,l_a_m1,l_a_pairs,l_a_lags,l_b_v0,l_b_v1,l_b_m0,l_b_m1,l_b_pairs,l_b_lags,
                 r_in_valid,r_cut,r_a_v0,r_a_v1,r_a_m0,r_a_m1,r_a_pairs,r_a_lags,r_b_v0,r_b_v1,r_b_m0,r_b_m1,r_b_pairs,r_b_lags,
                 t0,t1,retry0,retry1,rx_stripe,erase} = stimulus;
            #1;
            if (actual !== expected)
                $fatal(1,"edge %0d stimulus=%h expected=%h actual=%h",count,stimulus,expected,actual);
            clk = 1;
            #1; clk = 0; #1;
            count = count+1;
            fields = $fscanf(fd,"%h %h",stimulus,expected);
        end
        if (!$feof(fd)) $fatal(1,"malformed stimulus");
        $display("Icarus matched all 517 output bits on %0d clock edges",count);
        $finish;
    end
endmodule
