#include "base_testbench.h"

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

class PerfCountsTestBench : public BaseTestbench
{
protected:
    std::unique_ptr<VerilatedContext> ctx;

    // each test gets its own context, so Verilator 5 doesn't abort on the second test
    void SetUp() override {
        ctx = std::make_unique<VerilatedContext>();
        top = std::make_unique<Vdut>(ctx.get());
        tfp = std::make_unique<VerilatedVcdC>();
        ctx->traceEverOn(true);
        top->trace(tfp.get(), 99);
        tfp->open("waveform.vcd");
        initializeInputs();
    }

    void TearDown() override {
        BaseTestbench::TearDown();
        tfp.reset();   // free the model before its context
        top.reset();
    }

    // every input starts at 0
    void initializeInputs() override {
        top->clk = 0;
        top->rst = 0;
        top->RegWriteE = 0;
        top->MemWriteE = 0;
        top->BranchE = 0;
        top->JumpE = 0;
        top->PCSrcE = 0;
        top->Flush = 0;
        top->Stall = 0;
        top->Freeze = 0;
        top->MemWriteM = 0;
        top->ResultSrcM = 0;
        top->MemStall = 0;
        top->L2Miss = 0;
    }

    // one clock cycle
    void tick() {
        top->clk = 0;
        top->eval();
        tfp->dump(ticks++);

        top->clk = 1;
        top->eval();
        tfp->dump(ticks++);
    }

    void reset() {
        top->rst = 1;
        tick();
        top->rst = 0;
        top->eval();
    }
};

// basics
// every counter starts from 0 after reset
TEST_F(PerfCountsTestBench, ResetClearsCounters)
{
    reset();

    EXPECT_EQ(top->cycles, 0);
    EXPECT_EQ(top->instret, 0);
    EXPECT_EQ(top->cache_misses, 0);
    EXPECT_EQ(top->l2_misses, 0);
}

// cycles goes up every clock even when nothing is happening
TEST_F(PerfCountsTestBench, CyclesCountEveryClock)
{   
    reset();

    for(int i = 0; i < 5; i++){
        tick();
    }

    EXPECT_EQ(top->cycles, 5);
    EXPECT_EQ(top->instret, 0);
}

// instructions and branches
// all control signals 0 must not count as an instruction
TEST_F(PerfCountsTestBench, AllZeroNotCounted)
{   
    reset();
    tick();

    top->RegWriteE = 1;
    tick();

    EXPECT_EQ(top->instret, 1);
}

// a store has RegWrite = 0 but is still an instruction
TEST_F(PerfCountsTestBench, StoreCounted)
{   
    reset();

    top->MemWriteE = 1;
    tick();

    EXPECT_EQ(top->instret, 1);
}

// the main design rule - an instruction held during a freeze counts once
TEST_F(PerfCountsTestBench, FrozenInstructionCountedOnce)
{   
    reset();

    top->RegWriteE = 1;
    top->Freeze = 1;
    top->MemStall = 1;

    tick();
    tick();
    tick();

    top->Freeze = 0;
    top->MemStall = 0;
    tick();
    
    EXPECT_EQ(top->instret, 1);
    EXPECT_EQ(top->freeze_cycles, 3);
}

// a taken branch counts as a branch as taken, and as a flush
TEST_F(PerfCountsTestBench, TakenBranch)
{   
    reset();

    top->BranchE = 1;
    top->PCSrcE = 1;
    top->Flush = 1;
    tick();

    EXPECT_EQ(top->branches, 1);
    EXPECT_EQ(top->taken, 1);
    EXPECT_EQ(top->flushes, 1);
}

// a not-taken branch is a branch but costs nothing 
TEST_F(PerfCountsTestBench, NotTakenBranch)
{   
    reset();

    top->BranchE = 1;
    tick();

    EXPECT_EQ(top->flushes, 0);
    EXPECT_EQ(top->taken, 0);
    EXPECT_EQ(top->branches, 1);
}

// a flush during a freeze is counted once, when the pipeline moves
TEST_F(PerfCountsTestBench, FlushDuringFreezeCountedOnce)
{   
    reset();

    top->Flush = 1;
    top->Freeze = 1;
    tick();
    tick();

    top->Freeze = 0;
    tick();

    EXPECT_EQ(top->flushes, 1);
}

// one load-use stall holds the next instruction back for one cycle, so loaduse_stalls goes up by exactly 1
TEST_F(PerfCountsTestBench, LoadUseStall)
{
    reset(); 

    top->Stall = 1;
    tick();

    top->Stall = 0;
    tick();

    EXPECT_EQ(top->load_use_stalls, 1);
}

// memory
// a load that hits finishes straight away
TEST_F(PerfCountsTestBench, LoadHit)
{   
    reset();

    top->ResultSrcM = 1;
    tick();

    EXPECT_EQ(top->mem_accesses, 1);
    EXPECT_EQ(top->cache_misses, 0);
}

// one miss that lasts several cycles is 1 access and 1 miss, N freeze cycles
TEST_F(PerfCountsTestBench, LoadMissCountedOnce)
{
    reset();

    top->ResultSrcM = 1;   
    top->MemStall = 1;    
    top->Freeze = 1;            
    tick();
    tick();
    tick();

    top->MemStall = 0;        
    top->Freeze = 0;
    tick();

    EXPECT_EQ(top->mem_accesses, 1);
    EXPECT_EQ(top->cache_misses, 1);
    EXPECT_EQ(top->freeze_cycles, 3);
}

// two misses in a row are 2 misses 
TEST_F(PerfCountsTestBench, BackToBackMisses)
{
    reset();

    top->ResultSrcM = 1;        

    top->MemStall = 1;          
    tick();
    tick();

    top->MemStall = 0;          
    tick();

    top->MemStall = 1;          
    tick();
    tick();

    top->MemStall = 0;         
    tick();

    EXPECT_EQ(top->cache_misses, 2);
}

// each one-cycle L2Miss pulse is one L2 miss
TEST_F(PerfCountsTestBench, L2MissPulses)
{
    reset();

    top->L2Miss = 1;    
    tick();

    top->L2Miss = 0;
    tick();

    top->L2Miss = 1;   
    tick();

    top->L2Miss = 0;
    tick();

    EXPECT_EQ(top->l2_misses, 2);
}

int main(int argc, char **argv)
{
    top = new Vdut;
    tfp = new VerilatedVcdC;

    Verilated::traceEverOn(true);
    top->trace(tfp, 99);
    tfp->open("waveform.vcd");

    testing::InitGoogleTest(&argc, argv);
    auto res = RUN_ALL_TESTS();

    top->final();
    tfp->close();

    delete top;
    delete tfp;

    return res;
}
