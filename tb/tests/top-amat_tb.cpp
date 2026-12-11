#include <iostream>
#include "cpu_testbench.h"

//Every access takes one cycle, in addition to any freeze cycles
double calculateAMAT(Vdut* top)
{
    return 1.0 + static_cast<double>(top->freeze_cycles)/ top->mem_accesses;
}
//AMAT = 1 + Freeze_Cycles/Memory_Accesses

//1 compulsory miss and 8 L1 hits
//1 * 4 = 4 freeze cycles
TEST_F(CpuTestbench, TemporalLocality)
{
    setupTest("amat_temporal");
    initSimulation();

    int cycles = 0;
    while (top_->a0 != 1 && cycles < MAX_SIM_CYCLES)
    {
        runSimulation(1);
        cycles++;
    }

    ASSERT_EQ(top_->a0, 1);
    ASSERT_EQ(top_->mem_accesses, 9);
    EXPECT_EQ(top_->cache_misses, 1);
    EXPECT_EQ(top_->l2_misses, 1);
    EXPECT_EQ(top_->freeze_cycles, 4);

    std::cout << "AMAT: " << calculateAMAT(top_)
              << " cycles" << std::endl;
}

//3 compulsory misses (at 4 cycles each), and 6 L2 hits (at 2 cycles each)
//3 * 4 + 6 * 2 = 24 freeze cycles
TEST_F(CpuTestbench, L1ConflictMisses)
{
    setupTest("amat_l1_conflict");
    initSimulation();

    int cycles = 0;
    while (top_->a0 != 1 && cycles < MAX_SIM_CYCLES)
    {
        runSimulation(1);
        cycles++;
    }

    ASSERT_EQ(top_->a0, 1);
    ASSERT_EQ(top_->mem_accesses, 9);
    EXPECT_EQ(top_->cache_misses, 9);
    EXPECT_EQ(top_->l2_misses, 3);
    EXPECT_EQ(top_->freeze_cycles, 24);

    std::cout << "AMAT: " << calculateAMAT(top_)
              << " cycles" << std::endl;
}


//All 9 accesses miss both caches
//9*4 = 36
TEST_F(CpuTestbench, L1L2ConflictMisses)
{
    setupTest("amat_l2_conflict");
    initSimulation();

    int cycles = 0;
    while (top_->a0 != 1 && cycles < MAX_SIM_CYCLES)
    {
        runSimulation(1);
        cycles++;
    }

    ASSERT_EQ(top_->a0, 1);
    ASSERT_EQ(top_->mem_accesses, 9);
    EXPECT_EQ(top_->cache_misses, 9);
    EXPECT_EQ(top_->l2_misses, 9);
    EXPECT_EQ(top_->freeze_cycles, 36);

    std::cout << "AMAT: " << calculateAMAT(top_)
              << " cycles" << std::endl;
}

int main(int argc, char **argv)
{
    testing::InitGoogleTest(&argc, argv);
    auto res = RUN_ALL_TESTS();
    return res;
}