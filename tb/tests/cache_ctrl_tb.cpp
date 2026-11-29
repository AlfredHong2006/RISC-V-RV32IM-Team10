#include "base_testbench.h"

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

// inheritance
class CacheCtrlTestBench : public BaseTestbench
{
protected:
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
        top->eval;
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
}

TEST_F(CacheCtrlTestbench, LoadMissThenHit) {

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