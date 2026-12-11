#include "base_testbench.h"

Vdut *top;
VerilatedVcdC *tfp;
unsigned int ticks = 0;

class MainMemoryTestBench : public BaseTestbench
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
};

TEST_F(MainMemoryTestBench, Ready_1_N) // Check that ready comes up after the N cycles have completed
{
    reset(); //Reset the value of counter = 0

    //put a word into the memory
    top-> WE = 1;
    top -> A = 0x1FFFF; //datamem has 17 bits -> Max address.
    top -> WD = 0x12345678;
    tick();
    top-> WE = 0;

    //start the request
    top-> Req = 1;
    top-> eval();

    for (int i =0; i< 4; i++){
        EXPECT_EQ(top-> Ready,0);
        tick();
    }
    EXPECT_EQ(top-> Ready,1);
    EXPECT_EQ(top-> RD, 0x12345678);

    
}

TEST_F(MainMemoryTestBench, Ready_0_NoReq) // Check that Ready stays at 0 if Request is 0
{
    reset(); //Reset the value of counter = 0

    //start the request
    top-> Req = 0;

    for (int i =0; i< 4; i++){ //valid for N_Delay is 4
       
        tick();
        EXPECT_EQ(top-> Ready,0);
    }    
}

TEST_F(MainMemoryTestBench, Reset_Resets_Count) // Check that Rst will reset Ready to 0
{
    reset(); //Reset the value of counter = 0

    //start the request
    top-> Req = 1;
    tick();
    tick();
    tick(); //counter is on 3 currently

    //reset is applied
    top-> rst = 1;
    tick(); //counter goes to 0
    top-> rst =0;

    //loop goes from Count 0-> 4, and ready = 1 at N_Delay = 4
    for (int i =0; i< 4; i++){
        EXPECT_EQ(top-> Ready,0);
        tick();
    }    
    EXPECT_EQ(top-> Ready, 1);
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
