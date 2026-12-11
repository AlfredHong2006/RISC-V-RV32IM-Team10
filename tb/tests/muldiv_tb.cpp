#include "base_testbench.h"

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

class muldivTestbench : public BaseTestbench
{
protected:
    void initializeInputs() override
    {

        top-> SrcA = 0;
        top-> SrcB = 0;
        top-> Funct3 = 0;
    }
};
TEST_F(muldivTestbench, MUL_returns_low_half)
{
    top->SrcA = 0xFFFFFFFFu;
    top->SrcB = 0xFFFFFFFFu;
    top->Funct3 = 0b000;

    top->eval();
    EXPECT_EQ(top->MulDivResult, 1u); //-1 * -1 = 1

}
TEST_F(muldivTestbench, MULH_signed_high_half)
{
    top->SrcA = 0x80000000u;
    top->SrcB = 0x80000000u;
    top->Funct3 = 0b001;

    top->eval();
    EXPECT_EQ(top->MulDivResult, 0x40000000u);  //0x40000000_00000000

}
TEST_F(muldivTestbench, MULHSU_signed_unsigned_high_half)
{
    top->SrcA = 0xFFFFFFFFu; //-1
    top->SrcB = 0xFFFFFFFFu; //2^32-1
    top->Funct3 = 0b010;

    top->eval();
    EXPECT_EQ(top->MulDivResult, 0xFFFFFFFFu);  //0xFFFFFFFF_00000001

}

TEST_F(muldivTestbench, MULHU_unsigned_unsigned_high_half)
{
    top->SrcA = 0xFFFFFFFFu; //-1
    top->SrcB = 0xFFFFFFFFu; //2^32-1
    top->Funct3 = 0b011;

    top->eval(); //(2^32-1)^2
    EXPECT_EQ(top->MulDivResult, 0xFFFFFFFEu);  //0xFFFFFFFE_00000001
}

TEST_F(muldivTestbench, DIV_negative_always_round_zero)
{
    top->SrcA = 0xFFFFFFEFu; //-17
    top->SrcB = 3u; //3
    top->Funct3 = 0b100;

    top->eval(); 
    EXPECT_EQ(top->MulDivResult, 0xFFFFFFFBu);  //-5.666 -> -5
}

TEST_F(muldivTestbench, DIVU)
{
    top->SrcA = 0x80000000u; //2^31 in unsigned (would be -2^31 in S)
    top->SrcB = 2u;
    top->Funct3 = 0b101;

    top->eval(); 
    EXPECT_EQ(top->MulDivResult, 0x40000000u); //Would be something else if Signed
}

TEST_F(muldivTestbench, REM)
{
    top->SrcA = 0xFFFFFFEFu; //-17
    top->SrcB = 3u; //3
    top->Funct3 = 0b110;

    top->eval(); 
    EXPECT_EQ(top->MulDivResult, 0xFFFFFFFEu); //-2
}

TEST_F(muldivTestbench, REMU_nosign_noOverflow)
{
    top->SrcA = 0x80000000u; //2^31
    top->SrcB = 0xFFFFFFFEu; //2^32-2 CORRECT , (-2) WRONG
    top->Funct3 = 0b111;

    top->eval(); //(2^32-1)^2
    EXPECT_EQ(top->MulDivResult, 0x80000000u);  //No change to dividend. False: would take FFF... as -2, return 1
}

TEST_F(muldivTestbench, DivByZero)
{
    top->SrcA = 0x80000000u; //2^31
    top->SrcB = 0u;
    top->Funct3 = 0b100;

    top->eval(); 
    EXPECT_EQ(top->MulDivResult,0xFFFFFFFFu);  //as per RISC-V, all bits set to 1
}

TEST_F(muldivTestbench, SignedOverflow)
{
    top->SrcA = 0x80000000u; //most negative
    top->SrcB = 0xFFFFFFFFu; //-1
    top->Funct3 = 0b100;

    top->eval(); //(2^32-1)^2
    EXPECT_EQ(top->MulDivResult, 0x80000000u);  //Result is just SrcA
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
