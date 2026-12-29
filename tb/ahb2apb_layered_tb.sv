`timescale 1ns/1ps

//=============================================================================
// Layered testbench for ahb2apb_bridge
//
//   tb_top
//    +-- ahb_test
//         +-- ahb_env
//              +-- ahb_generator --(mailbox)--> ahb_driver --> [ahb_if] --> DUT
//              +-- ahb_monitor   (AHB side) --(mailbox)--+
//              +-- apb_monitor   (APB side) --(mailbox)--+--> ahb_scoreboard
//
// Compile as SystemVerilog. Top module: tb_top
//=============================================================================


//=============================================================================
// 1. INTERFACE  (signal bundle)
//=============================================================================
interface ahb_if (input logic HCLK);

    logic        HRESETn = 1'b0;

    // AHB side
    logic        HSEL    = 1'b0;
    logic [31:0] HADDR   = '0;
    logic [1:0]  HTRANS  = 2'b00;
    logic        HWRITE  = 1'b0;
    logic [31:0] HWDATA  = '0;
    logic        HREADYIN;          // tied to HREADYOUT below (single slave)
    logic [31:0] HRDATA;
    logic        HREADYOUT;
    logic        HRESP;

    // APB side
    logic [31:0] PADDR, PWDATA, PRDATA;
    logic        PSEL, PENABLE, PWRITE, PREADY;

    // TB-only control: how many wait states the APB slave model inserts
    int          apb_wait_states = 0;

    // Single-slave bus: the master sees the bridge's own ready signal
    assign HREADYIN = HREADYOUT;

endinterface


//=============================================================================
// 2. APB SLAVE MODEL  (the fake peripheral on the APB side)
//=============================================================================
module apb_slave_model (
    input  logic        HCLK,
    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic        PWRITE,
    input  logic [31:0] PADDR,
    input  logic [31:0] PWDATA,
    input  int          wait_states,
    output logic [31:0] PRDATA,
    output logic        PREADY
);
    logic [31:0] mem [0:255];
    int          wait_cnt = 0;

    initial for (int i = 0; i < 256; i++) mem[i] = 32'h0;

    assign PRDATA = mem[PADDR[9:2]];
    assign PREADY = (wait_cnt == 0);

    always @(posedge HCLK) begin
        if (PSEL && !PENABLE)
            wait_cnt <= wait_states;
        else if (PSEL && PENABLE && wait_cnt != 0)
            wait_cnt <= wait_cnt - 1;
    end

    always @(posedge HCLK)
        if (PSEL && PENABLE && PWRITE && PREADY)
            mem[PADDR[9:2]] <= PWDATA;
endmodule


//=============================================================================
// 3. TESTBENCH CLASSES
//=============================================================================
package ahb_tb_pkg;

    //-------------------------------------------------------------------------
    // Transaction: one AHB transfer (also reused to carry one APB transfer)
    //-------------------------------------------------------------------------
    class ahb_txn;
        rand bit          write;
        rand bit [31:0]   addr;
        rand bit [31:0]   wdata;
        rand bit [1:0]    htrans;        // 10 = NONSEQ (real), 00 = IDLE (ignored)
        rand int unsigned wait_states;   // APB wait states for this transfer
        rand int unsigned idle_cycles;   // idle gap before this transfer
        bit [31:0]        rdata;         // filled in by the monitors

        // Word aligned, 16-word window so reads often hit written locations
        constraint c_addr  { addr[1:0] == 2'b00; addr[31:6] == '0; }

        // Mostly real transfers, a few IDLE ones (HSEL=1 but HTRANS=IDLE).
        // Add 2'b01 (BUSY) / 2'b11 (SEQ) here if you want them too; the bridge
        // only looks at HTRANS[1].
        constraint c_trans { htrans dist { 2'b10 := 90, 2'b00 := 10 }; }

        constraint c_write { write dist { 1'b1 := 50, 1'b0 := 50 }; }
        constraint c_wait  { wait_states dist { 0 := 50, [1:3] :/ 40, [4:6] :/ 10 }; }
        constraint c_idle  { idle_cycles dist { 0 := 60, [1:3] :/ 40 }; }

        function string convert2string();
            return $sformatf("%s addr=%h wdata=%h rdata=%h htrans=%b wait=%0d idle=%0d",
                             write ? "WR" : "RD", addr, wdata, rdata,
                             htrans, wait_states, idle_cycles);
        endfunction
    endclass


    //-------------------------------------------------------------------------
    // Generator: creates randomized transactions and puts them in the mailbox
    //-------------------------------------------------------------------------
    class ahb_generator;
        mailbox #(ahb_txn) gen2drv;
        int unsigned       num_txns  = 100;
        int unsigned       valid_cnt = 0;   // transfers the bridge must accept
        int unsigned       wr_cnt    = 0;
        int unsigned       rd_cnt    = 0;
        int unsigned       ign_cnt   = 0;   // IDLE transfers that must be ignored

        function new(mailbox #(ahb_txn) gen2drv);
            this.gen2drv = gen2drv;
        endfunction

        task run();
            ahb_txn t;
            repeat (num_txns) begin
                t = new();
                if (!t.randomize())
                    $fatal(1, "[GEN] randomization failed");
                if (t.htrans[1]) begin
                    valid_cnt++;
                    if (t.write) wr_cnt++; else rd_cnt++;
                end else
                    ign_cnt++;
                gen2drv.put(t);
            end
            $display("[GEN] generated %0d txns: %0d writes, %0d reads, %0d ignored (IDLE)",
                     num_txns, wr_cnt, rd_cnt, ign_cnt);
        endtask
    endclass


    //-------------------------------------------------------------------------
    // Driver: AHB master model. Pulls transactions and wiggles the pins.
    //-------------------------------------------------------------------------
    class ahb_driver;
        virtual ahb_if     vif;
        mailbox #(ahb_txn) gen2drv;
        int unsigned       count = 0;

        function new(virtual ahb_if vif, mailbox #(ahb_txn) gen2drv);
            this.vif     = vif;
            this.gen2drv = gen2drv;
        endfunction

        task run();
            ahb_txn t;
            while (vif.HRESETn !== 1'b1) @(posedge vif.HCLK);
            repeat (2) @(posedge vif.HCLK);
            forever begin
                gen2drv.get(t);
                drive(t);
                count++;
            end
        endtask

        task drive(ahb_txn t);
            // optional idle gap
            repeat (t.idle_cycles) @(posedge vif.HCLK);

            // only start a new address phase when the bridge is ready
            while (vif.HREADYOUT !== 1'b1) @(posedge vif.HCLK);

            // tell the APB slave model how slow to be for this transfer
            vif.apb_wait_states = t.wait_states;

            // ---- address phase (one cycle) ----
            vif.HSEL   <= 1'b1;
            vif.HADDR  <= t.addr;
            vif.HTRANS <= t.htrans;
            vif.HWRITE <= t.write;
            @(posedge vif.HCLK);                       // bridge samples the address here

            // ---- data phase ----
            vif.HSEL   <= 1'b0;
            vif.HTRANS <= 2'b00;
            vif.HWDATA <= t.wdata;        // driven for reads too: must be ignored

            // wait until the bridge finishes (only for transfers it accepted)
            if (t.htrans[1]) begin
                @(posedge vif.HCLK);
                while (vif.HREADYOUT !== 1'b1) @(posedge vif.HCLK);
            end
        endtask
    endclass


    //-------------------------------------------------------------------------
    // AHB monitor: watches the AHB pins and rebuilds each accepted transfer
    //-------------------------------------------------------------------------
    class ahb_monitor;
        virtual ahb_if     vif;
        mailbox #(ahb_txn) mon2scb;
        int unsigned       err_cnt = 0;

        function new(virtual ahb_if vif, mailbox #(ahb_txn) mon2scb);
            this.vif     = vif;
            this.mon2scb = mon2scb;
        endfunction

        task run();
            ahb_txn t;
            bit busy       = 0;
            bit data_phase = 0;

            forever begin
                @(posedge vif.HCLK);

                if (vif.HRESETn !== 1'b1) begin
                    busy = 0; data_phase = 0;
                    continue;
                end

                // 1. progress a transfer that is already in flight
                if (busy) begin
                    if (data_phase) begin
                        data_phase = 0;
                        if (t.write) t.wdata = vif.HWDATA;
                        if (vif.HREADYOUT !== 1'b0) begin
                            err_cnt++;
                            $display("[AHB_MON] ERROR @%0t: HREADYOUT did not drop after an accepted transfer", $time);
                        end
                    end
                    else if (vif.HREADYOUT === 1'b1) begin   // bridge done
                        if (!t.write) t.rdata = vif.HRDATA;
                        mon2scb.put(t);
                        busy = 0;
                    end
                end

                // 2. detect a newly accepted transfer (same condition as the DUT's 'valid')
                if (!busy && vif.HSEL === 1'b1 && vif.HTRANS[1] === 1'b1
                          && vif.HREADYIN === 1'b1) begin
                    t        = new();
                    t.addr   = vif.HADDR;
                    t.write  = vif.HWRITE;
                    t.htrans = vif.HTRANS;
                    busy       = 1;
                    data_phase = 1;
                end
            end
        endtask
    endclass


    //-------------------------------------------------------------------------
    // APB monitor: watches the APB pins, checks protocol, captures transfers
    //-------------------------------------------------------------------------
    class apb_monitor;
        virtual ahb_if     vif;
        mailbox #(ahb_txn) mon2scb;
        int unsigned       err_cnt = 0;

        function new(virtual ahb_if vif, mailbox #(ahb_txn) mon2scb);
            this.vif     = vif;
            this.mon2scb = mon2scb;
        endfunction

        function void apb_err(string msg);
            err_cnt++;
            $display("[APB_MON] ERROR @%0t: %s", $time, msg);
        endfunction

        task run();
            ahb_txn    t;
            bit        prev_psel   = 0;
            bit        prev_write  = 0;
            bit [31:0] prev_addr   = '0;

            forever begin
                @(posedge vif.HCLK);

                if (vif.HRESETn !== 1'b1) begin
                    prev_psel = 0;
                    continue;
                end

                // ---- protocol checks ----
                if (vif.PENABLE === 1'b1 && vif.PSEL !== 1'b1)
                    apb_err("PENABLE high without PSEL");

                if (vif.PSEL === 1'b1 && !prev_psel && vif.PENABLE === 1'b1)
                    apb_err("PENABLE high in the first PSEL cycle (no SETUP phase)");

                if (vif.PENABLE === 1'b1 && prev_psel &&
                    (vif.PADDR !== prev_addr || vif.PWRITE !== prev_write))
                    apb_err("PADDR/PWRITE changed between SETUP and ENABLE");

                // ---- capture a completed APB transfer ----
                if (vif.PSEL === 1'b1 && vif.PENABLE === 1'b1
                                             && vif.PREADY === 1'b1) begin
                    t       = new();
                    t.addr  = vif.PADDR;
                    t.write = vif.PWRITE;
                    t.wdata = vif.PWDATA;
                    t.rdata = vif.PRDATA;
                    mon2scb.put(t);
                end

                prev_psel  = (vif.PSEL === 1'b1);
                prev_addr  = vif.PADDR;
                prev_write = vif.PWRITE;
            end
        endtask
    endclass


    //-------------------------------------------------------------------------
    // Scoreboard: pairs each AHB transfer with its APB transfer and compares.
    // Keeps a reference memory so read data is checked against what was written.
    //-------------------------------------------------------------------------
    class ahb_scoreboard;
        mailbox #(ahb_txn) ahb_mbx;
        mailbox #(ahb_txn) apb_mbx;
        bit [31:0]         ref_mem [256];
        int unsigned       checked  = 0;
        int unsigned       pass_cnt = 0;
        int unsigned       fail_cnt = 0;

        function new(mailbox #(ahb_txn) ahb_mbx, mailbox #(ahb_txn) apb_mbx);
            this.ahb_mbx = ahb_mbx;
            this.apb_mbx = apb_mbx;
            foreach (ref_mem[i]) ref_mem[i] = 32'h0;
        endfunction

        task run();
            ahb_txn    a, p;
            bit        ok;
            bit [7:0]  idx;
            bit [31:0] exp;

            forever begin
                ahb_mbx.get(a);
                apb_mbx.get(p);
                ok  = 1;
                idx = a.addr[9:2];

                if (a.addr !== p.addr) begin
                    ok = 0;
                    $display("[SCB] ERROR addr  : AHB=%h APB=%h", a.addr, p.addr);
                end
                if (a.write !== p.write) begin
                    ok = 0;
                    $display("[SCB] ERROR dir   : AHB write=%b APB write=%b", a.write, p.write);
                end

                if (a.write) begin
                    if (a.wdata !== p.wdata) begin
                        ok = 0;
                        $display("[SCB] ERROR wdata : AHB=%h APB=%h", a.wdata, p.wdata);
                    end
                    ref_mem[idx] = a.wdata;
                end else begin
                    exp = ref_mem[idx];
                    if (a.rdata !== exp) begin
                        ok = 0;
                        $display("[SCB] ERROR HRDATA: exp=%h got=%h", exp, a.rdata);
                    end
                    if (p.rdata !== exp) begin
                        ok = 0;
                        $display("[SCB] ERROR PRDATA: exp=%h got=%h", exp, p.rdata);
                    end
                end

                checked++;
                if (ok) pass_cnt++; else fail_cnt++;
                $display("[SCB] #%0d %s addr=%h data=%h : %s",
                         checked, a.write ? "WR" : "RD", a.addr,
                         a.write ? a.wdata : a.rdata, ok ? "PASS" : "FAIL");
            end
        endtask
    endclass


    //-------------------------------------------------------------------------
    // Environment: builds all components, connects mailboxes, runs everything
    //-------------------------------------------------------------------------
    class ahb_env;
        virtual ahb_if     vif;
        ahb_generator      gen;
        ahb_driver         drv;
        ahb_monitor        ahb_mon;
        apb_monitor        apb_mon;
        ahb_scoreboard     scb;
        mailbox #(ahb_txn) gen2drv;
        mailbox #(ahb_txn) ahb_mon2scb;
        mailbox #(ahb_txn) apb_mon2scb;

        function new(virtual ahb_if vif, int unsigned num_txns);
            this.vif    = vif;
            gen2drv     = new();
            ahb_mon2scb = new();
            apb_mon2scb = new();
            gen     = new(gen2drv);
            gen.num_txns = num_txns;
            drv     = new(vif, gen2drv);
            ahb_mon = new(vif, ahb_mon2scb);
            apb_mon = new(vif, apb_mon2scb);
            scb     = new(ahb_mon2scb, apb_mon2scb);
        endfunction

        task run();
            fork
                gen.run();
                drv.run();
                ahb_mon.run();
                apb_mon.run();
                scb.run();
            join_none

            while (drv.count != gen.num_txns) @(posedge vif.HCLK);   // driver has finished everything
            repeat (20) @(posedge vif.HCLK);    // let monitors and scoreboard drain
            report();
        endtask

        function void report();
            int unsigned errs;
            errs = scb.fail_cnt + ahb_mon.err_cnt + apb_mon.err_cnt;

            $display("--------------------------------------------------");
            $display(" Transfers generated      : %0d", gen.num_txns);
            $display(" Expected to be accepted  : %0d (ignored IDLE: %0d)", gen.valid_cnt, gen.ign_cnt);
            $display(" Checked by scoreboard    : %0d  (pass=%0d fail=%0d)",
                     scb.checked, scb.pass_cnt, scb.fail_cnt);
            $display(" AHB monitor errors       : %0d", ahb_mon.err_cnt);
            $display(" APB monitor errors       : %0d", apb_mon.err_cnt);

            if (scb.checked != gen.valid_cnt) begin
                errs++;
                $display(" ERROR: checked count (%0d) != accepted transfers expected (%0d)",
                         scb.checked, gen.valid_cnt);
            end
            if (ahb_mon2scb.num() != 0 || apb_mon2scb.num() != 0) begin
                errs++;
                $display(" ERROR: unmatched transfers left (AHB=%0d, APB=%0d)",
                         ahb_mon2scb.num(), apb_mon2scb.num());
            end

            if (errs == 0) $display(" RESULT: TEST PASSED");
            else           $display(" RESULT: TEST FAILED (%0d problems)", errs);
            $display("--------------------------------------------------");
        endfunction
    endclass


    //-------------------------------------------------------------------------
    // Test: top of the class hierarchy. Directed reset check, then random run.
    //-------------------------------------------------------------------------
    class ahb_test;
        virtual ahb_if vif;
        ahb_env        env;

        function new(virtual ahb_if vif, int unsigned num_txns = 200);
            this.vif = vif;
            env      = new(vif, num_txns);
        endfunction

        task run();
            while (vif.HRESETn !== 1'b1) @(posedge vif.HCLK);
            repeat (2) @(posedge vif.HCLK);

            // Reset values (same as Test 1 of the old testbench)
            if (vif.HREADYOUT === 1'b1 && vif.PSEL === 1'b0 && vif.PENABLE === 1'b0)
                $display("[TEST] PASS: reset values (HREADYOUT=1, PSEL=0, PENABLE=0)");
            else
                $display("[TEST] FAIL: reset values HREADYOUT=%b PSEL=%b PENABLE=%b",
                         vif.HREADYOUT, vif.PSEL, vif.PENABLE);

            env.run();
        endtask
    endclass

endpackage


//=============================================================================
// 4. TOP MODULE  (clock, reset, DUT, APB slave, start the test)
//=============================================================================
module tb_top;
    import ahb_tb_pkg::*;

    logic HCLK = 1'b0;
    always #5 HCLK = ~HCLK;                       // 100 MHz

    ahb_if intf (HCLK);

    ahb2apb_bridge dut (
        .HCLK      (HCLK),
        .HRESETn   (intf.HRESETn),
        .HSEL      (intf.HSEL),
        .HADDR     (intf.HADDR),
        .HTRANS    (intf.HTRANS),
        .HWRITE    (intf.HWRITE),
        .HWDATA    (intf.HWDATA),
        .HREADYIN  (intf.HREADYIN),
        .HRDATA    (intf.HRDATA),
        .HREADYOUT (intf.HREADYOUT),
        .HRESP     (intf.HRESP),
        .PADDR     (intf.PADDR),
        .PSEL      (intf.PSEL),
        .PENABLE   (intf.PENABLE),
        .PWRITE    (intf.PWRITE),
        .PWDATA    (intf.PWDATA),
        .PRDATA    (intf.PRDATA),
        .PREADY    (intf.PREADY)
    );

    apb_slave_model slv (
        .HCLK        (HCLK),
        .PSEL        (intf.PSEL),
        .PENABLE     (intf.PENABLE),
        .PWRITE      (intf.PWRITE),
        .PADDR       (intf.PADDR),
        .PWDATA      (intf.PWDATA),
        .wait_states (intf.apb_wait_states),
        .PRDATA      (intf.PRDATA),
        .PREADY      (intf.PREADY)
    );

    // reset: low for 3 clocks
    initial begin
        intf.HRESETn = 1'b0;
        repeat (3) @(posedge HCLK);
        intf.HRESETn <= 1'b1;
    end

    // run the test
    ahb_test test;
    initial begin
        test = new(intf, 200);        // 200 random transactions
        test.run();
        $finish;
    end

    // timeout guard
    initial begin
        #1000000;
        $display("TIMEOUT");
        $finish;
    end
endmodule
