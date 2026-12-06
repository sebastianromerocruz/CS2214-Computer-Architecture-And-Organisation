<h2 align=center>Week XIV</h2>

<h1 align=center>Additional Practice Final: Solutions</h1>

---

These are the solutions to the [additional practice final](README.md). Page numbers refer to the [E20 manual](handout-e20-manual.pdf) (printed page = PDF page).

---

## 1. Designing a new instruction (8 points)

Start from what `jals` has to do, then find existing states that already do each piece.

- It has to compute an address from the immediate: `signextend(imm)`.
- It has to write `pc+1` into `$7`.
- It has to put that address into the `pc`.

Walk down the state diagram (§5.2.2, p. 22, and the low-level version on p. 23).

**ID.** The fields `reg1` and `reg2` of `jals` are both `000`, so state 1 loads `A <- R[0]` and `B <- R[0]`. Register `$0` is always 0, so `A` is 0. (State 2 would also work: it loads `A <- R[0]` too, and its `B` goes unused.)

**EXEC.** State 3 computes `aluOut <- A + signExtend7(imm)`, with `aluOp` = add. Since `A` is 0, that is exactly `signextend(imm)`. State 4 would be wrong: it adds `B`, and for state 2 `B` is zero-extended, so a negative immediate would turn into a large positive one.

**MEM.** Nothing is read or written: don't care (state 7 is the empty MEM state).

**WB.** State 13 is the state of `jal`: `R[7] <- pc+1; pc <- aluOut`. That is exactly the two jobs we need, and `aluOut` already holds the target.

| Stage | Behavior |
|---|---|
| IF | state 0 |
| ID | state 1 (state 2 also works) |
| EXEC | state 3, with `aluOp` = add (`aluOut <- A + signExtend7(imm)`, and `A` is 0) |
| MEM | don't care |
| WB | state 13 (`R[7] <- pc+1; pc <- aluOut`) |

The lesson: `jals` is `lw`'s EXEC stage glued to `jal`'s WB stage. No new state is needed.

---

## 2. Writing an E20 program (12 points)

Plan the loop before writing it:

1. Keep an index `i` in a register. The cells are at `first + i` and `second + i`, which `lw` and `sw` can address directly as `first($1)` and `second($1)`, because the labels fit in the 7-bit immediate (the question promises they are between 0 and 63).
2. Load `first[i]`. If it is zero, we reached the terminator: stop. (Both arrays are the same length, so checking one is enough, and the data are positive, so a zero can only be the terminator.)
3. Load `second[i]`. Compare them with `slt`. If `first[i] < second[i]`, swap them; otherwise they are already in the right order.
4. Increment `i`, and go around again.

```
        movi $1, 0              # i = 0
loop:   lw   $2, first($1)      # x = first[i]
        jeq  $2, $0, done       # x == 0: end of the arrays
        lw   $3, second($1)     # y = second[i]
        slt  $4, $2, $3         # $4 = 1 if x < y
        jeq  $4, $0, next       # x >= y: already in order
        sw   $3, first($1)      # first[i]  = y (the larger)
        sw   $2, second($1)     # second[i] = x (the smaller)
next:   addi $1, $1, 1          # i++
        j    loop
done:   halt
```

Check it with the example `first = 4 9 2 0` and `second = 7 1 8 0`:

| `i` | `x` | `y` | `x < y`? | action |
|:-:|:-:|:-:|:-:|---|
| 0 | 4 | 7 | yes | swap: `first[0] = 7`, `second[0] = 4` |
| 1 | 9 | 1 | no | leave |
| 2 | 2 | 8 | yes | swap: `first[2] = 8`, `second[2] = 2` |
| 3 | 0 | | | `jeq` to `done`, halt |

That gives `first = 7 9 8 0` and `second = 4 1 2 0`, as required. When `x == y`, `slt` gives 0, so we skip the swap, and nothing would change anyway.

Common mistakes: forgetting that both stores must happen (writing only `first` destroys `x` when `$2` is overwritten, which is why both values are in registers first); using `slt` backwards (`slt $4, $3, $2` would put the *smaller* number in `first`); writing `halt` before the data without the `done` label; and jumping to a number instead of a label.

---

## 3. Broken multicycle processors (8 points)

Both parts are a search through the low-level state diagram on p. 23: find every state that needs the stuck line to be 1 or 2, because those states are the ones the broken line cannot serve. Every instruction that passes through such a state is broken. States that need the line at 0, or do not use it, are unaffected.

### (a) `WEreg` stuck at 0 (4 points)

The states with `WEreg = 1` are the ones that write a register:

| State | `WEreg` | Instructions |
|:-:|:-:|---|
| 8 | 1 | `lw` |
| 10 | 1 | `addi`, `slti` |
| 13 | 1 | `jal` (writes `$7`) |
| 14 | 1 | `add`, `sub`, `and`, `or`, `slt` |

**Broken:** `lw`, `addi`, `slti`, `jal`, `add`, `sub`, `and`, `or`, `slt` (and so `movi`, which is `addi $r, $0, imm`).

**Still working:** `sw`, `jeq`, `j`, `jr` (and `halt`, which is a jump to itself). None of them writes a register.

### (b) `MUXtgt` stuck at 0 (4 points)

`MUXtgt` only appears in states that write a register, and its value says what is written:

| State | `MUXtgt` | Instructions | Works if stuck at 0? |
|:-:|:-:|---|---|
| 8 | 1 | `lw` | no |
| 10 | 0 | `addi`, `slti` | yes |
| 13 | 2 | `jal` | no |
| 14 | 0 | `add`, `sub`, `and`, `or`, `slt` | yes |

**Broken:** `lw` and `jal`. The `lw` would write `aluOut` (the address) instead of the loaded data, and `jal` would write `aluOut` instead of `pc+1`. Everything else still works.

---

## 4. CPI and execution time (8 points)

### (a) The CPI (4 points)

CPI is a weighted average: each class's cycles times that class's share of the instructions.

```
CPI = (0.55 × 5) + (0.30 × 14) + (0.15 × 8)
    = 2.75 + 4.2 + 1.2
    = 8.15
```

### (b) The time (4 points)

Time is instructions times CPI, divided by the clock rate (cycles per second). The clock is 4 MHz, which is 4 × 10<sup>6</sup> cycles per second.

```
time = (2,000,000 × 8.15) / (4 × 10^6)
     = 16,300,000 cycles / 4,000,000 cycles per second
     = 4.075 seconds
```

---

## 5. Pipeline hazards (14 points)

### (a) The hazards (6 points)

A read-after-write conflict is an instruction reading a register that an earlier instruction in the program writes. Scan each instruction's sources:

| Reader | Source | Writer | Conflict |
|:-:|:-:|:-:|---|
| b `add $4,$3,$3` | `$3` | a `lw $3` | **a → b on `$3`** |
| d `sub $5,$4,$1` | `$4` | b `add $4` | **b → d on `$4`** |
| d `sub $5,$4,$1` | `$1` | c `movi $1` | **c → d on `$1`** |
| e `sw $5, x($0)` | `$5` | d `sub $5` | **d → e on `$5`** |

Instructions `a` and `e` also both touch the memory cell `x`, but `a` only reads it and `e` writes it later. That is a write-after-read, not a RAW, and it is no hazard on an in-order pipeline anyway. (`lw $3, x($0)` reads `$0`, but nothing writes `$0`.) So there are four hazards.

### (b) The table (8 points)

The rule for the stalls: a dependent instruction cannot do its ID until the cycle **after** the writer's WB. While it waits, it stays in IF and bubbles flow down behind the stage ahead of it.

- `a`: IF 1, ID 2, EX 3, MEM 4, WB 5.
- `b` needs `$3`: its ID is cycle 6. It is held in IF during cycles 2 to 5. Then EX 7, MEM 8, WB 9.
- `c` is independent: IF 6, ID 7, EX 8, MEM 9, WB 10.
- `d` needs `$4` (written at WB 9) and `$1` (written at WB 10). The later one wins: its ID is cycle 11. Note that the `$4` conflict alone would have allowed ID in 10; it is `c`'s write that costs the extra cycle. Then EX 12, MEM 13, WB 14.
- `e` needs `$5` (written at WB 14): ID 15, EX 16, MEM 17, WB 18.

| Time | IF | ID | EX | MEM | WB |
|:-:|:-:|:-:|:-:|:-:|:-:|
| 1 | a | | | | |
| 2 | b | a | | | |
| 3 | b | | a | | |
| 4 | b | | | a | |
| 5 | b | | | | a |
| 6 | c | b | | | |
| 7 | d | c | b | | |
| 8 | d | | c | b | |
| 9 | d | | | c | b |
| 10 | d | | | | c |
| 11 | e | d | | | |
| 12 | e | | d | | |
| 13 | e | | | d | |
| 14 | e | | | | d |
| 15 | | e | | | |
| 16 | | | e | | |
| 17 | | | | e | |
| 18 | | | | | e |

Rows 19 and 20 stay empty. The whole sequence finishes in 18 cycles, against 9 for five instructions with no hazards: nine of the cycles are stalls.

---

## 6. Caches (16 points)

First the address splits. With 10-bit addresses and one-byte cells:

| Cache | Offset | Index | Tag |
|---|:-:|:-:|:-:|
| L1: blocksize 2, direct-mapped, 8 rows | 1 bit (2 cells) | 3 bits (8 rows) | 10 − 1 − 3 = 6 bits |
| L2: blocksize 4, fully associative | 2 bits (4 cells) | 0 bits (no sets) | 10 − 2 = 8 bits |

A fully associative cache has no index at all: any block can go in any slot, so the whole block number is the tag.

### (a) L1 size (3 points)

Each row holds a valid bit, a tag, and a block of data (2 cells of 8 bits).

```
8 rows × (1 + 6 + 2×8) = 8 × 23 = 184 bits
```

### (b) L2 size (3 points)

Each of the four blocks holds a valid bit, an 8-bit tag, and 4 cells of data.

```
4 blocks × (1 + 8 + 4×8) = 4 × 41 = 164 bits
```

### (c) The trace (10 points)

Work out the block number of every address for each cache: L1 block = address ÷ 2, and its row is that block mod 8; L2 block = address ÷ 4.

| Address | L1 block | L1 row | L2 block |
|:-:|:-:|:-:|:-:|
| 25 | 12 | 4 | 6 |
| 24 | 12 | 4 | 6 |
| 9 | 4 | 4 | 2 |
| 26 | 13 | 5 | 6 |
| 25 | 12 | 4 | 6 |
| 40 | 20 | 4 | 10 |
| 0 | 0 | 0 | 0 |
| 17 | 8 | 0 | 4 |

Follow each cache's state, and remember that L2 is only touched on an L1 miss.

| Address | L1 action | L1 state afterwards | L2 action | L2 contents (oldest to newest) |
|:-:|---|---|---|---|
| 25 | miss | row 4 = block 12 | miss | 6 |
| 24 | **hit** (same block 12) | unchanged | none | 6 |
| 9 | miss with eviction (row 4 held block 12) | row 4 = block 4 | miss | 6, 2 |
| 26 | miss (row 5 empty; block 13 is a different block from 12, though 24 and 26 are close) | row 5 = block 13 | **hit** (block 6) | 2, 6 |
| 25 | miss with eviction (row 4 held block 4) | row 4 = block 12 | hit (block 6) | 2, 6 |
| 40 | miss with eviction (row 4 held block 12) | row 4 = block 20 | miss | 2, 6, 10 |
| 0 | miss (row 0 empty) | row 0 = block 0 | miss | 2, 6, 10, 0 |
| 17 | miss with eviction (row 0 held block 0) | row 0 = block 8 | miss with eviction (full; the oldest is block 2) | 6, 10, 0, 4 |

The final answer:

| Address | L1 action | L2 action |
|:-:|---|---|
| 25 | miss | miss |
| 24 | hit | none |
| 9 | miss with eviction | miss |
| 26 | miss | hit |
| 25 | miss with eviction | hit |
| 40 | miss with eviction | miss |
| 0 | miss | miss |
| 17 | miss with eviction | miss with eviction |

Three traps to check you caught: address 24 hits because 24 and 25 share a two-cell block; address 26 does *not*, because the block size is only 2; and the L2 hit on the second `25` also counts as a use of block 6, which is what keeps block 6 safe when block 2 is chosen as the eviction victim on the last read.

---

## 7. Reading and writing x86 (12 points)

### (a) The final string (3 points)

The loop visits each byte of the string and adds `cl` to it, where `cl` counts 0, 1, 2, 3, 4 as it goes. It stops when it meets the 0 terminator. In ASCII:

| Position | Original | Code | Plus `cl` | New code | New |
|:-:|:-:|:-:|:-:|:-:|:-:|
| 0 | `H` | 72 | 0 | 72 | `H` |
| 1 | `d` | 100 | 1 | 101 | `e` |
| 2 | `j` | 106 | 2 | 108 | `l` |
| 3 | `i` | 105 | 3 | 108 | `l` |
| 4 | `k` | 107 | 4 | 111 | `o` |

The final string is **`Hello`**.

### (b) The final registers (3 points)

`cl` is increased once per character processed, so after five characters it is **5**. `eax` moved forward one byte per character, so it holds **`msg + 5`**, the address of the 0 terminator. (The `cmp` found the 0 and jumped out before `cl` or `eax` changed again.)

### (c) Printing and exiting (6 points)

From the system call reference: `sys_write` is number 4, with `ebx` = the file descriptor, `ecx` = the buffer address, `edx` = the number of bytes; `sys_exit` is number 1, with `ebx` = the exit code.

```nasm
fin:
        mov eax, 4          ; sys_write
        mov ebx, 1          ; stdout
        mov ecx, msg        ; the buffer: the string's address
        mov edx, 5          ; "Hello" is five bytes
        int 0x80

        mov eax, 1          ; sys_exit
        mov ebx, 0          ; exit code zero
        int 0x80
```

Notes: `eax` has to be reloaded, because the loop left the address of the string in it. Likewise `ebx` held a character (`bl`) and must be set to 1. The system call needs the *address* of the string in `ecx` (`msg`, not `[msg]`), and a byte count, since `sys_write` does not look for the terminator. Without the exit call, execution would run past the end of the code.

---

## 8. Virtual memory (14 points)

Start with the geometry. A page is 8 bytes, so the offset is 3 bits. A 7-bit virtual address leaves 7 − 3 = 4 bits for the virtual page number, so there are 2<sup>4</sup> = 16 virtual pages (as the table shows). A 6-bit physical address leaves 6 − 3 = 3 bits for the physical page number, so there are 8 physical pages.

### (a) Page table size (4 points)

Each of the 16 entries stores a valid bit, a dirty bit, a protect bit, and a 3-bit physical page number. The virtual page number is the index, so it is not stored.

```
16 entries × (1 + 1 + 1 + 3) = 16 × 6 = 96 bits
```

### (b) The table (10 points)

For each access: virtual page = address ÷ 8 and offset = address mod 8. If `V` is 0, it is a page fault, and we stop. Otherwise the physical address is physical page × 8 + offset. A write to a page with `P` = 1 is a protection fault.

| Action | Address | Page, offset | `V` | `P` | Physical page | Physical address |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| READ | 19 | 2, 3 | 1 | 0 | 4 | 4 × 8 + 3 = 35 |
| READ | 52 | 6, 4 | 1 | 0 | 2 | 2 × 8 + 4 = 20 |
| WRITE | 9 | 1, 1 | **0** | | | page fault |
| WRITE | 41 | 5, 1 | 1 | **1** | 0 | 0 × 8 + 1 = 1 |
| READ | 60 | 7, 4 | **0** | | | page fault |
| READ | 100 | 12, 4 | 1 | 1 | 3 | 3 × 8 + 4 = 28 |
| WRITE | 83 | 10, 3 | 1 | 0 | 6 | 6 × 8 + 3 = 51 |

The final answer:

| Action | Virtual address | Page fault? | Physical address | Protection fault? |
|---|:-:|:-:|:-:|:-:|
| READ | 19 | N | 35 | N |
| READ | 52 | N | 20 | N |
| WRITE | 9 | Y | | |
| WRITE | 41 | N | 1 | **Y** |
| READ | 60 | Y | | |
| READ | 100 | N | 28 | N |
| WRITE | 83 | N | 51 | N |

Traps: virtual page 7 has `D` = 1 but `V` = 0, and only `V` decides a page fault. The write to address 41 is a protection fault because page 5 has `P` = 1 (the translation itself still succeeds, to physical address 1, which is why the physical address column is filled in). Reading page 12, which also has `P` = 1, is fine: protection only blocks writes.

---

## 9. Endianness (8 points)

Draw memory one byte at a time, starting at address `0x200`, and apply the two stores in order. The second store overwrites two of the bytes written by the first.

**Big-endian** (the most significant byte goes at the lowest address):

| Address | 0x200 | 0x201 | 0x202 | 0x203 | 0x204 | 0x205 | 0x206 | 0x207 |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| after `sw 0x200, r1` (`12345678`) | 12 | 34 | 56 | 78 | | | | |
| after `sw 0x202, r2` (`9abcdef0`) | 12 | 34 | **9a** | **bc** | **de** | **f0** | | |

**Little-endian** (the least significant byte goes at the lowest address):

| Address | 0x200 | 0x201 | 0x202 | 0x203 | 0x204 | 0x205 | 0x206 | 0x207 |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| after `sw 0x200, r1` | 78 | 56 | 34 | 12 | | | | |
| after `sw 0x202, r2` | 78 | 56 | **f0** | **de** | **bc** | **9a** | | |

### (a) `r6`, big-endian

`lw 0x200` reads bytes `0x200` to `0x203`, which are `12 34 9a bc`, with the lowest address most significant: **`0x12349abc`**.

### (b) `r6`, little-endian

The same four addresses hold `78 56 f0 de`, and now the *highest* address is most significant, so we read them backwards: **`0xdef05678`**.

### (c) `r7`, big-endian

`lw 0x204` reads bytes `0x204` to `0x207`. Only the first two were written: `de f0`. Bytes `0x206` and `0x207` were never stored, so they are unknown. The value is **`0xdef0????`**: it **cannot be determined** from the data given. Only the top 16 bits are known.

### (d) `r7`, little-endian

The bytes are `bc 9a ?? ??`, and the highest addresses are the most significant, so the unknown bytes are at the top: **`0x????9abc`**. Again it **cannot be fully determined**: only the bottom 16 bits are known.

---

## Scoring yourself

Give yourself full marks only if you showed the work the question asked for. The real exam says "show your work" and "unreduced arithmetic expression" in the questions on CPI, cache sizes, and page-table sizes, and a bare number gets little credit. If you lost the most points on questions 1 and 3, reread §5.2.2 and §5.2.3 of the manual; on 5 and 6, reread the pipelining and caching lecture notes; on 2 and 7, go back to the recitation programs, since those two questions are the ones that ask you to write code from nothing.
