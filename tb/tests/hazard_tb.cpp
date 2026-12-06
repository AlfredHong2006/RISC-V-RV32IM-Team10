#include "base_testbench.h"

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

// inheritance
class HazardTestBench : public BaseTestbench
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

    // replace parent function otherwise abstraction
    void initializeInputs() override {
        top->Rs1D = 0;
        top->Rs2D = 0;
        top->Rs1E = 0;
        top->Rs2E = 0;
        top->RdE = 0;
        top->RdM = 0;
        top->RdW = 0;
        top->RegWriteM = 0;
        top->RegWriteW = 0;
        top->ResultSrcE = 0;
        top->PCSrcE = 0;
        top->MemStall = 0;
    }
};

// basics
// with nothing going on, nothing is forwarded, stalled, flushed or frozen
TEST_F(HazardTestBench, NoHazard)
{
    top->eval();

    EXPECT_EQ(top->ForwardAE, 0);
    EXPECT_EQ(top->ForwardBE, 0);
    EXPECT_EQ(top->Stall, 0);
    EXPECT_EQ(top->Flush, 0);
    EXPECT_EQ(top->Freeze, 0);
}

// forwarding
// Rs1E matches the instr in Memory that writes a register; forward from memory (2'b10)
TEST_F(HazardTestBench, ForwardAFromMemory)
{   
    top->Rs1E = 5;
    top->RdM = 5;
    top->RegWriteM = 1;
    top->eval();

    EXPECT_EQ(top->ForwardAE, 2);
    EXPECT_EQ(top->ForwardBE, 0);
}

// Rs1E matches the instr in Writeback that writes a registe - forward from writeback (2'b01)
TEST_F(HazardTestBench, ForwardAFromWriteback)
{
    top->Rs1E = 5;
    top->RdW = 5;
    top->RegWriteW = 1;
    top->eval();

    EXPECT_EQ(top->ForwardAE, 1);
    EXPECT_EQ(top->ForwardBE, 0);
}

// same register in memory and writeback so memory is newer and wins
TEST_F(HazardTestBench, MemoryBeatsWriteback)
{
    top->Rs1E = 5;
    top->RegWriteW = 1;
    top->RdM = 5;
    top->RdW = 5;
    top->RegWriteM = 1;
    top->eval();

    EXPECT_EQ(top->ForwardAE, 2);
    EXPECT_EQ(top->ForwardBE, 0);
}

// the B side works the same way using Rs2E and ForwardBE (just combined them)
TEST_F(HazardTestBench, ForwardBFromMemoryAndWriteback)
{
    top->Rs2E = 4;
    top->RdM = 4;
    top->RegWriteM = 1;
    top->eval();

    EXPECT_EQ(top->ForwardBE, 2);
    EXPECT_EQ(top->ForwardAE, 0);

    top->RegWriteM = 0;
    top->RdW = 4;
    top->RegWriteW = 1;
    top->eval();

    EXPECT_EQ(top->ForwardBE, 1);
    EXPECT_EQ(top->ForwardAE, 0);
}

// x0 has to always be 0 so it should never be forwarded, even if an instr tries to write it
TEST_F(HazardTestBench, NeverForwardX0)
{
    top->Rs1E = 0;
    top->Rs2E = 0;
    top->RdM = 0;
    top->RegWriteM = 1;
    top->RdW = 0;
    top->RegWriteW = 1;
    top->eval();

    EXPECT_EQ(top->ForwardAE, 0);
    EXPECT_EQ(top->ForwardBE, 0);
}

// a matching register is only forwarded if that instr actually writes a register
TEST_F(HazardTestBench, NoForwardWithoutRegWrite)
{   
    top->Rs1E = 5;
    top->RdM = 5;
    top->RegWriteM = 0;
    top->RdW = 5;
    top->RegWriteW = 0;
    top->eval();

    EXPECT_EQ(top->ForwardAE, 0);
    EXPECT_EQ(top->ForwardBE, 0);
}

// load-use stalls
// a load in execute whose result decode needs (on Rs1 or Rs2) must stall the pipeline
TEST_F(HazardTestBench, LoadUseStalls)
{
    top->ResultSrcE = 1;
    top->RdE = 6;

    // the next instr reads x6
    top->Rs1D = 6;
    top->eval();

    EXPECT_EQ(top->Stall, 1);

    // reads x6 as its second source instead
    top->Rs1D = 0;
    top->Rs2D = 6;
    top->eval();

    EXPECT_EQ(top->Stall, 1);
}

// a non-load in execute doesn't needs a stall, forwarding covers it
TEST_F(HazardTestBench, NoStallIfNotLoad)
{
    top->ResultSrcE = 0;
    top->RdE = 7;
    top->Rs1D = 7;
    top->eval();

    EXPECT_EQ(top->Stall, 0);
}

// a load into x0 can't cause a stall
TEST_F(HazardTestBench, NoStallForLoadIntoX0)
{   
    top->RdE = 0;
    top->ResultSrcE = 1;
    top->Rs1D = 0; 
    top->eval();

    EXPECT_EQ(top->Stall, 0); 
}

// control hazards and cache stalls
// a taken branch or jump in execute flushes the wrong-path instr
TEST_F(HazardTestBench, BranchTakenFlushes)
{
    top->PCSrcE = 1;
    top->eval();

    EXPECT_EQ(top->Flush, 1);
    EXPECT_EQ(top->Stall, 0);
}

// a cache miss freezes the whole pipeline
TEST_F(HazardTestBench, MemStallFreezes)
{
    top->MemStall = 1;
    top->eval();
    
    EXPECT_EQ(top->Freeze, 1);

    top->MemStall = 0;
    top->eval();

    EXPECT_EQ(top->Freeze, 0);
}

// initialisations
int main(int argc, char **argv) {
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
