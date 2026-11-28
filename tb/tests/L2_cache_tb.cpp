#include "base_testbench.h"

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

class L2_cacheTestbench : public BaseTestbench
{
protected:
    void initializeInputs() override
    {

        top-> clk=0;
        top-> rst=0;
        top-> Req=0; 
        top->WE=0;
        top->A=0; 
        top->WD=0; 
        top-> MemRD = 0;
        top-> MemReady=0;
        
        // output: RD/Readyy
    }
    void tick()
    {
        top-> clk = 0;
        top-> eval();
        tfp-> dump(ticks++);

        top-> clk = 1;
        top-> eval();
        tfp-> dump(ticks++);
    }

    void reset()
    {
        top-> rst = 1;
        tick();
        top-> rst = 0;
        top-> eval();
    }
    void fill(uint32_t addr, uint32_t word){ // Puts a known word into L2 so a test starts with the address alread ycached.
        //L2 allocates on write.
        top-> WE =1;
        top-> A = addr;
        top-> WD = word;
        tick();
        top->WE=0;
        top-> eval();
    }
};
//reference : A (32)
//Tag (19)
//Set (11)
// Byte (2)
//MemReq = Req && !Hit

//Empty must be fetched from Main
//goes to L2
TEST_F(L2_cacheTestbench, MissThenAHit)
{
    reset();
    //Simulates a miss
    top-> Req=1;
    top->A = 0x00000000;
    top-> eval();
    EXPECT_EQ(top-> MemReq, 1); //not in L2

    //Main memory answer
    top-> MemRD = 0x12345678; //word from memory
    top-> MemReady = 1;
    top -> eval();
    tick();
    top-> MemReady = 0;
    top-> MemRD = 0x11111111;//Different! - Should not appear as RD
    top-> eval();

    EXPECT_EQ(top->RD, 0x12345678); //the word is now in L2!
}

//Write goes stored in L2 cache and sent to Main simultaneously
TEST_F(L2_cacheTestbench, WriteThrough)
{
    reset();
    //Word Write into cache
    top-> WE=1;
    top-> A= 0x00000000;
    top-> WD=0x12345678;
    top-> eval();
    EXPECT_EQ(top-> MemWE, 1); //In main memory!
    
    tick();
    top-> WE =0;

    //read back
    top-> Req = 1;
    top-> MemRD = 0x01010101; //rubbish memory, which would show up on RD if L2 misses
    top-> eval();
    EXPECT_EQ(top-> RD, 0x12345678);//L2
}

TEST_F(L2_cacheTestbench, LRUWorks)
{
    reset();
    //3 addresses in the same set with different tags
    
    fill(0x00000000, 0x11111111); //tag 0, set 0 & Oldest Address
    fill(0x00002000, 0x22222222);//bit 13 is tag: tag 1, set 0

    top-> Req = 1;
    top-> A = 0x00000000; //0x00002000 is the new LRU
    top-> eval();
    tick(); //C=1, UWE=0, U=old
    tick(); //C=2, UWE=1, U=old
    tick(); //C=0, U=New stored
    top->Req = 0;
    top-> eval();

    fill(0x00004000, 0x33333333); // Tag 2, set 0 but the set is full -> Evict 0x0002000

    top-> Req = 1;
    top-> A = 0x00000000;
    top-> eval();
    EXPECT_EQ(top-> MemReq, 0); //L2 has the address
    top-> A = 0x00002000;
    top-> eval();
    EXPECT_EQ(top-> MemReq, 1); //L2 doesn't have the address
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
