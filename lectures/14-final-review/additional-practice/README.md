<h2 align=center>Week XIV</h2>

<h1 align=center>Extra Practice</h1>

---

Seventeen questions in two flavours. [Part 1](#drills) is short drills, one skill at a time, many of them run backwards: instead of "what does this machine do?", you get what it did and work out why. [Part 2](#exam) is longer, written the way an exam would ask. This isn't a mock final, so skip around and spend your time where you're shakiest.

Keep the [E20 manual](handout-e20-manual.pdf) and the [Linux system call reference](handout-linux-syscalls.pdf) open, and have a real go before peeking at the [solutions](additional-practice-solutions.md).

<br>

<a id="drills"></a>

## Part 1: Drills

## 1. Cache detective

A direct-mapped cache holds 32 memory cells in total. The block size is a power of two, but nobody wrote it down. Starting from empty, we see:

| Address | 12 | 15 | 16 | 11 | 44 | 12 |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| Result | miss | hit | miss | miss | miss | miss |

1. What is the block size, and how many rows are there? Say which observation rules out each other possibility.
2. Why does the last access miss, when we loaded address 12 at the very start?
3. Keep the same total size and block size, but make the cache 2-way set-associative. Does anything change?

<br>

## 2. Bug hunt

This program should turn every space in the message into an underscore, print the result and exit cleanly. It has four mistakes, and one of them stops it from assembling at all.

```nasm
section .data
msg:    db "so close now", 10
len:    equ 13

section .text
global _start
_start:
        mov esi, msg
        mov ecx, len
top:
        cmp [esi], ' '
        jne skip
        mov byte [esi], '_'
skip:
        add esi, 4
        sub ecx, 1
        jne top

        mov eax, 4
        mov ebx, 1
        mov ecx, [msg]
        mov edx, len
        int 80h

        mov eax, 1
        mov ebx, 0
```

Find all four, fix them, and say what each one would have done.

<br>

## 3. Memory dump

Each memory cell is one byte. Here are four of them:

| Address | 0x40 | 0x41 | 0x42 | 0x43 |
|---|:-:|:-:|:-:|:-:|
| Contents | 0D | F0 | AD | 0B |

1. A 32-bit load from `0x40` returns `0x0BADF00D`. Is this machine big-endian or little-endian?
2. On this same machine, what does a 16-bit load from `0x41` return?
3. We now store the single byte `FF` at `0x43`. What does the 32-bit load from `0x40` return?

<br>

## 4. Fault finding

Three multicycle E20 processors came back from the factory, each with one control line stuck at one value. Name the line and the value for each.

1. `add`, `jeq`, `jr` and `j` all behave. `addi`, `slti`, `lw` and `sw` give nonsense.
2. `add` and `addi` behave. Every `lw` loads the bits of the `lw` instruction itself, and every `sw` overwrites the `sw` instruction.
3. Arithmetic, loads and stores behave, but `j`, `jr` and `jal` never reach their targets.

<br>

## 5. Shuffle the deck

This runs on the 5-stage pipelined E20 with no forwarding.

```
a:  lw   $1, p($0)
b:  add  $2, $1, $1
c:  lw   $3, q($0)
d:  add  $4, $3, $3
e:  movi $5, 1
f:  movi $6, 2
```

1. How many cycles does it take as written, from the fetch of `a` to the last writeback?
2. Reorder the instructions, without changing any result, so that it takes as few cycles as possible. How many now?

<br>

## 6. Page table detective

A system has 8-bit virtual addresses, 6-bit physical addresses and 16-byte pages. We watch three accesses succeed:

| Virtual | Physical |
|:-:|:-:|
| `0x25` | `0x35` |
| `0x7A` | `0x0A` |
| `0xC1` | `0x11` |

1. How many entries does the page table have, and how wide is a physical page number?
2. Which page table entries have you now learned?
3. Which virtual address would reach physical address `0x3C`?
4. Where does virtual address `0x30` go?

<br>

## 7. A wrong turn

A bug in the control unit sends `addi` to state 14 for writeback, instead of state 10. The other stages are fine.

1. What does `addi $4, $1, 35` do on this processor?
2. What does `addi $4, $1, 5` do?

<br>

---

<a id="exam"></a>

## Part 2: Exam-style questions

## 8. Head count

An array of positive numbers starts at the label `data` and ends with a zero. Write a complete E20 program that counts how many of the numbers are greater than 20, stores that count at the label `count`, and halts. You may assume both labels are small enough to use as immediates.

<br>

## 9. Faster or fancier?

Processor A runs at 2 GHz. Its instruction mix and cycle counts are:

| Class | Share | Cycles |
|---|:-:|:-:|
| ALU | 60% | 4 |
| Memory | 25% | 8 |
| Branch | 15% | 6 |

1. Processor B cuts memory instructions to 5 cycles, but can only run at 1.8 GHz. Which runs this program faster?
2. Back on processor A, with branches still 15%, what share of memory instructions would push the average CPI to 6?

<br>

## 10. From the bits up

Memory holds these ten words, starting at address 0. Execution begins at address 0.

| Address | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
|---|---|---|---|---|---|---|---|---|---|---|
| Word | `8087` | `8108` | `0534` | `CC01` | `0810` | `A089` | `4006` | `000D` | `001D` | `0000` |

1. Translate addresses 0 to 6 into E20 assembly.
2. What is in cell 9 when the program halts?
3. In one sentence, what does this program do?
4. Suppose cell 7 held `FFFF` and cell 8 held `0001`. What ends up in cell 9, and why might that surprise someone thinking in two's complement?

<br>

## 11. Below zero

A list of signed 32-bit temperatures starts at the label `temps` and ends with a zero:

```nasm
section .data
temps:  dd 4, -7, 12, -1, 0
```

1. Write the rest of the program. It should count the negative temperatures and exit with that count as its exit status.
2. A classmate uses `ja` where you used a signed jump. What exit status do they get for this list, and why?

<br>

## 12. Two arrays, one cache

A loop reads `A[0]`, `B[0]`, `A[1]`, `B[1]` and so on up to `B[7]`. Array `A` starts at address 0, array `B` at address 16, and each element is one memory cell. The cache holds 16 cells in blocks of 4, and starts empty.

1. What is the hit rate if the cache is direct-mapped?
2. What is the hit rate if it is 2-way set-associative with LRU replacement?
3. You aren't allowed to change the cache, but you may move `B`. Suggest a starting address that fixes the direct-mapped case, and give the new hit rate.

<br>

## 13. Paying for the page table

A machine has 32-bit virtual addresses, 4 KB pages and 4-byte page table entries.

1. How big is a single-level page table for one process?
2. Now use two levels, splitting the virtual page number into 10 and 10 bits. A process uses only the bottom 8 MB and the top 4 MB of its address space. How much memory do its page tables take?
3. When would the two-level scheme take *more* memory than the single-level one?

<br>

## 14. Can we build it?

Someone proposes three new instructions for the multicycle E20. For each, either say which state it would use in each of the five stages (writing out the control signals for any new state), or explain why it can't be done without new hardware.

| Instruction | What it should do |
|---|---|
| `lwx $d, $a, $b` | `R[d] <- Mem[R[a] + R[b]]`, with `a`, `b`, `d` in the three register fields |
| `jm imm($a)` | `pc <- Mem[R[a] + imm]` |
| `getpc $d` | `R[d] <- pc+1`, with `d` in the first register field, then carry on to the next instruction |

<br>

## 15. On a budget

A machine has 16-bit addresses and one-byte memory cells. You may spend at most 600 bits on a cache, counting data, tags and valid bits (ignore replacement bits). Each design below holds 64 cells of data.

| Design | Organisation | Block size |
|:-:|---|:-:|
| W | direct-mapped, 8 rows | 8 cells |
| X | 2-way set-associative, 4 sets | 8 cells |
| Y | fully associative, 8 blocks | 8 cells |
| Z | direct-mapped, 4 rows | 16 cells |

1. Which designs fit the budget?
2. Separately, a system has a direct-mapped L1 (2 rows, 8-cell blocks) and a direct-mapped L2 (4 rows, 16-cell blocks). Both start empty. It reads addresses 0, 8, 12, 16, 0, 64, 4. Which reads have to go all the way to main memory?
3. If the L2 were 2-way set-associative with the same total size and block size, which reads would no longer reach memory?

<br>

## 16. Pieces of a register

```nasm
section .data
val:    dd 0x12345678

section .text
        mov eax, [val]
        mov al, [val+3]
        mov ah, al
        add al, 0xF0
        mov bx, [val+1]
        mov [val], bx
```

1. What is in `eax` after each of the first four instructions?
2. What ends up in `bx`?
3. What is the 32-bit value at `val` at the end?

<br>

## 17. Before and after

A system has 16-byte pages. A write sets a page's dirty bit. A write to a protected page causes a protection fault and changes nothing. An access to an invalid page causes a page fault, after which the operating system loads the page and the access is retried.

Here is the page table before and after a program ran for a moment. No page was evicted.

| Virtual page | Before: V D P PPN | After: V D P PPN |
|:-:|:-:|:-:|
| 0 | 1 0 0 2 | 1 1 0 2 |
| 1 | 1 0 1 0 | 1 0 1 0 |
| 2 | 0 0 0 - | 1 0 0 1 |
| 3 | 1 0 0 3 | 1 0 0 3 |

1. What must the program have done? What can't you tell?
2. Could it have written to address `0x3F`?
3. Starting from the "before" table, what happens on each of these: read `0x15`, write `0x15`, read `0x2A`? Give the physical address where you can.

<br>
