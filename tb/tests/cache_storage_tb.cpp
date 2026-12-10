#include "base_testbench.h"

unsigned int ticks = 0;

class CacheStorageTestbench : public BaseTestbench
{
protected:
    void initializeInputs() override
    {
        top->clk = 0;
        top->rst = 0;
        top->Set = 0;
        top->WTag = 0;
        top->WData = 0;
        top->Way = 0;
        top->WE = 0;
        top->UNext = 0;
        top->UWE = 0;
    }

    void tick()
    {
        // Cache writes happen on the rising clock edge.
        top->clk = 0;
        top->eval();
        top->clk = 1;
        top->eval();
        top->clk = 0;
        top->eval();
    }

    void resetCache()
    {
        // Reset is synchronous.
        top->rst = 1;
        tick();
        top->rst = 0;
        top->eval();
    }

    void writeLine(unsigned int set, unsigned int way,
                   unsigned int tag, unsigned int data)
    {
        top->Set = set;
        top->Way = way;
        top->WTag = tag;
        top->WData = data;
        top->WE = 1;
        tick();
        top->WE = 0;
        top->eval();
    }

    void writeU(unsigned int set, unsigned int value)
    {
        top->Set = set;
        top->UNext = value;
        top->UWE = 1;
        tick();
        top->UWE = 0;
        top->eval();
    }
};

TEST_F(CacheStorageTestbench, Way0) // writes tag and data to way 0
{
    resetCache();
    writeLine(3, 0, 0x12345, 0xAABBCCDD);

    EXPECT_EQ(top->V0, 1);
    EXPECT_EQ(top->V1, 0);
    EXPECT_EQ(top->Tag0, 0x12345);
    EXPECT_EQ(top->Data0, 0xAABBCCDD);
}

TEST_F(CacheStorageTestbench, Way1) // writes tag and data to way 1
{
    resetCache();
    writeLine(7, 1, 0x54321, 0x11223344);

    EXPECT_EQ(top->V0, 0);
    EXPECT_EQ(top->V1, 1);
    EXPECT_EQ(top->Tag1, 0x54321);
    EXPECT_EQ(top->Data1, 0x11223344);
}

TEST_F(CacheStorageTestbench, SetSelect) // each set keeps separate contents
{
    resetCache();
    writeLine(2, 0, 0x11111, 0xAAAA0001);
    writeLine(5, 0, 0x22222, 0xBBBB0002);

    top->Set = 2;
    top->eval();
    EXPECT_EQ(top->V0, 1);
    EXPECT_EQ(top->Tag0, 0x11111);
    EXPECT_EQ(top->Data0, 0xAAAA0001);

    top->Set = 5;
    top->eval();
    EXPECT_EQ(top->V0, 1);
    EXPECT_EQ(top->Tag0, 0x22222);
    EXPECT_EQ(top->Data0, 0xBBBB0002);
}

TEST_F(CacheStorageTestbench, UWE) // updates U only when enabled
{
    resetCache();
    writeU(4, 1);

    EXPECT_EQ(top->U, 1);

    top->Set = 6;
    top->eval();
    EXPECT_EQ(top->U, 0);

    top->Set = 4;
    top->UNext = 0;
    top->UWE = 0;
    tick();
    top->eval();
    EXPECT_EQ(top->U, 1);
}

TEST_F(CacheStorageTestbench, Reset) // clears valid and U bits in every set
{
    resetCache();
    writeLine(0, 0, 0x12345, 0xDEADBEEF);
    writeLine(511, 1, 0x23456, 0xCAFEBABE);
    writeU(0, 1);
    writeU(511, 1);

    resetCache();

    for (unsigned int set : {0, 511})
    {
        top->Set = set;
        top->eval();
        EXPECT_EQ(top->V0, 0);
        EXPECT_EQ(top->V1, 0);
        EXPECT_EQ(top->U, 0);
    }
}
