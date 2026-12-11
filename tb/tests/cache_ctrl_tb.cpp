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

    // gives L2's four words in a block one tick at a time
    void fillBlock(uint32_t base, uint32_t w0, uint32_t w1, uint32_t w2, uint32_t w3) {
        uint32_t words[4] = {w0, w1, w2, w3};

        for (int i = 0; i < 4; i++) {
            top->L2RD = words[i];
            top->L2Ready = 1;
            top->eval();

            EXPECT_EQ(top->MemStall, 1);
            EXPECT_EQ(top->L2Req, 1);
            EXPECT_EQ(top->L2WE, 0);
            EXPECT_EQ(top->L2A, base + 4 * i);
            tick();
        }
        top->L2Ready = 0;
        top->L2RD = 0x11111111;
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

// no request means no write to L2, even if WE is left high
TEST_F(CacheCtrlTestBench, NoRequestNoWrite)
{
    reset();

    top->Req = 0;
    top->WE = 1;
    top->A = 0x10000;
    top->eval();

    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->L2WE, 0);
}
  
// loads
// a miss stalls and asks L2 for the start of the block first
TEST_F(CacheCtrlTestBench, LoadMissBlockStart)
{
    reset();
    
    top->Req = 1;
    top->WE = 0;
    top->A = 0x10004;
    top->L2Ready = 0;
    top->eval();
    
    EXPECT_EQ(top->MemStall, 1);
    EXPECT_EQ(top->L2Req, 1);
    EXPECT_EQ(top->L2A, 0x10000);

    // one word from L2 is not enough, load is still waiting for the rest of the block
    top->L2RD = 0x00000001;
    top->L2Ready = 1;
    top->eval();

    EXPECT_EQ(top->MemStall, 1);
    EXPECT_EQ(top->Ready, 0);
}

// the load only finishes once all four words are in; then it returns the word that was asked for
TEST_F(CacheCtrlTestBench, LoadMissCompletesAfterWholeBlock)
{
    reset();

    top->Req = 1;
    top->WE = 0;
    top->A = 0x10004;
    top->L2Ready = 0;
    top->eval();

    fillBlock(0x10000, 0x00000001, 0x00000002, 0x00000003, 0x00000004);

    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->L2Req, 0);
    EXPECT_EQ(top->RD, 0x00000002);
}

// after a block is filled, every word in it hits without asking L2, and the next block does not
TEST_F(CacheCtrlTestBench, LoadMissThenNeighbourWordsHit)
{   
    reset();

    top->Req = 1;
    top->WE = 0;
    top->A = 0x10000;
    top->L2Ready = 0;
    top->eval();

    fillBlock(0x10000, 0x00000001, 0x00000002, 0x00000003, 0x00000004);
    tick();

    top->A = 0x10000;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->L2Req, 0);
    EXPECT_EQ(top->RD, 0x00000001);

    top->A = 0x10004;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->L2Req, 0);
    EXPECT_EQ(top->RD, 0x00000002);

    top->A = 0x10008;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->L2Req, 0);
    EXPECT_EQ(top->RD, 0x00000003);

    top->A = 0x1000C;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->L2Req, 0);
    EXPECT_EQ(top->RD, 0x00000004);

    // 0x10010 is the next block, so it is a miss
    top->A = 0x10010;
    top->eval();
    EXPECT_EQ(top->MemStall, 1);
    EXPECT_EQ(top->L2Req, 1);
    EXPECT_EQ(top->L2A, 0x10010);
}

// loads never write to L2; L2WE stays 0 on a miss, while the block arrives, and on a hit.
TEST_F(CacheCtrlTestBench, LoadNoWriteL2)
{
    reset();

    top->WE = 0;
    top->Req = 1;
    top->A = 0x10008;
    top->L2Ready = 0;
    top->eval();

    EXPECT_EQ(top->MemStall, 1);
    EXPECT_EQ(top->L2WE, 0);

    fillBlock(0x10000, 0x00000001, 0x00000002, 0x00000003, 0x00000004);

    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->L2WE, 0);
    tick();

    EXPECT_EQ(top->RD, 0x00000003);
    EXPECT_EQ(top->L2WE, 0);
}


// stores
// a store to an address not in the cache stalls and fetches the block first
// this also makes sure it only writes to L2 once the block is in
TEST_F(CacheCtrlTestBench, StoreMissStallsUntilBlockFilled)
{   
    reset();

    top->Req = 1;
    top->WE = 1;
    top->A = 0x10008;
    top->WD = 0x12345678;
    top->L2Ready = 0;
    top->eval();

    EXPECT_EQ(top->L2Req, 1);
    EXPECT_EQ(top->MemStall, 1);
    EXPECT_EQ(top->L2WE, 0);

    fillBlock(0x10000, 0x00000001, 0x00000002, 0x00000003, 0x00000004);


    EXPECT_EQ(top->L2A, 0x10008);
    EXPECT_EQ(top->L2WD, 0x12345678);
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->L2WE, 1);
}

// a store miss also puts the word into the cache so a later load of it hits with the right stored value
// the other words of the block keep what L2 gave
TEST_F(CacheCtrlTestBench, StoreMissThenLoadHit)
{
    reset();

    // we store miss to 0x10008
    top->Req = 1;
    top->WE = 1;
    top->A = 0x10008;
    top->WD = 0x22222222;
    top->L2Ready = 0;
    top->eval();

    EXPECT_EQ(top->MemStall, 1);    
    
    fillBlock(0x10000, 0x00000001, 0x00000002, 0x00000003, 0x00000004);
    tick();

    top->WE = 0;

    top->A = 0x10000;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->L2Req, 0);
    EXPECT_EQ(top->RD, 0x00000001);

    top->A = 0x10004;
    top->eval();
    EXPECT_EQ(top->RD, 0x00000002);

    top->A = 0x10008;
    top->eval();
    EXPECT_EQ(top->RD, 0x22222222);

    top->A = 0x1000C;
    top->eval();
    EXPECT_EQ(top->RD, 0x00000004);
}

// a store to a cached address replaces only that word so the next load returns the new value with unchanged neighbours
TEST_F(CacheCtrlTestBench, StoreHitUpdatesData)
{
    reset();

    top->WE = 0;
    top->Req = 1;
    top->A = 0x10000;
    top->L2Ready = 0;
    top->eval();

    fillBlock(0x10000, 0x00000001, 0x00000002, 0x00000003, 0x00000004);
    tick();

    top->WE = 1;
    top->A = 0x1000C;
    top->WD = 0x33333333;
    top->eval();

    EXPECT_EQ(top->MemStall, 0);
    tick();

    top->WE = 0;

    top->A = 0x1000C;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->RD, 0x33333333);

    top->A = 0x10000;
    top->eval();
    EXPECT_EQ(top->RD, 0x00000001);

    top->A = 0x10008;
    top->eval();
    EXPECT_EQ(top->RD, 0x00000003);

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

    fillBlock(0x10000, 0x00000001, 0x00000002, 0x00000003, 0x00000004);
    tick();

    top->WE = 1;
    top->A = 0x10004;
    top->WD = 0x22222222;
    top->eval();

    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->L2WE, 1);
    EXPECT_EQ(top->L2A, 0x10004);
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

    fillBlock(0x10000, 0x00000001, 0x00000002, 0x00000003, 0x00000004);
    tick();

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
    fillBlock(0x10000, 0x00000001, 0x00000002, 0x00000003, 0x00000004);
    tick();

    top->A = 0x10800;
    top->eval();
    fillBlock(0x10800, 0x00000005, 0x00000006, 0x00000007, 0x00000008);
    tick();

    top->A = 0x10000;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->RD, 0x00000001);

    top->A = 0x10800;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->RD, 0x00000005);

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
    fillBlock(0x10000, 0x00000001, 0x00000002, 0x00000003, 0x00000004);
    tick();

    top->A = 0x10800;
    top->eval();
    fillBlock(0x10800, 0x00000005, 0x00000006, 0x00000007, 0x00000008);
    tick();

    top->A = 0x11000;
    top->eval();
    fillBlock(0x11000, 0x00000009, 0x0000000A, 0x0000000B, 0x0000000C);
    tick();

    top->A = 0x10800;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->RD, 0x00000005);

    top->A = 0x11000;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->RD, 0x00000009);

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
    fillBlock(0x10000, 0x00000001, 0x00000002, 0x00000003, 0x00000004);
    tick();

    top->A = 0x10800;
    top->eval();
    fillBlock(0x10800, 0x00000005, 0x00000006, 0x00000007, 0x00000008);
    tick();

    top->A = 0x10000;
    top->eval();
    tick();

    top->A = 0x11000;
    top->eval();
    fillBlock(0x11000, 0x00000009, 0x0000000A, 0x0000000B, 0x0000000C);
    tick();

    top->A = 0x10000;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->RD, 0x00000001);

    top->A = 0x11000;
    top->eval();
    EXPECT_EQ(top->MemStall, 0);
    EXPECT_EQ(top->RD, 0x00000009);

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