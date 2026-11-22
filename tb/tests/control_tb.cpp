#include "base_testbench.h"

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

class ControlTestbench : public BaseTestbench
{
protected:
    void initializeInputs() override
    {
        top->instr = 0;
        top->Zero = 0;
    }
};

TEST_F(ControlTestbench, AddiControlTest)
{
    // Example ADD instruction 
    top->instr = 0x00000013; 
    top->Zero = 0;
    top->eval();

    EXPECT_EQ(top->RegWrite, 1u);
    EXPECT_EQ(top->ALUSrc, 1u);
    // *Verification:* Control unit asserts RegWrite for an arithmetic instruction.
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