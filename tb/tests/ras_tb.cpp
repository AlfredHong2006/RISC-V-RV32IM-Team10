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

// after a reset, testing SpF = 0;
TEST_F(RasTestBench, ResetSp)
{
    reset();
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