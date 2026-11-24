/*
 *  Verifies the results of the mux, exits with a 0 on success.
 */

#include "base_testbench.h"

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

class ExecuteTestbench : public BaseTestbench
{
protected:
    void initializeInputs() override
    {

        top-> JumpE=0;
        top-> BranchE=0;
        top-> ALUControlE=0; //add
        top->ALUSrcE=0; //SrcB = 
        top->RD1E=0; 
        top->RD2E=0; 
        top->PCE=0;
        top->ImmExtE=0;
        top->JalrE=0;
        top->Funct3E=0;
        top->ForwardAE=0;
        top->ForwardBE=0;
        top->ALUResultM=0;
        top->ResultW=0;


        // output: out
    }
};

//-----------Forward Mux A tests-----------------------
TEST_F(ExecuteTestbench, ForwardA_RF) //rd1e, read only - no forwarding
{
    top->ForwardAE = 0;
    top->RD1E = 0x11111111;

    top->eval();
    EXPECT_EQ(top-> ALUResultE,0x11111111);
}
TEST_F(ExecuteTestbench, ForwardA_W) //foward from writeback
{
    top->ForwardAE = 1;
    top->ResultW = 0x11111111;

    top->eval();
    EXPECT_EQ(top-> ALUResultE,0x11111111);
}
TEST_F(ExecuteTestbench, ForwardA_M) //forward from Memory
{
    top->ForwardAE = 2;
    top->ALUResultM = 0x11111111;

    top->eval();
    EXPECT_EQ(top-> ALUResultE,0x11111111);
}

//-----------Forward Mux B tests-----------------------
TEST_F(ExecuteTestbench, ForwardB_RF) //rd2e, read only - no forwarding
{
    top->ForwardBE = 0;
    top->RD2E = 0x11111111;

    top->eval();
    EXPECT_EQ(top-> WriteDataE,0x11111111);
}
TEST_F(ExecuteTestbench, ForwardB_W) //forward from writeback
{
    top->ForwardBE = 1;
    top->ResultW= 0x11111111;

    top->eval();
    EXPECT_EQ(top-> WriteDataE,0x11111111);
}
TEST_F(ExecuteTestbench, ForwardB_M) //forward from memory
{
    top->ForwardBE = 2;
    top->ALUResultM = 0x11111111;

    top->eval();
    EXPECT_EQ(top-> WriteDataE,0x11111111);
}

//-----------Mux after MuxB-----------------------
TEST_F(ExecuteTestbench, SrcBE_Reg) //SrcBE = register mode
{
    top->ALUSrcE = 0;
    top-> RD2E = 0x11111111; //Feeds into WriteDataE

    top->eval();
    EXPECT_EQ(top-> ALUResultE,0x11111111);
}
TEST_F(ExecuteTestbench, SrcBE_Imm) //SrcBE = Immediate mode
{
    top->ALUSrcE = 1;
    top-> ImmExtE = 0x11111111;

    top->eval();
    EXPECT_EQ(top-> ALUResultE,0x11111111);
}
//-----------Mux after ALU-----------------------
TEST_F(ExecuteTestbench, Target_PC) 
{
    top->JalrE = 0;
    top-> PCE = 1;
    top-> ImmExtE = 2; 

    top->eval();
    EXPECT_EQ(top-> PCTargetE,3); //1 + 2 = 3
}
TEST_F(ExecuteTestbench, Target_Jalr) //JalrE = 1: PCTargetE = rs1 + imm, bit 0 is cleared
{
    top->JalrE = 1;
    top-> RD1E = 0x111; //RD1E -> SrcAE = 0x111
    top-> ALUSrcE = 1; //
    top-> ImmExtE = 0x110; //SrcBE (ALUSrcE = 1) -> SrcBE = 0x110

    top->eval();
    EXPECT_EQ(top-> PCTargetE,0x220);
}
//-----------ALU Operation: Subtract-----------------------
TEST_F(ExecuteTestbench, Subtract) 
{
    top->ALUControlE = 1;
    top-> RD1E = 101;
    top-> RD2E = 99;

    top->eval();
    EXPECT_EQ(top-> ALUResultE,2);
}
//-----------ALU Operation: Pass-----------------------
TEST_F(ExecuteTestbench, Pass) //LUI pass -> nothing is done
{
    top->ALUControlE = 0b111; //Pass SrcBE operation
    top-> ALUSrcE = 1; //SrcBE = ImmExtE
    top-> ImmExtE = 0xFFFFF000; //bottom 12 bits of U-type is Zero
    top-> RD1E = 2; //would see 0xFFFFF002 if it was wrong

    top->eval();
    EXPECT_EQ(top-> ALUResultE,0xFFFFF000);
}


//-----------PCSrcE tests-----------------------
// tests for assign PCSrcE = JumpE|(BranchE & CondE)
TEST_F(ExecuteTestbench, Jump_taken)
{
    top-> JumpE = 1;

    top->eval();
    EXPECT_EQ(top-> PCSrcE,1);
}
TEST_F(ExecuteTestbench, BNE_taken)
{
    top-> BranchE = 1;
    top-> Funct3E = 1; //BNE
    top->RD1E = 3;
    top->RD2E = 4;
    
    top->eval();
    EXPECT_EQ(top-> PCSrcE,1);
}
TEST_F(ExecuteTestbench, BNE_NOT_taken)
{
    top-> BranchE = 1;
    top-> Funct3E = 1; //BNE
    top->RD1E = 2;
    top->RD2E = 2;

    top->eval();
    EXPECT_EQ(top-> PCSrcE,0); //2=2 so BNE is NOT taken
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
