#include "base_testbench.h"

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

class SignExtendTestbench : public BaseTestbench
{
protected:
    void initializeInputs() override
    {
        top->instr = 0;
        top->ImmSrc = 0;
    }
};

TEST_F(SignExtendTestbench, ITypeSignExtTest)
{
    // Example I-type instruction: addi x1, x0, -1 (immediate bits [31:20] are all 1s)
    top->instr = 0xfff00093; 
    top->ImmSrc = 0; // I-type selector
    top->eval();

    EXPECT_EQ(top->ImmExt, 0xFFFFFFFFu);
    // *Verification:* 12-bit signed immediate is correctly extended to 32 bits.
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