#include <cstdint>
#include <iostream>
#include <limits>
#include <unistd.h>

#include "Vdut.h"
#include "verilated.h"
#include "vbuddy.cpp"

namespace {

void tick(Vdut& top)
{
    top.clk = 0;
    top.eval();
    top.clk = 1;
    top.eval();
    top.clk = 0;
    top.eval();
}

} // namespace

int main(int argc, char** argv)
{
    Verilated::commandArgs(argc, argv);

    if (vbdOpen() != 1) {
        std::cerr << "Could not open Vbuddy; check vbuddy.cfg and the device connection.\n";
        return 1;
    }

    vbdClear();
    vbdHeader("F1 Starting Lights");

    Vdut top;
    top.trigger = 0;
    top.rst = 1;
    for (int i = 0; i < 10; ++i) {
        tick(top);
    }
    top.rst = 0;

    std::uint32_t previous = std::numeric_limits<std::uint32_t>::max();
    std::uint64_t cycle = 0;

    while (!Verilated::gotFinish()) {
        tick(top);
        ++cycle;

        const auto pattern = static_cast<std::uint32_t>(top.a0);
        if (pattern != previous) {
            vbdHex(2, static_cast<int>((pattern >> 4) & 0xF));
            vbdHex(1, static_cast<int>(pattern & 0xF));
            vbdCycle(static_cast<int>(cycle & 0x7FFFFFFF));
            previous = pattern;
            usleep(100000);
        }

        if (vbdGetkey() == 'q') {
            break;
        }
    }

    top.final();
    vbdClose();
    return 0;
}
