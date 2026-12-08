<h2 align=center>Week XIV</h2>

<h1 align=center>Extra Practice: Solutions</h1>

---

The answer matters less than the road to it, so each of these starts with where to look and what to try first. If you got something wrong, find the first step where your reasoning and this one part ways.

<br>

## 1. Cache detective

Where to start: a hit is the most informative thing in the table, because it can only happen if an earlier access already brought that block in.

The block size is a power of two and the cache holds 32 cells, so the candidates are 1, 2, 4, 8, 16 and 32. We knock them out one observation at a time. A cell's block number is its address divided by the block size, dropping the remainder.

15 hits right after 12, so 12 and 15 share a block. With 1 or 2 cells per block they don't (12 ÷ 2 = 6, but 15 ÷ 2 = 7), so both are out.

Next, 11 misses. With 8 cells per block, 11 and 12 are both in block 1, so 11 should have hit unless something in between evicted it. The only new block in between holds address 16, which is block 2 and goes in a different row. So 8 is out, and 16 goes the same way (11 and 12 are both in block 0, and 16 lands in the other row).

With 32 cells per block, 16 would be in the same block as 12 and would have hit. It missed, so 32 is out.

That leaves **4 cells per block**, and 32 ÷ 4 = **8 rows**. It's worth running all six accesses through your answer to make sure none contradicts it.

For the last access, work out where 12 and 44 live. Address 12 is block 3, row 3. Address 44 is block 11, and 11 mod 8 is also row 3. A direct-mapped row holds one block, so 44 threw 12's block out.

With 2-way associativity the 8 blocks are grouped into 4 sets. Blocks 3 and 11 are both in set 3 (3 mod 4 and 11 mod 4), but a set now has two places, so both stay and **the last access hits**.

<br>

## 2. Bug hunt

Where to start: read the program against what it claims to do, one stage at a time (set up, loop, print, exit), and ask of every line "how big is this?" and "is this an address or a value?". Those two questions catch most x86 bugs.

In `cmp [esi], ' '`, the brackets say "go to memory" but nothing says how many bytes to compare. A register would settle it, but neither operand is one, so the assembler refuses. Write `cmp byte [esi], ' '`.

`add esi, 4` is the habit you pick up from dword arrays. This is a string, where each character is 1 byte, so the loop checks only every fourth character and wanders 52 bytes forward through a 13-byte message. Write `add esi, 1`.

`mov ecx, [msg]` has brackets that shouldn't be there. The system call wants the address of the text, and this hands it the first four characters instead. Linux treats those as an address, finds nothing it can read there, and prints nothing. Write `mov ecx, msg`.

At the very end, `eax` and `ebx` are set up for `exit` but nothing asks the kernel to do it. Without a second `int 80h`, the processor carries on into whatever bytes come next and will most likely crash.

The fixed program prints `so_close_now`.

<br>

## 3. Memory dump

Where to start: split the loaded value into bytes and find each one in the table. `0x0BADF00D` is `0B AD F0 0D`.

The most significant byte, `0B`, sits at `0x43`, the highest address, and the least significant, `0D`, at `0x40`, the lowest. Little end first means **little-endian**.

A 16-bit load from `0x41` picks up two bytes, `F0` at `0x41` and `AD` at `0x42`. The byte at the higher address is the more significant one, so we write it first: **`0xADF0`**. Starting at an odd address changes nothing about the rule.

Storing `FF` at `0x43` replaces `0B`, which we already identified as the most significant byte. Everything else stays put: **`0xFFADF00D`**.

<br>

## 4. Fault finding

Where to start: don't go through the control lines one at a time. Instead, find what the broken instructions have in common that the healthy ones don't, then look at that spot in the state diagrams (manual section 5.2).

In the first processor the failures are `addi`, `slti`, `lw` and `sw`. On the high-level diagram, those are exactly the instructions that use state 3, and `add`, `jeq`, `jr` and `j` all use state 4. The low-level diagram shows the difference between the two states: `MUXalu` is 0 in state 3 and 1 in state 4. So the line is **`MUXalu`, stuck at 1**, and instructions that wanted the immediate get register `B` instead.

In the second, only memory instructions fail, and the symptom names the culprit: they use the address of the instruction itself. The circuit diagram shows two possible memory addresses, picked by `MUXaddr`, which chooses the `pc` for fetching (1) or `aluOut` for data (0). So it is **`MUXaddr`, stuck at 1**. The `pc` isn't updated until writeback, so during MEM it still points at the current instruction.

In the third, jumps fail but nothing else does. `j` and `jr` write back in state 12, `jal` in state 13, and both states set `MUXpc` to 0, taking the new `pc` from `aluOut`. Every other writeback state sets it to 1, taking the `pc` from the adder. So it is **`MUXpc`, stuck at 1**. `jeq` survives because it uses the adder too.

<br>

## 5. Shuffle the deck

Where to start: write down who depends on whom. `b` reads `$1`, written by `a`. `d` reads `$3`, written by `c`. Nothing else depends on anything.

With no forwarding, a reader can't do ID until the cycle after the writer's WB. As written:

| Instruction | ID | WB | Why |
|:-:|:-:|:-:|---|
| a | 2 | 5 | nothing to wait for |
| b | 6 | 9 | waits for `a`'s WB in cycle 5 |
| c | 7 | 10 | follows `b` |
| d | 11 | 14 | waits for `c`'s WB in cycle 10 |
| e | 12 | 15 | follows `d` |
| f | 13 | 16 | follows `e` |

So **16 cycles**.

To reorder, put the producers first and fill the gap before each reader with instructions that don't care. In `a, c, e, f, b, d`, `b` reaches ID in cycle 6, just after `a` writes back in cycle 5, and `d` reaches ID in cycle 7, just after `c` writes back in cycle 6. No stalls at all: **10 cycles**. Six instructions can't do better than 6 + 4, so we know we're done. Other orders reach 10 too.

<br>

## 6. Page table detective

Where to start: split the address before looking at any data. A 16-byte page needs 4 offset bits, and 4 bits is exactly one hex digit.

Virtual addresses are 8 bits, so 4 bits remain for the virtual page number, which means **16 entries**. Physical addresses are 6 bits, leaving **2 bits** of physical page number.

Now each observation splits neatly. In `0x25` → `0x35`, the last digit (the offset) stays 5, and the page number goes from 2 to 3. The offset never changes in translation, which is a handy check. Doing the same for the others:

| Virtual page | Physical page |
|:-:|:-:|
| 2 | 3 |
| 7 | 0 |
| 12 (hex `C`) | 1 |

To go backwards from physical `0x3C`, split it the same way: physical page 3, offset `C`. Virtual page 2 maps to physical page 3, so the answer is **`0x2C`**.

Virtual `0x30` is page 3, offset 0. We have never seen virtual page 3, so **we can't tell**. It is tempting to say that it follows `0x2F`, but neighbouring virtual pages can live anywhere in physical memory.

<br>

## 7. A wrong turn

Where to start: look up what state 14 does, then ask what each part of it means for an instruction it was never designed for.

State 14 is the writeback for `add` and friends: `R[reg3] <- aluOut`. The sum is still correct, because EXEC ran properly, so the only question is which register gets it. For an R-type instruction, `reg3` is bits 6 to 4. In `addi` those bits aren't a register at all: they're the top three bits of the 7-bit immediate.

So write the immediate in binary and read off the top three bits.

35 is `010 0011`. The top bits are `010`, which is 2, so `$1 + 35` lands in **`$2`**, and `$4` is left alone.

5 is `000 0101`. The top bits are `000`, so the result goes to `$0`, which ignores writes. **Nothing happens** except that the `pc` moves on.

<br>

## 8. Head count

Where to start: say the loop in words. Walk along the array, stop at the zero, add one to a counter whenever the value is big enough, and save the counter at the end. That needs an index (`$1`), the current value (`$2`), a yes/no answer (`$3`) and the count (`$4`).

The one wrinkle is that E20 has "less than" but no "greater than". Flip the question: a value is greater than 20 exactly when it is not less than 21. So `slti $3, $2, 21` gives 0 for the values we want.

```
        movi $1, 0              # index
        movi $4, 0              # count
loop:   lw   $2, data($1)
        jeq  $2, $0, done       # zero ends the array
        slti $3, $2, 21         # $3 = 1 if the value is 20 or less
        jeq  $3, $0, big        # 0 means greater than 20
        j    next
big:    addi $4, $4, 1
next:   addi $1, $1, 1
        j    loop
done:   sw   $4, count($0)
        halt
count:  .fill 0
```

Test it with values on both sides of the line, including 20 and 21. That is where off-by-one mistakes hide.

<br>

## 9. Faster or fancier?

Where to start: CPI alone can't compare machines with different clocks. What we care about is time per instruction, which is CPI ÷ clock rate.

The average CPI weights each class by its share. For A it is 0.60 × 4 + 0.25 × 8 + 0.15 × 6 = 5.3, so each instruction takes 5.3 ÷ 2 GHz = 2.65 ns.

For B only the memory cycles change: 0.60 × 4 + 0.25 × 5 + 0.15 × 6 = 4.55, or 4.55 ÷ 1.8 GHz ≈ 2.53 ns. Both run the same number of instructions, so **B is faster**, by about 5%.

The second part runs the same formula backwards. Call the memory share m. Shares add to 1 and branches take 0.15, so ALU gets 0.85 − m. Then:

4(0.85 − m) + 8m + 6(0.15) = 6

4.3 + 4m = 6

m = **0.425**, or 42.5%

<br>

## 10. From the bits up

Where to start: turn each hex word into 16 bits. The top three bits are the opcode, which tells you how to slice up the rest (manual section 3).

Take `8087`, which is `1000 0000 1000 0111`. The opcode `100` is `lw`, so we slice it as `100 | 000 | 001 | 0000111`: address register `$0`, destination `$1`, immediate 7. Take `0534`, which is `0000 0101 0011 0100`. The opcode `000` means three registers: `000 | 001 | 010 | 011 | 0100`, and the final `0100` says `slt`.

| Word | Fields | Instruction |
|---|---|---|
| `8087` | `100 000 001 0000111` | `lw $1, 7($0)` |
| `8108` | `100 000 010 0001000` | `lw $2, 8($0)` |
| `0534` | `000 001 010 011 0100` | `slt $3, $1, $2` |
| `CC01` | `110 011 000 0000001` | `jeq $3, $0, 1` |
| `0810` | `000 010 000 001 0000` | `add $1, $2, $0` |
| `A089` | `101 000 001 0001001` | `sw $1, 9($0)` |
| `4006` | `010 0000000000110` | `j 6` (halt) |

Watch the `jeq`: its immediate counts from the next instruction, so from address 3 it jumps to 3 + 1 + 1 = 5.

Now trace it. `$1` is 13 and `$2` is 29. Since 13 < 29, `$3` is 1, the `jeq` doesn't jump, and `$1` becomes 29. Cell 9 gets **29**. If `$1` had not been smaller, we would have skipped the copy and stored `$1`. Either way, the program **stores the larger of cells 7 and 8 in cell 9**.

With `FFFF` and `0001`, cell 9 gets **`FFFF`**. In two's complement `FFFF` is -1, so you might expect 1 to win, but section 3.1.5 says `slt` compares unsigned numbers, and there `FFFF` is 65535.

<br>

## 11. Below zero

Where to start: the same shape as any array loop. You need a pointer and a counter, and you can choose the counter cleverly: `exit` takes its status from `ebx`, so count in `ebx` and there is nothing to move at the end. Each element is a dword, so the pointer steps by 4.

```nasm
section .text
global _start
_start:
        mov esi, temps
        mov ebx, 0              ; count, and later the exit status
top:
        mov eax, [esi]
        cmp eax, 0
        je fin                  ; zero ends the list
        jg next                 ; signed: positive, don't count it
        add ebx, 1
next:
        add esi, 4
        jmp top
fin:
        mov eax, 1
        int 80h
```

One `cmp` serves both jumps, because jumping doesn't change the flags. The list has two negative values, so the exit status is **2**.

With `ja` the status is **0**. `ja` reads the same bits as unsigned, where -7 and -1 have their top bit set and so are enormous numbers. They count as "above zero" and get skipped along with the positives.

<br>

## 12. Two arrays, one cache

Where to start: turn array elements into addresses, then addresses into block numbers. `A[0]` to `A[7]` are addresses 0 to 7, which are blocks 0 and 1. `B[0]` to `B[7]` are addresses 16 to 23, which are blocks 4 and 5.

A 16-cell cache with 4-cell blocks holds 4 blocks. Direct-mapped, that is 4 rows, and the row is the block number mod 4. Blocks 0 and 4 both go to row 0, and blocks 1 and 5 both go to row 1. Since the loop alternates `A`, `B`, `A`, `B`, each read evicts the block the next-but-one read needs. The hit rate is **0%**, even though half the cache sits empty.

Two-way, there are 2 sets of 2. Blocks 0 and 4 share set 0, and now they both fit, as do 1 and 5 in set 1. Only the first touch of each of the four blocks misses, so 12 of 16 reads hit: **75%**.

To fix the direct-mapped case, we need the blocks of `A` and `B` that are in use at the same time to fall in different rows. Start `B` at 20 and it occupies blocks 5 and 6. In the first half we use blocks 0 and 5 (rows 0 and 1), and in the second half blocks 1 and 6 (rows 1 and 2). That leaves just the 4 first touches: **75%**. Many other starting addresses work, so check yours the same way.

<br>

## 13. Paying for the page table

Where to start: find how the 32 bits split. A 4 KB page is 2^12 bytes, so 12 bits are offset and 20 bits are virtual page number.

A single-level table needs an entry for every virtual page, used or not: 2^20 × 4 bytes = **4 MB**.

With two levels, each second-level table is indexed by 10 bits, so it has 1024 entries and takes 4 KB. Those 1024 entries each map a 4 KB page, so one table covers 4 MB of address space. We only build the tables for regions the process uses:

| Region | Second-level tables |
|---|:-:|
| bottom 8 MB | 2 |
| top 4 MB | 1 |

Add the one first-level table, and the total is 4 × 4 KB = **16 KB**.

Two levels cost more when the savings vanish, that is, when the process touches nearly every 4 MB region. With all 1024 second-level tables present you pay the full 4 MB for them, **plus** 4 KB for the first level.

<br>

## 14. Can we build it?

Where to start: ignore the state numbers at first and trace the data on the circuit diagram (manual section 5.2.1). Every value has to get from where it is to where it's going along a wire that exists. Only once there is a route do you look for states that use it.

For `lwx`, we need two registers added, a memory read, and the result in a third register. State 1 reads `reg1` and `reg2` into `A` and `B`, state 4 adds them (with `aluOp = 0`), and state 5 reads memory at `aluOut`. All three exist. The only problem is writeback: state 8 writes the loaded value into `reg2`, and we want `reg3`. So we copy state 8 and change one signal:

| Stage | Behaviour |
|:-:|---|
| IF | state 0 |
| ID | state 1 |
| EXEC | state 4, `aluOp = 0` |
| MEM | state 5 |
| WB | new: `MUXr1 = 2`, `MUXtgt = 1`, `WEreg = 1`, `WEpc = 1`, `MUXpcincr = 1`, `MUXpc = 1` |

For `jm`, computing the address and reading memory is easy. Then follow the wire out of `MDR`: it goes to the register file and nowhere else. `MUXpc` can only choose `aluOut` or the adder, and the ALU has already had its turn by the time the memory answers. **It can't be built** without a new wire.

For `getpc`, look for something that already saves `pc+1`: state 13, used by `jal`. It always writes `$7`, and it also jumps. We want its data (`MUXtgt = 2`) but a different register and a normal next `pc`:

| Stage | Behaviour |
|:-:|---|
| IF | state 0 |
| ID | state 1 |
| EXEC | don't care |
| MEM | state 7 |
| WB | new: `MUXr1 = 4`, `MUXtgt = 2`, `WEreg = 1`, `WEpc = 1`, `MUXpcincr = 1`, `MUXpc = 1` |

<br>

## 15. On a budget

Where to start: the cost of one block is its data, plus its tag, plus one valid bit. The data is the same total in every design, so what changes the bill is how many tags you pay for and how long they are. The tag is whatever is left of the 16 address bits after the offset and index.

| Design | Offset | Index | Tag | Total |
|:-:|:-:|:-:|:-:|---|
| W | 3 | 3 | 10 | 8 × (64 + 10 + 1) = 600 |
| X | 3 | 2 | 11 | 8 × (64 + 11 + 1) = 608 |
| Y | 3 | 0 | 13 | 8 × (64 + 13 + 1) = 624 |
| Z | 4 | 2 | 10 | 4 × (128 + 10 + 1) = 556 |

So **W and Z** fit. More associativity means fewer index bits and longer tags, and bigger blocks mean fewer tags to pay for.

For the reads, keep two little tables, one per cache, and only look in L2 when L1 misses. The L1 block is the address ÷ 8 and its row is the block mod 2. The L2 block is the address ÷ 16 and its row is the block mod 4.

| Read | L1 block, row | L1 | L2 block, row | L2 |
|:-:|:-:|---|:-:|---|
| 0 | 0, 0 | miss | 0, 0 | miss |
| 8 | 1, 1 | miss | 0, 0 | hit |
| 12 | 1, 1 | hit | - | not asked |
| 16 | 2, 0 | miss | 1, 1 | miss |
| 0 | 0, 0 | miss | 0, 0 | hit |
| 64 | 8, 0 | miss | 4, 0 | miss, evicts block 0 |
| 4 | 0, 0 | miss | 0, 0 | miss, evicts block 4 |

The reads that reach main memory are **0, 16, 64 and the final 4**.

A 2-way L2 of the same size has 2 sets. Blocks 0 and 4 are both in set 0 and can now live there together, so **the final read of 4** hits. The other three are first touches, and no organisation avoids those.

<br>

## 16. Pieces of a register

Where to start: draw memory byte by byte. x86 is little-endian, so `val` holds `78 56 34 12` at addresses `val` to `val+3`. Then draw `eax` as four boxes, remembering that `al` is the rightmost and `ah` is the one next to it.

| Instruction | `eax` | What happened |
|---|:-:|---|
| `mov eax, [val]` | `12345678` | all four bytes |
| `mov al, [val+3]` | `12345612` | the byte at `val+3` is `12` |
| `mov ah, al` | `12341212` | only the second box changes |
| `add al, 0xF0` | `12341202` | `12 + F0 = 102`, and the carry doesn't spill into `ah` |

`mov bx, [val+1]` takes two bytes, `56` then `34`. The one at the higher address is more significant, so `bx` is **`0x3456`**.

`mov [val], bx` writes those two bytes back at the start, low byte first. Memory goes from `78 56 34 12` to `56 34 34 12`, which reads as **`0x12343456`**.

<br>

## 17. Before and after

Where to start: compare the tables row by row, and for every bit that changed, ask what could have changed it.

Page 0's dirty bit went from 0 to 1, so the program **wrote to page 0** at least once. Page 2 became valid, so it **touched page 2** and took a page fault. Its dirty bit is still 0, so it only read from that page.

You can't tell anything about plain reads of pages 0, 1 and 3, because reading leaves no mark in this table. You also can't tell the order of events, how many times each happened, or whether a write to page 1 was attempted and faulted.

Address `0x3F` is in page 3 (the first hex digit), which isn't protected, so a write there would have succeeded and set the dirty bit. The bit is still 0, so **no, it didn't**.

For the last part, split each address into page and offset, then check V, then P:

| Access | Page, offset | Result |
|---|:-:|---|
| read `0x15` | 1, 5 | fine, physical `0x05` (protection only stops writes) |
| write `0x15` | 1, 5 | protection fault |
| read `0x2A` | 2, A | page fault; once loaded into physical page 1, it reads `0x1A` |

