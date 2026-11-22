#include "base_testbench.h"

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

class ALUTestbench : public BaseTestbench
{
protected:
    void initializeInputs() override
    {
        top->ALUop1 = 0;
        top->ALUop2 = 0;
        top->ALUctrl = 0;
    }
};

TEST_F(ALUTestbench, AdditionTest)
{
    top->ALUop1 = 15;
    top->ALUop2 = 27;
    top->ALUctrl = 0; 
    top->eval();

    EXPECT_EQ(top->ALUout, 42u);
    EXPECT_EQ(top->EQ, 0u);
    // *Verification:* ALU correctly performs addition and sets outputs.
}

TEST_F(ALUTestbench, EqualityFlagTest)
{
    top->ALUop1 = 50;
    top->ALUop2 = 50;
    top->ALUctrl = 1; 
    top->eval();

    EXPECT_EQ(top->EQ, 1u);
    // *Verification:* EQ flag is asserted when inputs are equal.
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