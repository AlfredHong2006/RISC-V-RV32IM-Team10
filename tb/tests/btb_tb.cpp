#include "base_testbench.h"

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

// btb types
const int Branch = 0;
const int Jump = 1;
const int Call = 2;
const int Return = 3;

class BtbTestBench : public BaseTestbench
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
        tfp.reset();
        top.reset();
    }

    // every input initialised at 0
    void initializeInputs() override {
        top->clk = 0; 
        top->rst = 0;
        top->PCF = 0; 
        top->PCE = 0;
        top->UpdEnE = 0; 
        top->TakenE = 0;
        top->TargetE = 0; 
        top->TypeE = 0;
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

    // helper functions needed cause of complexity
    // no clock needed (combinational) - afterwards just read HitF, TargetF, CtrF, TypeF.
    void lookup(int pc) {
        top->PCF = pc;
        top->eval();
    }

    // pretend a branch/jump at pc just resolved
    // sets the update inputs for one clock edge, then turns updene off again
    void resolve(int pc, bool taken, int target, int type) {
        top->UpdEnE = 1; // sets btb to learn from the branch in execute
        top->PCE = pc; 
        top->TakenE = taken; // what actually happened
        top->TargetE = target; // where it went
        top->TypeE = type; // type of call (call, return etc)
        tick();

        top->UpdEnE = 0;
    }
};

// addresses used; the BTB index is PC[5:2], the tag is PC[31:6]:
// 0x04 - index 1, tag 0 (the main branch)
// 0x44 - index 1, tag 1 (same entry, different branch)
// 0x08 - index 2 (a different entry in th e table)

// an empty table can't hit
TEST_F(BtbTestBench, EmptyAfterReset)
{
    reset();
    lookup(0x04);
    EXPECT_EQ(top->HitF, 0);

    lookup(0x08);
    EXPECT_EQ(top->HitF, 0);
}

// a taken branch creates an entry with counter 10 (weakly taken)
TEST_F(BtbTestBench, TakenBranchCreatesEntry)
{
    reset();

    resolve(0x04, true, 0x100, Branch);
    lookup(0x04);

    EXPECT_EQ(top->HitF, 1);
    EXPECT_EQ(top->TargetF, 0x100);
    EXPECT_EQ(top->TypeF, Branch);
    EXPECT_EQ(top->CtrF, 2);
}

// a not-taken branch that isn't in the table can't create an entry
TEST_F(BtbTestBench, NotTakenMissCreatesNothing)
{
    reset();

    resolve(0x04, false, 0x100, Branch);

    lookup(0x04);
    EXPECT_EQ(top->HitF, 0);
}

// same index, different tag; no false hit
TEST_F(BtbTestBench, TagStopsFalseHit)
{
    reset();

    resolve(0x04, true, 0x100, Branch);
    lookup(0x44);
    EXPECT_EQ(top->HitF, 0); // index 1 is full, but the tag is wrong

    lookup(0x04);
    EXPECT_EQ(top->HitF, 1); // still there
}

// counter goes up and saturates at 11, one not-taken only drops it to 10
TEST_F(BtbTestBench, SaturatesHigh)
{
    reset();

    resolve(0x04, true, 0x100, Branch); // creates the entry - CtrF = 2
    resolve(0x04, true, 0x100, Branch);
    resolve(0x04, true, 0x100, Branch);
    resolve(0x04, true, 0x100, Branch);

    lookup(0x04);
    EXPECT_EQ(top->CtrF, 3);

    resolve(0x04, false, 0x100, Branch);
    lookup(0x04);

    EXPECT_EQ(top->CtrF, 2); // ctrF[1] still 1 = still predicts taken
}

// two not-takens flip the guess, then it stops at 00
TEST_F(BtbTestBench, FlipsAndSaturatesLow)
{
    reset();

    for (int i = 0; i < 4; i++){
        resolve(0x04, true, 0x100, Branch); // CtrF = 3
    }

    resolve(0x04, false, 0x100, Branch);
    resolve(0x04, false, 0x100, Branch);
    lookup(0x04);

    EXPECT_EQ(top->CtrF, 1); // guess is now not taken

    for (int i = 0; i < 3; i++){
        resolve(0x04, false, 0x100, Branch);
    }

    lookup(0x04);

    EXPECT_EQ(top->CtrF, 0);
    EXPECT_EQ(top->HitF, 1); // entries are not removed; just the counter changes
}

// a different taken branch at the same index replaces the old entry
TEST_F(BtbTestBench, ReplaceOnConflict)
{
    reset();

    resolve(0x04, true, 0x100, Branch);
    resolve(0x44, true, 0x200, Branch);

    lookup(0x44);

    EXPECT_EQ(top->HitF, 1);
    EXPECT_EQ(top->TargetF, 0x200);

    lookup(0x04);

    EXPECT_EQ(top->HitF, 0); // checking it was replaced
}

// with updne = 0 nothing can be learnt
TEST_F(BtbTestBench, NoUpdateWhenDisabled)
{
    reset();

    top->PCE = 0x04;
    top->TakenE = 1;
    top->TargetE = 0x100;
    top->TypeE = Branch;
    top->UpdEnE = 0;

    for (int i = 0; i < 5; i++){
        tick();
    }

    lookup(0x04);

    EXPECT_EQ(top->HitF, 0);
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
