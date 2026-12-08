#include "base_testbench.h"

unsigned int ticks = 0;

class DatamemTestbench : public BaseTestbench
{
protected:
    void initializeInputs() override
    {
        top->clk = 0;
        top->WE = 0;
        top->word = 0;
        top->A = 0;
        top->WD = 0;
    }

    void writeByte(unsigned int address, unsigned int value)
    {
        // Set inputs while clock is low.
        top->clk = 0;
        top->A = address;
        top->WD = value;
        top->WE = 1;
        top->eval();

        // Writes happen on the rising clock edge.
        top->clk = 1;
        top->eval();

        // Lower the clock and disable writes for the next operation.
        top->clk = 0;
        top->WE = 0;
        top->eval();
    }
};

TEST_F(DatamemTestbench, Sb_Lbu) // writes and reads a byte
{
    writeByte(0x20, 0xAB);

    top->A = 0x20;
    top->word = 0;
    top->eval();

    EXPECT_EQ(top->RD, 0xAB);
}

TEST_F(DatamemTestbench, Lw_LE) // reads four bytes as a little-endian word
{
    writeByte(0x30, 0x11);
    writeByte(0x31, 0x22);
    writeByte(0x32, 0x33);
    writeByte(0x33, 0x44);

    top->A = 0x30;
    top->word = 1;
    top->eval();

    EXPECT_EQ(top->RD, 0x44332211);
}

TEST_F(DatamemTestbench, NoWrite) // WE low prevents a write
{
    writeByte(0x40, 0x5A);

    top->A = 0x40;
    top->WD = 0xFF;
    top->WE = 0;
    top->clk = 1;
    top->eval();

    top->A = 0x40;
    top->word = 0;
    top->eval();

    EXPECT_EQ(top->RD, 0x5A);
}

TEST_F(DatamemTestbench, BoundsCheck) // rejects writes outside the address range
{
    writeByte(0x50, 0x5A);

    top->A = 0x20050;
    top->WD = 0xFF;
    top->WE = 1;
    top->clk = 1;
    top->eval();

    top->A = 0x50;
    top->WE = 0;
    top->word = 0;
    top->eval();

    EXPECT_EQ(top->RD, 0x5A);
}
