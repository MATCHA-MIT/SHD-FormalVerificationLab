#include "Vtop.h"
#include <format>
#include <fstream>
#include <iostream>
#include <vector>
#include <verilated.h>
#include <verilated_vcd_c.h>

int main(int argc, char **argv) {
	Verilated::commandArgs(argc, argv);
	Verilated::traceEverOn(true);

	// Parse arguments
	std::string imem_file = "imem.bin";
	std::string vcd_file = "top.vcd";
	int priv_init = 3; // Machine mode
	int max_cycles = 1000;

	for (int i = 1; i < argc; i++) {
		if (std::string(argv[i]) == "--imem" && i + 1 < argc)
			imem_file = argv[++i];
		else if (std::string(argv[i]) == "--vcd" && i + 1 < argc)
			vcd_file = argv[++i];
		else if (std::string(argv[i]) == "--priv" && i + 1 < argc)
			priv_init = std::atoi(argv[++i]) & 0x3;
		else if (std::string(argv[i]) == "--cycles" && i + 1 < argc)
			max_cycles = std::atoi(argv[++i]);
	}

	// Read instruction memory data
	std::ifstream imem(imem_file, std::ios::binary);
	if (!imem) {
		std::cerr << "Error: Could not open " << imem_file << std::endl;
		return 1;
	}

	std::vector<uint32_t> imem_data;
	uint32_t word;
	while (imem.read(reinterpret_cast<char *>(&word), sizeof(word)))
		imem_data.push_back(word);
	imem.close();

	if (imem_data.empty()) {
		std::cerr << "Error: Empty instruction memory" << std::endl;
		return 1;
	}

	std::cout << std::format("Loaded {} instructions from {}", imem_data.size(), imem_file) << std::endl;

	// Instantiate design
	Vtop *top = new Vtop;
	VerilatedVcdC *tfp = new VerilatedVcdC;
	top->trace(tfp, 99);
	tfp->open(vcd_file.c_str());

	// Set initial privilege level
	top->priv_init = priv_init;

	// Set imem_init_data
	int imem_init_size = imem_data.size();
	int imem_arr_size = sizeof(top->imem_init_data) / sizeof(top->imem_init_data[0]);
	if (imem_init_size > imem_arr_size) {
		std::cerr << "Warning: imem_data has more than " << imem_arr_size << " words; truncating." << std::endl;
		imem_init_size = imem_arr_size;
	}
	for (size_t i = 0; i < imem_init_size; i++)
		top->imem_init_data[i] = imem_data[i];
	for (size_t i = imem_init_size; i < imem_arr_size; i++)
		top->imem_init_data[i] = 0;

	int time_counter = 0;
	constexpr int time_unit = 2;
	top->clock = 0;
	top->eval();
	tfp->dump(time_counter += time_unit);

	// Reset
	top->reset = 1;
	top->clock = 1;
	top->eval();
	tfp->dump(time_counter += time_unit);

	top->clock = 0;
	top->eval();
	tfp->dump(time_counter += time_unit);

#ifndef SIMULATION_NO_SPEC
	bool spec_step = true;
#endif
	// Simulation loop
	for (int cycle = 1; cycle <= max_cycles; cycle++) {
		// Positive edge
		top->clock = 1;
		top->eval();
		if (top->reset) {
			top->reset = 0; // End reset after first posedge
			top->eval();
		}
		tfp->dump(time_counter += time_unit);

#ifndef SIMULATION_NO_SPEC
		// Check for commits and print - access public signals
		if (top->spec_commit_valid && spec_step) {
#ifndef SIMULATION
			std::cout << std::format("[Cycle {:2}] SPEC COMMIT: commit counter = {:02d}, PC = 0x{:08x}\n",
									 cycle, top->spec_commit_cnt, top->spec_commit_pc);
#else
			std::cout << std::format("[Cycle {:2}] SPEC COMMIT: PC = 0x{:08x}\n",
									 cycle, top->spec_commit_pc);
#endif

			std::cout << "  Registers:";
			for (int i = 0; i < 32; i++) {
				if (i % 8 == 0) std::cout << "\n    ";
				uint32_t reg_val = ((uint32_t *) top->spec_registers)[31 - i];
				std::cout << std::format("x{:02}=0x{:08x} ", i, reg_val);
			}
			std::cout << std::endl;
		}
		spec_step = top->spec_step;
#endif
#ifndef SIMULATION_NO_IMPL
		if (top->impl_commit_valid) {
#ifndef SIMULATION
			std::cout << std::format("[Cycle {:2}] IMPL COMMIT: commit counter = {:02d}, PC = 0x{:08x}\n",
									 cycle, top->impl_commit_cnt, top->impl_commit_pc);
#else
			std::cout << std::format("[Cycle {:2}] IMPL COMMIT: PC = 0x{:08x}\n",
									 cycle, top->impl_commit_pc);
#endif
			std::cout << "  Registers:";
			for (int i = 0; i < 32; i++) {
				if (i % 8 == 0) std::cout << "\n    ";
				uint32_t reg_val = ((uint32_t *) top->impl_registers)[31 - i];
				std::cout << std::format("x{:02}=0x{:08x} ", i, reg_val);
			}
			std::cout << std::endl;
		}
#endif
		// Negative edge
		top->clock = 0;
		top->eval();
		tfp->dump(time_counter += time_unit);
	}

	tfp->close();
	delete top;
	delete tfp;

	std::cout << "Simulation completed. VCD written to " << vcd_file << std::endl;
	return 0;
}
