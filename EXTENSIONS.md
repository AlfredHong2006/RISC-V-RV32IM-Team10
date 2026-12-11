# Extensions

This file lists the extensions we are doing, who is doing each one, and where to find its write-up.

## Extensions from the brief

| Extension | What it is | Owner | Branch | Status |
|-----------|------------|-------|--------|--------|
| Data cache | Set-associative data cache on the pipelined CPU | Alfred, Ojas, Ridhima | `Cache` | Done |
| Full RV32I | All RV32I base instructions except FENCE, ECALL/EBREAK and CSR | TBD | TBD | Not started |

## Other extensions

The brief also allows "any extensions". Add a row here for each one we take on.

| Extension | What it is | Owner | Branch | README | Status |
|-----------|------------|-------|--------|--------|--------|
| M extension | Multiply and divide instructions (MUL, MULH, MULHSU, MULHU, DIV, DIVU, REM, REMU) | Alfred | `M-Extension` | `docs/extensions/M-Extension_README.md` | In progress |
| Branch predictor | 2-bit branch history table (BHT), branch target buffer (BTB) and return-address stack (RAS) to cut branch and jump penalties | Ojas | `Branch-Predictor` | `docs/extensions/Branch-Predictor_README.md` | In progress |
| Instruction cache | Instruction cache with a next-line prefetcher | Ojas | `Instruction-Cache` | `docs/extensions/Instruction-Cache_README.md` | In progress |
| Performance counters | Counters for cycles and instructions (CPI), branch mispredictions and cache hit rates | Ojas | `Performance-Counters` | `docs/extensions/Performance-Counters_README.md` | In progress |

## How we work on extensions

1. Each extension gets its own branch created from `Extensions`:
   ```
   git switch Extensions
   git pull
   git switch -c <ExtensionName>
   git push -u origin <ExtensionName>
   ```
2. On that branch, write up the extension in `docs/extensions/<ExtensionName>_README.md`. It should say what the extension does, how it is designed, how it was tested, and who wrote what.
3. Only edit your own `<ExtensionName>_README.md`. Since every README is a separate file, they all merge into `Extensions` without conflicts.
4. Only the owner of this file edits `EXTENSIONS.md`. Ask them to add your row and a link to your README.
5. Merge `Extensions` into your branch often (`git merge Extensions`), so conflicts in shared files like `top.sv` and `control.sv` stay small.
6. When the extension is finished and tested, open a pull request into `Extensions` and get someone else to review it.

## Main documentation the brief says we should include

- The root `README.md` must explain how to find our work on every branch or tag we want assessed. Each extension branch needs to be listed there.
- `rtl/README.md` must list who wrote which module or file. Add your files there when your extension is merged.
