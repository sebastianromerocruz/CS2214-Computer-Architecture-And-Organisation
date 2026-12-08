<h2 align=center>Week XIV</h2>

<h1 align=center>Extra Practice: Solutions</h1>

---

## 1. Cache detective

The block size is 4 cells, so there are 32 ÷ 4 = 8 rows.

- 15 hits right after 12, so they share a block. That rules out blocks of 1 or 2 cells.
- With 8 or 16 cells per block, 11 would share a block with 12 and hit. Loading 16 wouldn't have evicted it. It misses, so those are out.
- With a single 32-cell block, 16 would have hit.

The last access misses because 12 is block 3 and 44 is block 11. Both map to row 3 (11 mod 8 = 3), so 44 evicted 12.

In a 2-way cache there are 4 sets. Blocks 3 and 11 both map to set 3, but now there is room for both, so the last access hits.

<br>

## 2. Bug hunt

| Line | Fix | What went wrong |
|---|---|---|
| `cmp [esi], ' '` | `cmp byte [esi], ' '` | neither operand gives a size, so it won't assemble |
| `add esi, 4` | `add esi, 1` | characters are one byte, so it only checked every fourth one and ran past the message |
| `mov ecx, [msg]` | `mov ecx, msg` | passed the first four characters as if they were an address, so nothing prints |
| after the last `mov ebx, 0` | add `int 80h` | the exit never happens, and the processor runs off the end of the program |

The fixed program prints `so_close_now`.

<br>

## 3. Memory dump

1. Little-endian: the byte at the lowest address, `0D`, is the least significant.
2. The bytes are `F0 AD`, which reads as `0xADF0`.
3. `0x43` holds the most significant byte, so the result is `0xFFADF00D`.

<br>

## 4. Fault finding

1. `MUXalu` stuck at 1. Those four are the instructions that need the immediate (state 3), and they now get register `B` instead.
2. `MUXaddr` stuck at 1. Memory is always addressed by the `pc`, which still points at the current instruction during MEM.
3. `MUXpc` stuck at 1. States 12 and 13 need the `pc` to come from `aluOut`, and it comes from the adder instead.

<br>

## 5. Shuffle the deck

An instruction can't do ID until the cycle after the writer's WB.

As written it takes 16 cycles: `b` waits for `a`, and `d` waits for `c`.

One best order is `a, c, e, f, b, d`, which takes 10 cycles with no stalls. That is the minimum for six instructions (6 + 4).

<br>

## 6. Page table detective

1. A page is 16 bytes, so the offset is 4 bits. That leaves 4 bits of virtual page number, so 16 entries, and 2 bits of physical page number.
2. In hex, the first digit of each address is the page number: page 2 maps to 3, page 7 to 0, and page 12 to 1.
3. Physical page 3 belongs to virtual page 2, so `0x2C`.
4. It's in virtual page 3, which we've never seen. We can't tell, even though it is one past `0x2F`.

<br>

## 7. A wrong turn

State 14 writes `aluOut` into the register named by bits 6 to 4. In `addi`, those bits are the top of the immediate.

1. 35 is `0100011`, so bits 6 to 4 are `010`. It puts `$1 + 35` into `$2`, and leaves `$4` alone.
2. 5 is `0000101`, so bits 6 to 4 are `000`. Writes to `$0` are ignored, so nothing happens except that the `pc` moves on.

<br>

## 8. Head count

```
        movi $1, 0              # index
        movi $4, 0              # count
loop:   lw   $2, data($1)
        jeq  $2, $0, done       # zero ends the array
        slti $3, $2, 21         # $3 = 1 if the value is 20 or less
        jeq  $3, $0, big
        j    next
big:    addi $4, $4, 1
next:   addi $1, $1, 1
        j    loop
done:   sw   $4, count($0)
        halt
count:  .fill 0
```

<br>

## 9. Faster or fancier?

CPI for A is 0.60 × 4 + 0.25 × 8 + 0.15 × 6 = 5.3, or 5.3 ÷ 2 GHz = 2.65 ns per instruction.

CPI for B is 0.60 × 4 + 0.25 × 5 + 0.15 × 6 = 4.55, or 4.55 ÷ 1.8 GHz ≈ 2.53 ns. B is about 5% faster.

For the second part, let the memory share be m, so the ALU share is 0.85 − m. Then 4(0.85 − m) + 8m + 0.9 = 6, which gives m = 0.425, or 42.5%.

<br>

## 10. From the bits up

```
0:  lw  $1, 7($0)
1:  lw  $2, 8($0)
2:  slt $3, $1, $2
3:  jeq $3, $0, 1       # skips to address 5
4:  add $1, $2, $0
5:  sw  $1, 9($0)
6:  j   6               # halt
```

Cell 9 ends up holding 29 (`001D`). The program stores the larger of cells 7 and 8 in cell 9.

With `FFFF` and `0001`, cell 9 gets `FFFF`. `slt` compares unsigned numbers, so `FFFF` is 65535 rather than -1.

<br>

## 11. Below zero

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

The exit status is 2. With `ja` it would be 0: read as unsigned, -7 and -1 are enormous numbers, so they count as "above zero" and get skipped.

<br>

## 12. Two arrays, one cache

1. 0%. `A[i]` and `B[i]` always map to the same row, so each one evicts the other before it can be reused.
2. 75%. Each set has room for both blocks, so only the 4 first touches out of 16 reads miss.
3. Start `B` at 20, for example. The blocks in use together now land in different rows, which leaves the same 4 first-touch misses: 75%.

<br>

## 13. Paying for the page table

1. There are 2^20 pages, times 4 bytes, so 4 MB.
2. Each second-level table has 1024 entries (4 KB) and covers 4 MB. The bottom 8 MB needs two, the top 4 MB needs one, and there is one first-level table: 4 × 4 KB = 16 KB.
3. When the process touches nearly every 4 MB region. With all 1024 second-level tables present you pay 4 MB for them, plus 4 KB for the first level.

