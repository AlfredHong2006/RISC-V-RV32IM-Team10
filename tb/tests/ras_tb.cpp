#include "base_testbench.h"

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

class RasTestBench : public BaseTestbench
{
protected:
    std::unique_ptr<VerilatedContext> ctx;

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

    void initializeInputs() override {
        top->clk = 0;
        top->rst = 0;
        top->PushF = 0;
        top->PopF = 0;
        top->PushAddrF = 0;
        top->RestoreE = 0;
        top->RestoreSpE = 0;
        top->RestorePushE = 0;
        top->RestorePopE = 0;
        top->RestoreAddrE = 0;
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

    void push(int addr) {
        top->PushF = 1;
        top->PushAddrF = addr;
        tick();
        top->PushF = 0;
        top->eval();
    }

    void pop() {
        top->PopF = 1;
        tick();

        top->PopF = 0;
        top->eval();
    }

    // helper function
    // restores the old values after we find out the outcome in execute
    void restore(int sp, bool was_call, bool was_ret, int addr) {
        top->RestoreE = 1;
        top->RestoreSpE = sp;
        top->RestorePushE = was_call;
        top->RestorePopE = was_ret;
        top->RestoreAddrE = addr;
        tick();

        top->RestoreE = 0;
        top->RestorePushE = 0;
        top->RestorePopE = 0;
        top->eval();
    }
};

// after a reset, testing spf = 0;
TEST_F(RasTestBench, ResetSp)
{
    reset();

    EXPECT_EQ(top->SpF, 0);
}

// one push; sp moves up to 1 and then the top is the pushed address
TEST_F(RasTestBench, PushThenTop)
{
    reset();

    push(0x10);

    EXPECT_EQ(top->SpF, 1);
    EXPECT_EQ(top->TopF, 0x10);
}

// pushing 3 nested calls, then pop addresses come back last in - first out because of the LIFO system I implemented
TEST_F(RasTestBench, NestedLifo)
{
    reset();

    push(0x10);
    push(0x14);
    push(0x18);

    EXPECT_EQ(top->TopF, 0x18);
    EXPECT_EQ(top->SpF, 3);

    pop();
    EXPECT_EQ(top->TopF, 0x14);

    pop();
    EXPECT_EQ(top->TopF, 0x10);
    EXPECT_EQ(top->SpF, 1);
}

// trying 5 pushes into 4 slots, sp should wrap 1,2,3,0,1, the oldest should be overwritten
TEST_F(RasTestBench, OverflowWraps)
{
    reset();

    push(0x10);
    push(0x14);
    push(0x18);
    push(0x22);

    EXPECT_EQ(top->TopF, 0x22);
    EXPECT_EQ(top->SpF, 0); // 2-bit sp: 1, 2, 3, then wraps to 0

    push(0x26); // overwrites the oldest 

    EXPECT_EQ(top->TopF, 0x26);
    EXPECT_EQ(top->SpF, 1);

    // rechecking everything is in the right place
    pop();
    EXPECT_EQ(top->TopF, 0x22);

    pop();
    EXPECT_EQ(top->TopF, 0x18);

    pop();
    EXPECT_EQ(top->TopF, 0x14);
}

// mispredicted plain branch, restore to the previous value of sp should wipe the wrong path pushes
TEST_F(RasTestBench, RestoreUndoesWrongPath)
{
    reset();

    push(0x10); 
    int prev = top->SpF; // the the branch carries the sp previous value down the pipe

    push(0x14); // wrong path calls fetched after the branch
    push(0x18); // sp = 3 at this point

    restore(prev, false, false, 0); // telling it the branch mispredicted; not a call, not a return

    EXPECT_EQ(top->SpF, 1);
    EXPECT_EQ(top->TopF, 0x10);
}

// mispredicted call, restore goes to prev sp + 1 and writes the call's own return address
TEST_F(RasTestBench, RestoreRedoesCall)
{
    reset();

    int prev = top->SpF; // the call's previous sp
    push(0x18); // something wrong pushed after it

    restore(prev, true, false, 0x10); // the call mispredicted, its return address is 0x10

    EXPECT_EQ(top->SpF, 1); // prev sp + 1
    EXPECT_EQ(top->TopF, 0x10); // the call's own return address
}

// mispredicted return; restore should go to prev sp - 1
TEST_F(RasTestBench, RestoreRedoesReturn)
{
    reset();

    push(0x10); 
    push(0x14); // two real calls, sp = 2
    int prev = top->SpF; // the return's prev sp

    push(0x18); // wrong path after the return, sp = 3

    restore(prev, false, true, 0); // the return mispredicted so has to redo its pop

    EXPECT_EQ(top->SpF, 1); // prev sp - 1
    EXPECT_EQ(top->TopF, 0x10); 
}

// restore and push can't happen in the same cycle so I ignored testing it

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