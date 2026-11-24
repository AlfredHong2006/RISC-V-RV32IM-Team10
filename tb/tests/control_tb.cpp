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
    }
};

TEST_F(ControlTestbench, AddiTest)
{
    // ADDI instruction 
    top->instr = 0b00000000000100001000000100010011;
    top->eval();

    EXPECT_EQ(top->RegWrite, 1);
    EXPECT_EQ(top->ALUSrc, 1);
    EXPECT_EQ(top->ImmSrc, 0);
    EXPECT_EQ(top->ALUControl, 0);
}

TEST_F(ControlTestbench, AddTest)
{
    // ADD instruction 
    top->instr = 0b00000000001100010000000010110011;
    top->eval();

    EXPECT_EQ(top->RegWrite, 1);
    EXPECT_EQ(top->ALUSrc, 0);
    EXPECT_EQ(top->ALUControl, 0);
}

TEST_F(ControlTestbench, LuiTest)
{
    // LUI instruction 
    top->instr = 0b000000000000000000010110111;
    top->eval();

    EXPECT_EQ(top->RegWrite, 1);
    EXPECT_EQ(top->ImmSrc, 4);
    EXPECT_EQ(top->ALUControl, 7);
}

TEST_F(ControlTestbench, BneTest)
{
    // BNE instruction 
    top->instr = 0b00000000001000001001000001100011;
    top->eval();

    EXPECT_EQ(top->Branch, 1); 
    EXPECT_EQ(top->ImmSrc, 2);
    EXPECT_EQ(top->ALUControl, 1);
    EXPECT_EQ(top->RegWrite, 0);
}

TEST_F(ControlTestbench, LbuTest)
{
    // LBU instruction 
    top->instr = 0b00000000000100001100000100000011;
    top->eval();

    EXPECT_EQ(top->RegWrite, 1);
    EXPECT_EQ(top->ALUSrc, 1);
    EXPECT_EQ(top->ResultSrc, 1);
    EXPECT_EQ(top->MemWrite, 0);
}

TEST_F(ControlTestbench, SbTest)
{
    // SB instruction 
    top->instr = 0b00000000001000001000000000100011;
    top->eval();

    EXPECT_EQ(top->MemWrite, 1);
    EXPECT_EQ(top->ImmSrc, 1);
    EXPECT_EQ(top->ALUSrc, 1);
    EXPECT_EQ(top->RegWrite, 0);
}

TEST_F(ControlTestbench, JalTest)
{
    // JAL instruction 
    top->instr = 0b000000000000000000001101111;
    top->eval();

    EXPECT_EQ(top->Jump, 1);     
    EXPECT_EQ(top->RegWrite, 1);
    EXPECT_EQ(top->ResultSrc, 2);
    EXPECT_EQ(top->ImmSrc, 3);
}

TEST_F(ControlTestbench, JalrTest)
{
    // JALR instruction 
    top->instr = 0b00000000000100001000000101100111;
    top->eval();

    EXPECT_EQ(top->Jump, 1);     
    EXPECT_EQ(top->Jalr, 1);     
    EXPECT_EQ(top->RegWrite, 1);
    EXPECT_EQ(top->ALUSrc, 1);
    EXPECT_EQ(top->ResultSrc, 2);
}


TEST_F(ControlTestbench, UnknownOpcodeTest)
{
    // Unknown opcode -> should default all outputs to 0
    top->instr = 0xFFFFFFFF;
    top->eval();

    EXPECT_EQ(top->RegWrite, 0);
    EXPECT_EQ(top->MemWrite, 0);
    EXPECT_EQ(top->Branch, 0);
    EXPECT_EQ(top->Jump, 0);
    EXPECT_EQ(top->Jalr, 0);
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