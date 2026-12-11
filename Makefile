.DEFAULT_GOAL := all
# Makefile to build and test our pipelined RISC-V CPU
# test runs every asm program in tb/asm through verify.cpp
# f1 and pdf run just one program
# unit runs the testbenches for single modules

clean:
	@rm -rf tb/test_out

all: test unit

test:
	@cd tb && ./doit.sh tests/verify.cpp

f1:
	@cd tb && GTEST_FILTER=CpuTestbench.TestF1Lights ./doit.sh tests/verify.cpp

pdf:
	@cd tb && GTEST_FILTER=CpuTestbench.TestPdf ./doit.sh tests/verify.cpp

unit:
	@cd tb && ./doit.sh tests/hazard_tb.cpp tests/cache_ctrl_tb.cpp tests/perf_counts_tb.cpp tests/btb_tb.cpp tests/ras_tb.cpp tests/top-amat_tb.cpp