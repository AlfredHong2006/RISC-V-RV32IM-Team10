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
