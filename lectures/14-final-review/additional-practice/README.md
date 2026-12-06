<h2 align=center>Week XIV</h2>

<h1 align=center>Additional Practice Final</h1>

---

## Introduction

This practice final has the same shape as the real one: nine questions, one hundred points, and a mix of short written answers, tables, and programs. Give it about two and a half hours, closed notes, as a rehearsal.

On the real exam you get handouts, and you should use them here too, open alongside this page: the [E20 manual](handout-e20-manual.pdf) (instruction set in section 3; the multicycle circuit and the high-level and low-level state diagrams in section 5.2) and the [Linux system call reference](handout-linux-syscalls.pdf). For the x86 question, remember the calling convention for `int 0x80`: the system call number goes in `eax`, and the arguments go in `ebx`, `ecx`, `edx`, in that order.

| Question | Topic | Points |
|---|---|---|
| 1 | Designing a new instruction on the multicycle E20 | 8 |
| 2 | Writing an E20 program | 12 |
| 3 | Broken multicycle processors | 8 |
| 4 | CPI and execution time | 8 |
| 5 | Pipeline hazards | 14 |
| 6 | Caches | 16 |
| 7 | Reading and writing x86 | 12 |
| 8 | Virtual memory | 14 |
| 9 | Endianness | 8 |
| | **Total** | **100** |

## Questions

### 1. (8 points) Designing a new instruction

Using the multicycle version of the E20, develop a new assembly language instruction `jals` that jumps to a short absolute address and saves a return address. The specification of the instruction is as follows:

```
jals imm

     15 14 13   12 11 10   9  8  7   6 5 4 3 2 1 0
      3 bits     3 bits     3 bits        7 bits
        ???       000        000           imm

Mnemonic: Jump and link, short
Example:  jals 42
Saves the address of the next instruction in register $7, then jumps to the
sign-extended address given in the 7-bit immediate field.
Symbolically:  R[7] <- pc+1;  pc <- signextend(imm)
```

The numeric opcode isn't specified, because it isn't relevant for this exercise. `jals` is not the same as `jal`: `jal` jumps to the zero-extended address given by a 13-bit immediate.

For each of the five stages of execution of the `jals` instruction, specify the correct behavior of the processor in one of two ways: either give the number of an existing execution state (0 to 14), or give a new execution state by specifying the values of all relevant control signals. For stages that are not relevant, write "don't care." Omit control signals that are not relevant. When necessary, you must mention the value of the `aluOp` control line in the EXEC stage. Do not add new hardware. The first stage has been completed for you. Consult the multicycle diagram and the state transition diagrams in the manual.

| Stage | Behavior |
|---|---|
| IF | state 0 |
| ID | |
| EXEC | |
| MEM | |
| WB | |

### 2. (12 points) Writing an E20 program

Your E20's memory has been initialized with two arrays. The first begins at the address identified by the label `first`, and the second begins at the address identified by the label `second`. Each array contains a sequence of **positive** integers followed by a single memory cell containing zero. Both arrays are the same length.

Write a complete E20 assembly program that puts the **larger** number of each pair into `first` and the **smaller** into `second`. In other words, for every position `i`, your program should leave `first[i]` holding the larger of the two original values and `second[i]` holding the smaller. For example, if the arrays start as

```
first:   4  9  2  0
second:  7  1  8  0
```

then your program should leave them as

```
first:   7  9  8  0
second:  4  1  2  0
```

Your program should work for arrays of arbitrary length. After processing the arrays, your program should halt. Use correct E20 syntax. Write legibly, in neat rows. You may assume that the arrays' contents and the labels `first` and `second` have been defined for you, but you must provide all other elements of the program. You may assume that the values of the labels `first` and `second` are within the range 0 to 63. Your solution must use a loop, and when you use a jump, specify its destination as a label.

### 3. (8 points) Broken multicycle processors

Using the provided handouts, answer the following questions about broken multicycle E20 processors.

**(a)** You have found a multicycle E20 processor with a manufacturing defect, such that the `WEreg` control line is permanently stuck at value zero. In other words, the control module cannot set the value of `WEreg` to any value other than zero. Using this broken processor, you find that many opcodes still work, but some don't. Give all such broken opcodes (that is, instructions).

**(b)** You have found another multicycle E20 processor with a manufacturing defect, such that the `MUXtgt` control line is permanently stuck at value zero. Using this broken processor, you find that many opcodes still work, but some don't. Give all such broken opcodes.

### 4. (8 points) CPI and execution time

Consider a hypothetical processor that runs at a clock frequency of 4 MHz. It has three classes of instruction:

- ALU instructions take 5 clock cycles each;
- memory instructions (loads and stores) take 14 clock cycles each;
- and branch and jump instructions take 8 clock cycles each.

For these questions, you must show both the numeric answer and the unreduced arithmetic equation that produces the final answer.

**(a)** A particular program executes two million instructions, of which 55% are ALU instructions, 30% are memory instructions, and 15% are branch or jump instructions. What is the overall average CPI of the program?

**(b)** How long will it take for this program to complete execution? Give your answer in seconds.

### 5. (14 points) Pipeline hazards

Consider the following E20 program:

```
        lw   $3, x($0)       # instr a
        add  $4, $3, $3      # instr b
        movi $1, 7           # instr c
        sub  $5, $4, $1      # instr d
        sw   $5, x($0)       # instr e
        halt
x:
        .fill 10
```

Assume that the program is executed on a 5-stage pipelined E20 processor, as we discussed in class. Assume that every instruction uses every stage.

**(a)** (6 points) Identify all read-after-write data conflicts which will cause data hazards. For each one, indicate the instructions that conflict (identified by their letter, shown in comments), and indicate which register or memory location is in contention.

**(b)** (8 points) Complete the following table, showing the step-by-step execution of the above program in the pipeline (without reordering). Resolve hazards with stalls (that is, by inserting bubbles as necessary). Assume no forwarding. Assume that the MEM stage completes in one cycle. At each cell in the table, write the letter of the instruction that will execute at that stage, or leave the cell empty in case of a bubble. Use as many rows as necessary to show the complete execution of each lettered instruction. The first row has been completed for you. Don't include the `halt` instruction in your table.

| Time | IF | ID | EX | MEM | WB |
|:-:|---|---|---|---|---|
| 1 | a | | | | |
| 2 | | | | | |
| 3 | | | | | |
| 4 | | | | | |
| 5 | | | | | |
| 6 | | | | | |
| 7 | | | | | |
| 8 | | | | | |
| 9 | | | | | |
| 10 | | | | | |
| 11 | | | | | |
| 12 | | | | | |
| 13 | | | | | |
| 14 | | | | | |
| 15 | | | | | |
| 16 | | | | | |
| 17 | | | | | |
| 18 | | | | | |
| 19 | | | | | |
| 20 | | | | | |

### 6. (16 points) Caches

Consider a system with 10-bit addresses. This system has two caches:

- The **L1** is a **direct-mapped** cache with eight rows. The blocksize is two memory cells.
- The **L2** is a **fully-associative**, LRU cache with four blocks. The blocksize is four memory cells.

Each memory cell is one byte. When a read misses in the L1, the processor then tries the L2. When a read hits in the L1, the L2 is not accessed.

**(a)** (3 points) What is the total size (including tags and valid bits) of the L1 cache, expressed in bits? Show your work and give your answer as an unreduced arithmetic expression; you do not need to calculate the final answer as a number.

**(b)** (3 points) What is the total size (including tags and valid bits) of the L2 cache, expressed in bits? Show your work and give your answer as an unreduced arithmetic expression.

**(c)** (10 points) The processor performs reads at the following sequence of addresses, in the given order. For each address, determine whether the read results in a hit, a miss, or a miss with eviction on each of the two caches. Write the action in each of the blanks in the table below. If a cache is not accessed during a given read, write `none` in the corresponding blank. Assume that both caches are initially empty. The first row has been completed for you.

| Address (decimal) | L1 action | L2 action |
|:-:|---|---|
| 25 | miss | miss |
| 24 | | |
| 9 | | |
| 26 | | |
| 25 | | |
| 40 | | |
| 0 | | |
| 17 | | |

### 7. (12 points) Reading and writing x86

Consider the following Intel assembly language program:

```nasm
section .data

msg:
        db "Hdjik", 0

section .text
global _start
_start:
        mov eax, msg
        mov cl, 0
top:
        mov bl, [eax]
        cmp bl, 0
        je fin
        add bl, cl
        mov [eax], bl
        add cl, 1
        add eax, 1
        jmp top

fin:
        ; your code here
```

**(a)** (3 points) What is the final value of the string beginning at address `msg`?

**(b)** (3 points) What is the value of `cl` when execution reaches `fin`? Give your answer in decimal. What is the value of `eax` at that point, in terms of the label `msg`?

**(c)** (6 points) Using the attached partial Linux system call reference, write code in Intel assembly language that will cause the entire string beginning at address `msg` to be displayed on the screen, and then terminate the program. The exit code of the program should be zero. Assume that your code will be inserted into the program at the "your code here" line. Recall that the stdout file descriptor is 1.

### 8. (14 points) Virtual memory

Consider a virtual memory system with 8-byte pages, 7-bit virtual addresses, and 6-bit physical addresses. This system does not have a TLB. Each memory cell is one byte.

Below, we show the initial state of the page table. The table includes the virtual page number (which is the index into the page table), the valid bit, the dirty bit, and the protect bit, as well as the physical page number. A **write** to a page whose protect bit is 1 causes a protection fault; a read never does.

| Virtual page | V | D | P | Physical page |
|:-:|:-:|:-:|:-:|:-:|
| 0 | 1 | 0 | 1 | 5 |
| 1 | 0 | 0 | 0 | |
| 2 | 1 | 1 | 0 | 4 |
| 3 | 1 | 0 | 0 | 7 |
| 4 | 0 | 0 | 0 | |
| 5 | 1 | 0 | 1 | 0 |
| 6 | 1 | 1 | 0 | 2 |
| 7 | 0 | 1 | 0 | |
| 8 | 1 | 0 | 1 | 1 |
| 9 | 0 | 0 | 0 | |
| 10 | 1 | 0 | 0 | 6 |
| 11 | 0 | 0 | 0 | |
| 12 | 1 | 1 | 1 | 3 |
| 13 | 0 | 0 | 0 | |
| 14 | 0 | 0 | 0 | |
| 15 | 0 | 0 | 0 | |

**(a)** (4 points) What is the total size (including metadata) of the above page table, expressed in bits? Show your work and give your answer as an unreduced arithmetic expression; you do not need to calculate the final answer as a number.

**(b)** (10 points) Starting from the above initial state, determine what will happen for each of the following memory operations. For each operation, indicate (a) whether or not the access causes a page fault; (b) if it doesn't cause a page fault, which physical address will be accessed; and (c) whether or not the access causes a protection fault. If the access causes a page fault, write `Y` in the appropriate column and leave the rest of the row blank. Complete the table below. The first row has been done for you.

| Action | Virtual address (decimal) | Page fault? (Y/N) | Physical address (decimal) | Protection fault? (Y/N) |
|---|:-:|:-:|:-:|:-:|
| READ | 19 | N | 35 | N |
| READ | 52 | | | |
| WRITE | 9 | | | |
| WRITE | 41 | | | |
| READ | 60 | | | |
| READ | 100 | | | |
| WRITE | 83 | | | |

### 9. (8 points) Endianness

Consider a hypothetical computer architecture with a hypothetical assembly language. It has 32-bit registers (named `r0`, `r1`, etc.) and 32-bit pointers. Each memory cell is one byte. The assembly language has (at least) the following instructions:

- `lw addr, reg`: read a 32-bit value from memory address `addr` and store it in the named register;
- `sw addr, reg`: store the 32-bit value in the register into memory address `addr`;
- `mov reg, imm`: store the immediate value into the register.

Consider the following code written in this assembly language:

```
mov r1, 0x12345678
sw  0x200, r1         ; write the value in r1 to address 0x200
mov r2, 0x9abcdef0
sw  0x202, r2         ; note! we write to address 0x202, not 0x200
lw  0x200, r6         ; read the 32-bit value at address 0x200, into r6
lw  0x204, r7         ; read the 32-bit value at address 0x204, into r7
```

Answer the following questions about the value of registers after the above program executes. Give each answer as a single 32-bit number in hex. If the answer cannot be determined from the data given, say why.

**(a)** What value would you expect to find in register `r6`, if this is a **big-endian** architecture?

**(b)** What value would you expect to find in register `r6`, if this is a **little-endian** architecture?

**(c)** What value would you expect to find in register `r7`, if this is a **big-endian** architecture?

**(d)** What value would you expect to find in register `r7`, if this is a **little-endian** architecture?

<div style="height:80px"></div>
