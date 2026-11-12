## control_unit

| Port       | Dir | Width | Description                          |
|------------|-----|-------|--------------------------------------|
| instr      | in  | 32    | Full instruction word                |
| eq         | in  | 1     | ALU equal flag (for bne)             |
| reg_write  | out | 1     | Write enable for register file       |
| alu_src    | out | 1     | 1 = immediate, 0 = register          |
| imm_src    | out | 1     | 0 = I-type, 1 = B-type               |
| alu_ctrl   | out | 3     | ALU operation select                 |
| pc_src     | out | 1     | 1 = take branch                      |

## sign_extend

| Port    | Dir | Width | Description                |
|---------|-----|-------|----------------------------|
| instr   | in  | 32    | Full instruction word      |
| imm_src | in  | 1     | Selects I-type or B-type   |
| imm_ext | out | 32    | Sign-extended immediate    |

## instr_mem

| Port  | Dir | Width | Description          |
|-------|-----|-------|----------------------|
| pc    | in  | 32    | Program counter      |
| instr | out | 32    | Instruction at pc    |
