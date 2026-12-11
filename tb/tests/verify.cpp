#include <cstdlib>
#include <utility>
#include <iostream>

#include "cpu_testbench.h"

#define CYCLES 10000

// a helper function to reduce the amount of code in each TEST_F
// prints the performance counters for one program and checks that they add up
void checkCounters(const char* name, Vdut* top, int tb_cycles)
{
    std::cout << name << ": cycles = " << top->cycles;
    std::cout << ", instret = " << top->instret;
    std::cout << ", flushes = " << top->flushes;
    std::cout << ", loaduse_stalls = " << top->loaduse_stalls;
    std::cout << ", freeze_cycles = " << top->freeze_cycles;
    std::cout << ", branches = " << top->branches;
    std::cout << ", taken = " << top->taken;
    std::cout << ", mem_accesses = " << top->mem_accesses;
    std::cout << ", cache_misses = " << top->cache_misses;
    std::cout << ", l2_misses = " << top->l2_misses << std::endl;

    // the hardware cycle counter should agree with the testbench's own count
    EXPECT_EQ(top->cycles, tb_cycles);

    // every cycle should be a finished instruction or one of the known losses
    int lost = (int)top->cycles - (int)top->instret - 2 * (int)top->flushes - (int)top->loaduse_stalls - (int)top->freeze_cycles;

    // allow 0-2 cycles for the pipeline filling and emptying (FETCH, DECODE)
    bool balanced = (lost >= 0 && lost <= 2);  
    EXPECT_EQ(balanced, true);
}

TEST_F(CpuTestbench, TestAddiBne)
{
    setupTest("1_addi_bne");
    initSimulation();

    int cycles = 0;
    while (top_->a0 != 254 && cycles < CYCLES)
    {
        runSimulation(1);
        cycles++;
    }

    EXPECT_EQ(top_->a0, 254);
    checkCounters("1_addi_bne", top_, cycles);
}

TEST_F(CpuTestbench, TestLiAdd)
{
    setupTest("2_li_add");
    initSimulation();

    int cycles = 0;
    while (top_->a0 != 1000 && cycles < CYCLES)
    {
        runSimulation(1);
        cycles++;
    }

    EXPECT_EQ(top_->a0, 1000);
    checkCounters("2_li_add", top_, cycles);
}

TEST_F(CpuTestbench, TestLbuSb)
{
    setupTest("3_lbu_sb");
    initSimulation();
    int cycles = 0;

    while (top_->a0 != 300 && cycles < CYCLES)
    {
        runSimulation(1);
        cycles++;
    }

    EXPECT_EQ(top_->a0, 300);
    checkCounters("3_lbu_sb", top_, cycles);
}

TEST_F(CpuTestbench, TestJalRet)
{
    setupTest("4_jal_ret");
    initSimulation();
    int cycles = 0;

    while (top_->a0 != 53 && cycles < CYCLES)
    {
        runSimulation(1);
        cycles++;
    }

    EXPECT_EQ(top_->a0, 53);
    checkCounters("4_jal_ret", top_, cycles);
}

TEST_F(CpuTestbench, TestPdf)
{
    setupTest("5_pdf");
    setData("reference/gaussian.mem");
    initSimulation();

    int cycles = 0;
    while (top_->a0 != 15363 && cycles < CYCLES * 100)
    {
        runSimulation(1);
        cycles++;
    }

    EXPECT_EQ(top_->a0, 15363);
    checkCounters("5_pdf", top_, cycles);
}

TEST_F(CpuTestbench, TestMulDiv)
{
    setupTest("6_muldiv");
    initSimulation();

    int cycles = 0;
    while (top_->a0 != 16 && cycles < CYCLES)
    {
        runSimulation(1);
        cycles++;
    }

    EXPECT_EQ(top_->a0, 16);
    checkCounters("6_muldiv", top_, cycles);
}

TEST_F(CpuTestbench, TestX0Reg)
{
    setupTest("6_x0_reg");
    initSimulation();

    int cycles = 0;
    while (top_->a0 != 7 && cycles < CYCLES)
    {
        runSimulation(1);
        cycles++;
    }

    EXPECT_EQ(top_->a0, 7);
    checkCounters("6_x0_reg", top_, cycles);
}

TEST_F(CpuTestbench, TestImmEdges)
{
    setupTest("7_imm_edges");
    initSimulation();

    int cycles = 0;
    while (top_->a0 != 42 && cycles < CYCLES)
    {
        runSimulation(1);
        cycles++;
    }

    EXPECT_EQ(top_->a0, 42);
    checkCounters("7_imm_edges", top_, cycles);
}

TEST_F(CpuTestbench, TestByteMem)
{
    setupTest("8_byte_mem");
    initSimulation();

    int cycles = 0;
    while (top_->a0 != 647 && cycles < CYCLES)
    {
        runSimulation(1);
        cycles++;
    }

    EXPECT_EQ(top_->a0, 647);
    checkCounters("8_byte_mem", top_, cycles);
}

TEST_F(CpuTestbench, TestNestedCall)
{
    setupTest("9_nested_call");
    initSimulation();

    int cycles = 0;
    while (top_->a0 != 112 && cycles < CYCLES)
    {
        runSimulation(1);
        cycles++;
    }

    EXPECT_EQ(top_->a0, 112);
    checkCounters("9_nested_call", top_, cycles);
}

TEST_F(CpuTestbench, TestLfsr)
{
    setupTest("10_lfsr");
    initSimulation();

    int cycles = 0;
    while (top_->a0 != 127 && cycles < CYCLES * 10)
    {
        runSimulation(1);
        cycles++;
    }

    EXPECT_EQ(top_->a0, 127);
    checkCounters("10_lfsr", top_, cycles);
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
// The cycle limits stop it running forever if broken.
// Every time a0 changes, its new value is printed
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
    checkCounters("f1", top_, cycles);   // measured when all 8 lights are on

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

TEST_F(CpuTestbench, TestBranches)
{
    setupTest("branches");
    initSimulation();

    int cycles = 0;
    while (top_->a0 != 10 && cycles < CYCLES)
    {
        runSimulation(1);
        cycles++;
    }

    EXPECT_EQ(top_->a0, 10);
    checkCounters("branches", top_, cycles);
}

int main(int argc, char **argv)
{
    testing::InitGoogleTest(&argc, argv);
    auto res = RUN_ALL_TESTS();
    return res;
}
