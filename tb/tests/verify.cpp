#include <cstdlib>
#include <utility>
#include <iostream>

#include "cpu_testbench.h"

#define CYCLES 10000

TEST_F(CpuTestbench, TestAddiBne)
{
    setupTest("1_addi_bne");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 254);
}

TEST_F(CpuTestbench, TestLiAdd)
{
    setupTest("2_li_add");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 1000);
}

TEST_F(CpuTestbench, TestLbuSb)
{
    setupTest("3_lbu_sb");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 300);
}

TEST_F(CpuTestbench, TestJalRet)
{
    setupTest("4_jal_ret");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 53);
}

TEST_F(CpuTestbench, TestPdf)
{
    setupTest("5_pdf");
    setData("reference/gaussian.mem");
    initSimulation();
    runSimulation(CYCLES * 100);
    EXPECT_EQ(top_->a0, 15363);
}

TEST_F(CpuTestbench, TestMulDiv)
{
    setupTest("6_muldiv");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 16);
}

TEST_F(CpuTestbench, TestX0Reg)
{
    setupTest("6_x0_reg");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 7);
}

TEST_F(CpuTestbench, TestImmEdges)
{
    setupTest("7_imm_edges");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 42);
}

TEST_F(CpuTestbench, TestByteMem)
{
    setupTest("8_byte_mem");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 647);
}

TEST_F(CpuTestbench, TestNestedCall)
{
    setupTest("9_nested_call");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 112);
}

TEST_F(CpuTestbench, TestLfsr)
{
    setupTest("10_lfsr");
    initSimulation();
    runSimulation(CYCLES * 10);
    EXPECT_EQ(top_->a0, 127);
}

TEST_F(CpuTestbench, TestSlt)
{
    setupTest("11_slt");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 3);
}

TEST_F(CpuTestbench, TestExtraAlu)
{
    setupTest("12_extra_alu");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 8);
}

TEST_F(CpuTestbench, TestShifts)
{
    setupTest("13_shifts");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 8);
}

TEST_F(CpuTestbench, TestAuipc)
{
    setupTest("14_auipc");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 8);
}

TEST_F(CpuTestbench, TestLoads)
{
    setupTest("11_load");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 99);
}

TEST_F(CpuTestbench, TestSwSh)
{
    setupTest("12_sw_sh");
    initSimulation();
    runSimulation(CYCLES);
    EXPECT_EQ(top_->a0, 99);
}

// F1 never stops, so there is no single final answer to check.
// Instead: run until all 8 lights are on (a0 = 255), then run until
// they go out (a0 = 0). The cycle limits stop it running forever if broken.
// Every time a0 changes, its new value is printed.
TEST_F(CpuTestbench, TestF1Lights)
{
    setupTest("f1");
    initSimulation();
    int cycles = 0;
    int last_a0 = -1;               // -1 so the first value always prints

    // run until all 8 lights are on
    while (top_->a0 != 255 && cycles < 100000)
    {
        runSimulation(1);
        cycles++;
        if (top_->a0 != last_a0)    // print a0 whenever it changes
        {
            std::cout << "cycle " << cycles << ": a0 = " << top_->a0 << std::endl;
            last_a0 = top_->a0;
        }
    }
    EXPECT_EQ(top_->a0, 255);

    // keep running until the lights go out
    while (top_->a0 != 0 && cycles < 200000)
    {
        runSimulation(1);
        cycles++;
        if (top_->a0 != last_a0)
        {
            std::cout << "cycle " << cycles << ": a0 = " << top_->a0 << std::endl;
            last_a0 = top_->a0;
        }
    }
    EXPECT_EQ(top_->a0, 0);

}

int main(int argc, char **argv)
{
    testing::InitGoogleTest(&argc, argv);
    auto res = RUN_ALL_TESTS();
    return res;
}
