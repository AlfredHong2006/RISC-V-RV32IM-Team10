// unit test for pc.sv

#include "base_testbench.h"

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

class PcTestbench : public BaseTestbench
{
protected:
    void initializeInputs() override
    {
        top->clk = 0;
        top->rst = 0;
        top->PCsrc = 0;
        top->ImmOp = 0;
        // output: PC
    }

    // one full clock cycle: low then high (rising edge updates PC)
    void tick()
    {
        top->clk = 0;
        top->eval();
        tfp->dump(ticks++);
        top->clk = 1;
        top->eval();
        tfp->dump(ticks++);
    }

    void reset()
    {
        top->rst = 1;
        tick();
        top->rst = 0;
    }
};

TEST_F(PcTestbench, ResetSetsPcToZero)
{
    reset();
    EXPECT_EQ(top->PC, 0u);
}

TEST_F(PcTestbench, IncrementsByFour)
{
    reset();
    top->PCsrc = 0;

    tick();
    EXPECT_EQ(top->PC, 4u);
    tick();
    EXPECT_EQ(top->PC, 8u);
    tick();
    EXPECT_EQ(top->PC, 12u);
}

TEST_F(PcTestbench, ForwardBranch)
{
    reset();
    top->PCsrc = 1;
    top->ImmOp = 16;

    tick();
    EXPECT_EQ(top->PC, 16u);
}

TEST_F(PcTestbench, BackwardBranch)
{
    reset();
    top->PCsrc = 0;
    tick();
    tick();                       // PC = 8
    EXPECT_EQ(top->PC, 8u);

    top->PCsrc = 1;
    top->ImmOp = 0xFFFFFFF8;      // -8 in two's complement
    tick();
    EXPECT_EQ(top->PC, 0u);       // jumped back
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