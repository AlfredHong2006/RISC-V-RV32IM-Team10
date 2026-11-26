#include <cstdint>
#include <iostream>

#include "Vdut.h"
#include "verilated.h"
#include "vbuddy.cpp"

namespace {
constexpr std::uint64_t kWarmupCycles = 200000;
constexpr std::uint64_t kMaxCycles = 5000000;
constexpr std::uint64_t kCyclesPerBin = 3;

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
    vbdHeader("PDF");

    Vdut top;
    top.trigger = 0;
    top.rst = 1;
    tick(top);
    tick(top);
    top.rst = 0;

    for (std::uint64_t cycle = 0; cycle < kMaxCycles; ++cycle) {
        tick(top);

        if (cycle >= kWarmupCycles &&
            (cycle - kWarmupCycles) % kCyclesPerBin == 0) {
            vbdPlot(static_cast<int>(top.a0), 0, 255);
            vbdCycle(static_cast<int>(cycle));

            if (vbdGetkey() == 'q') {
                break;
            }
        }
    }

    top.final();
    vbdClose();
    return 0;
}