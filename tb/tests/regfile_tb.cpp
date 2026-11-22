#include "base_testbench.h"

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

class RegFileTestbench : public BaseTestbench
{
protected:
    void initializeInputs() override
    {
        top->clk = 0;
        top->AD1 = 0;
        top->AD2 = 0;
        top->AD3 = 0;
        top->WD3 = 0;
        top->WE3 = 0;
    }

    void tick()
    {
        top->clk = 0;
        top->eval();
        tfp->dump(ticks++);
        top->clk = 1;
        top->eval();
        tfp->dump(ticks++);
    }
};

TEST_F(RegFileTestbench, WriteAndReadTest)
{
    top->WE3 = 1;
    top->AD3 = 5;
    top->WD3 = 0x1234;
    tick();

    top->WE3 = 0;
    top->AD1 = 5;
    top->eval();

    EXPECT_EQ(top->RD1, 0x1234u);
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