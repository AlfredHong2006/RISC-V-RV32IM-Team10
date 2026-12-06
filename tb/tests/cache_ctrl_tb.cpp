#include "base_testbench.h"

// every logical block is separated by a line so it makes sense to me for readability

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

// inheritance
class CacheCtrlTestBench : public BaseTestbench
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
        top->clk = 0;
        top->rst = 0;
        top->A = 0;
        top->Req = 0;
        top->WE = 0;
        top->WD = 0;
        top->L2RD = 0;
        top->L2Ready = 0;
    }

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
TEST_F(CacheCtrlTestBench, NoRequestNoStall)
{
    reset();            

    top->Req = 0;       
    top->eval();        

    EXPECT_EQ(top->MemStall, 0);   
    EXPECT_EQ(top->L2Req, 0);      
    EXPECT_EQ(top->L2WE, 0);      
}
  
// loads
// once L2 answers, the stalled load finishes and returns L2's word straight away 
TEST_F(CacheCtrlTestBench, LoadMissCompletesWhenL2Ready)
{
    reset();
    
    top->Req = 1;
    top->WE = 0;
    top->A = 0x10000;
    top->L2Ready = 0;
    top->eval();
    
    EXPECT_EQ(top->MemStall, 1);
    EXPECT_EQ(top->L2Req, 1);
    EXPECT_EQ(top->L2A, 0x10000);

    top->L2RD = 0x0000001;
    top->L2Ready = 1;
    top->eval();

    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->Ready, 1);
    EXPECT_EQ(top->RD, 0x0000001);
}

// after a miss is filled, loading the same address again hits and returns the stored word without asking L2
TEST_F(CacheCtrlTestBench, LoadMissThenHit)
{   
    reset();

    top->Req = 1;
    top->WE = 0;
    top->A = 0x10000;
    top->L2Ready = 0;
    top->eval();

    EXPECT_EQ(top->MemStall, 1);
    EXPECT_EQ(top->L2Req, 1);
    EXPECT_EQ(top->L2A, 0x10000);

    top->L2RD = 0x12345678;
    top->L2Ready = 1;
    top->eval();
    tick(); 

    top->L2Ready = 0;
    top->L2RD = 0x11110000;
    top->eval();

    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->L2Req, 0);
    EXPECT_EQ(top->RD, 0x12345678);
}

// loads never write to L2; L2WE stays 0 on a miss, after L2 answers, and on a hit.
TEST_F(CacheCtrlTestBench, LoadNoWriteL2)
{
    reset();

    top->WE = 0;
    top->Req = 1;
    top->A = 0x10000;
    top->L2Ready = 0;
    top->eval();

    EXPECT_EQ(top->MemStall, 1);
    EXPECT_EQ(top->L2WE, 0);

    top->L2RD = 0x12345678;
    top->L2Ready = 1;
    top->eval();

    EXPECT_EQ(top->L2WE, 0);
    tick();

    top->L2Ready = 0;
    top->L2RD = 0x11111111;
    top->eval();

    EXPECT_EQ(top->RD, 0x12345678);
    EXPECT_EQ(top->L2WE, 0);
}


// stores
// a store to an address not in the cache stalls and this also makes sure only writes to L2 once L2 is ready
TEST_F(CacheCtrlTestBench, StoreMissStallsUntilL2Ready)
{   
    reset();

    top->Req = 1;
    top->WE = 1;
    top->A = 0x10000;
    top->WD = 0x12345678;
    top->L2Ready = 0;
    top->eval();

    EXPECT_EQ(top->L2Req, 1);
    EXPECT_EQ(top->MemStall, 1);
    EXPECT_EQ(top->L2WE, 0);

    top->L2Ready = 1;
    top->eval();

    EXPECT_EQ(top->L2WD, 0x12345678);
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->L2WE, 1);
}

// a store miss also puts the word into the cache so a later load of it hits with the right stored value
TEST_F(CacheCtrlTestBench, StoreMissThenLoadHit)
{
    reset();

    // we store miss to 0x10000
    top->Req = 1;
    top->WE = 1;
    top->A = 0x10000;
    top->WD = 0x22222222;
    top->L2Ready = 0;
    top->eval();

    EXPECT_EQ(top->MemStall, 1);          

    
    top->L2RD = 0x12345678;
    top->L2Ready = 1;
    top->eval();
    tick();

    
    top->WE = 0;
    top->L2Ready = 0;
    top->L2RD = 0x11111111;               
    top->eval();

    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->L2Req, 0);
    EXPECT_EQ(top->RD, 0x22222222);
}

// a store to a cached address replaces the old word so the next load returns the new value
TEST_F(CacheCtrlTestBench, StoreHitUpdatesData)
{
    reset();

    top->WE = 1;
    top->Req = 1;
    top->WD = 0x12345678;
    top->A = 0x10000;
    top->L2Ready = 0;
    top->eval();

    top->L2RD = 0x22222222;
    top->L2Ready = 1;
    top->eval();

    tick();

    top->L2Ready = 0;
    top->eval();

    top->WD = 0x33333333;
    top->L2RD = 0x11111111; 
    top->eval();

    EXPECT_EQ(top->MemStall, 0); 
    tick();           

    top->WE = 0;
    top->eval();

    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->RD, 0x33333333);

}

// write-through; a store hit also sends the address and data to L2 in the same cycle
TEST_F(CacheCtrlTestBench, StoreHitWritesThroughToL2)
{
    reset();

    top->Req = 1;
    top->WE = 0;
    top->A = 0x10000;
    top->L2Ready = 0;
    top->eval();

    top->L2RD = 0x12345678;
    top->L2Ready = 1;
    top->eval();
    tick();

    top->L2Ready = 0;
    top->WE = 1;
    top->WD = 0x22222222;
    top->eval();

    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->L2WE, 1);
    EXPECT_EQ(top->L2A, 0x10000);
    EXPECT_EQ(top->L2WD, 0x22222222);
}

// testing sets, tags, ways etc - memory structure
// two addresses in the same set with different tags must not match each other
TEST_F(CacheCtrlTestBench, SameSetDifferentTagMisses)
{
    reset();

    top->Req = 1;
    top->WE = 0;
    top->A = 0x10000;
    top->L2Ready = 0;
    top->eval();

    top->L2RD = 0x12345678;
    top->L2Ready = 1;
    top->eval();
    tick();

    top->L2Ready = 0;
    top->A = 0x10800;
    top->eval();

    EXPECT_EQ(top->MemStall, 1);
    EXPECT_EQ(top->L2Req, 1);
    EXPECT_EQ(top->L2A, 0x10800);
}

// a set holds two way - two addresses in the same set can both be cached and each returns its own word
TEST_F(CacheCtrlTestBench, SameSetTwoWaysBothHit)
{
    reset();

    top->Req = 1;
    top->WE = 0;
    top->A = 0x10000;
    top->L2Ready = 0;
    top->eval();
    top->L2RD = 0x12345678;
    top->L2Ready = 1;
    top->eval();
    tick();

    top->A = 0x10800;
    top->L2Ready = 0;
    top->eval();
    top->L2RD = 0x22222222;
    top->L2Ready = 1;
    top->eval();
    tick();

    top->L2Ready = 0;
    top->L2RD = 0x11111111;

    top->A = 0x10000;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->RD, 0x12345678);

    top->A = 0x10800;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->RD, 0x22222222);
}

// with both ways full, a third address replaces the way that was used longest ago
TEST_F(CacheCtrlTestBench, ThirdTagEvictsLeastRecentlyUsed)
{
    reset();

    top->WE = 0;
    top->Req = 1;
    top->A = 0x10000;
    top->L2Ready = 0;
    top->eval();
    top->L2RD = 0x12345678;
    top->L2Ready = 1;
    top->eval();
    tick();

    top->A = 0x10800;
    top->L2Ready = 0;
    top->eval();
    top->L2RD = 0x22222222;
    top->L2Ready = 1;
    top->eval();
    tick();

    top->A = 0x11000;
    top->L2Ready = 0;
    top->eval();
    top->L2RD = 0x33333333;
    top->L2Ready = 1;
    top->eval();
    tick();

    top->L2Ready = 0;
    top->L2RD = 0x11111111;
    top->A = 0x10800;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->RD, 0x22222222);

    top->A = 0x11000;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->RD, 0x33333333);

    top->A = 0x10000;
    top->eval();
    EXPECT_EQ(top->MemStall, 1);
}

// a hit counts as a use; touching A makes B the least recently used that means that B is the one replaced
TEST_F(CacheCtrlTestBench, HitUpdatesLeastRecentlyUsed)
{
    reset();

    top->Req = 1;
    top->WE = 0;
    top->A = 0x10000;
    top->L2Ready = 0;
    top->eval();
    top->L2RD = 0x12345678;
    top->L2Ready = 1;
    top->eval();
    tick();

    top->A = 0x10800;
    top->L2Ready = 0;
    top->eval();
    top->L2RD = 0x22222222;
    top->L2Ready = 1;
    top->eval();
    tick();

    top->A = 0x10000;
    top->L2Ready = 0;
    top->eval();
    tick();

    top->A = 0x11000;
    top->eval();
    top->L2RD = 0x33333333;
    top->L2Ready = 1;
    top->eval();
    tick();

    top->L2Ready = 0;
    top->L2RD = 0x11111111;

    top->A = 0x10000;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->RD, 0x12345678);

    top->A = 0x11000;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->RD, 0x33333333);

    top->A = 0x10800;
    top->eval();
    EXPECT_EQ(top->MemStall, 1);
}

// initialisatons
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