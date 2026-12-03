<h2 align=center>Week XI</h2>

<h1 align=center>Meet the Machine in Your Laptop: Intel x86 Architecture</h1>

---

## Sections

1. [**Recap: Three Machines, One Idea**](#1)
2. [**E15, E20, and the Real Thing**](#2)
3. [**From Text to a Running Program**](#3)
4. [**Registers: Eight Boxes with Nested Names**](#4)
5. [**Reading an Instruction**](#5)
6. [**Memory Operands: What the Brackets Mean**](#6)
7. [**Bytes, Words, and Which End Comes First**](#7)
8. [**Sections and Directives: Laying Out Data**](#8)
9. [**Arrays and Strings**](#9)
10. [**From Reading to Writing**](#10)
11. [**Program 1: Do Nothing**](#11)
12. [**Program 2: Calculate**](#12)
13. [**Program 3: Say Hello**](#13)
14. [**Program 4: Capitalise One Letter**](#14)
15. [**Program 5: Capitalise Them All**](#15)
16. [**Program 6: Only the Letters**](#16)
17. [**Beyond the Lecture: Reading Input**](#17)

---

For ten weeks we have been designing processors small enough to hold in your head. E15 had four registers and no data memory. E20 had eight registers and a clean, regular instruction set. Here we meet a processor that has been shipping, in one form or another, since 1978, and that is probably doing something for you right now.

Sections 1 to 3 place x86 next to what you know and show how a program gets from a text file to a running process. Sections 4 to 7 are the architecture itself: registers, operands, memory, and byte order. Sections 8 and 9 are how you lay out data. Sections 10 to 16 are writing it, one small program at a time, and section 17 is optional extra.

This lecture takes two classes. The first is about *reading* x86 (sections 1 to 9), and the second is about writing it.

---

<a id="1"></a>

## Recap: Three Machines, One Idea

Every processor we have met does the same loop: fetch an instruction, decode it, execute it, move on. What changes from machine to machine is how much is packed into each step.

| | E15 | E20 | Pipelined E20 |
|---|---|---|---|
| Gave us | the fetch-decode-execute loop | registers, memory, branches | overlapping instructions |

Intel x86 is the same loop with forty-odd years of additions. Almost everything that looks strange about it has a historical reason, and when something looks strange today the useful question is usually "what was it compatible with?".

---

<a id="2"></a>

## E15, E20, and the Real Thing

The architecture we will use is called **IA-32**: Intel Architecture, 32-bit. You will also see it called **x86** or **x86-32**. Programs written for the 8086 in 1978 still run on a modern x86 chip, and that promise of backward compatibility is the reason the instruction set is so large.

| | E15 | E20 | IA-32 |
|---|---|---|---|
| Memory | sixteen 12-bit cells of instruction ROM, no data memory | 8192 16-bit cells of mixed instruction and data RAM | up to 4 GB of mixed instruction and data RAM |
| Registers | four 4-bit registers | seven general-purpose 16-bit registers | eight 32-bit general-purpose, eight 80-bit floating point, six segment registers, plus vector, debug, and system registers |
| Instructions | 11 mnemonics | 13 instructions and 3 pseudo-instructions | about 981 mnemonics, more once you count operand variants |
| Real-world use | none | none | probably in your computer right now |

We will use a small fraction of this: eight general-purpose registers, a few dozen instructions, and none of the floating point, vector, or segment machinery. The segment registers (`CS`, `SS`, `DS`, `ES`, `FS`, `GS`) are set up by the operating system and we will leave them alone.

One thing worth saying out loud: "32-bit" means the registers are 32 bits wide and an address is 32 bits, so 2<sup>32</sup> bytes = 4 GB is the most memory a program can name. Your laptop is almost certainly running the 64-bit descendant, x86-64, which widens everything but keeps the 32-bit instructions working. We learn the 32-bit one because it is the smaller of the two.

---

<a id="3"></a>

## From Text to a Running Program

In E20 we wrote assembly, ran it through a simulator, and that was that. With x86 there is a real toolchain between your text file and a running process, and every stage has a file type.

<p align=center>
    <img src="assets/x86-toolchain.svg" width="760" alt="helloworld.asm goes through nasm to helloworld.o, then through ld to the helloworld executable">
</p>
<p align=center><sub>Two tools, three files.</sub></p>

The two commands:

```
nasm -f elf -gstabs foo.asm
ld -o foo -m elf_i386 foo.o
```

`nasm` is the **assembler**: it turns each instruction into its machine-language bytes. `ld` is the **linker**: it takes one or more object files, decides where everything will live in memory, and produces the executable. We do not care much about the object file in this class, but we will care about the difference between what the assembler produces and what the linker produces.

Here is one tiny program, a loop that doubles `eax` until it reaches 100:

```asm
mov eax, 2
L1:
cmp eax, 100
jge L2
imul eax, 2
jmp L1
L2:
```

Disassembling the object file gives:

```
 0:  b8 02 00 00 00     mov   eax,0x2
 5:  83 f8 64           cmp   eax,0x64
 8:  7d 05              jge   0xf
 a:  6b c0 02           imul  eax,0x2
 d:  eb f6              jmp   0x5
```

No labels, and the addresses start at zero, because the assembler does not know where the program will end up. Disassembling the linked executable gives:

```
48060:  b8 02 00 00 00  mov   eax, 2
48065 <L1>:
48065:  83 f8 64        cmp   eax, 100
48068:  7d 05           jge   4806f <L2>
4806a:  6b c0 02        imul  eax, 2
4806d:  eb f6           jmp   48065 <L1>
4806f <L2>:
```

Now the addresses are real. Notice that the machine-code bytes themselves are identical: `jge` is `7d 05` in both, a *relative* jump of 5 bytes forward. Relative jumps survive being moved around. That is the trick.

### Why a linker at all?

Because programs come in pieces. If `main.asm` says `call helper_function` and `helper_function` is defined in `helper.asm`, the assembler of `main.asm` has no idea where it is. It emits a `call` with a blank target (the disassembly of `main.o` shows a `call` to a meaningless address) and leaves a note saying "someone fill this in". Two directives let the pieces find each other:

- `global helper_function` in `helper.asm`: this symbol is visible to other files.
- `extern helper_function` in `main.asm`: this symbol is defined somewhere else.

The tool `nm` lists an object file's symbols: `T` for an exported code symbol defined here, `U` for undefined here, `d` for a non-exported data symbol. After `ld` joins the two files the placeholder becomes `e8 1b 00 00 00`, a call 0x1b bytes ahead, landing on `helper_function`.

The same machinery is how your C and assembly can be linked together: `gcc -o demo2 demo2.c demo1.o -m32` links a C `main` against an assembly `helper_function`.

---

<a id="4"></a>

## Registers: Eight Boxes with Nested Names

The eight general-purpose 32-bit registers:

| `eax` | `ebx` | `ecx` | `edx` | `ebp` | `esp` | `esi` | `edi` |
|---|---|---|---|---|---|---|---|

The `e` stands for "extended", as in extended from 16 to 32 bits. Two others exist but you cannot name them like the rest: `eip` (the program counter, which only changes through jumps) and `eflags` (the flags register, which holds things like the zero flag that `cmp` sets).

Here is the part that has no counterpart in E20: the registers have **nested names**. The lower half of `eax` is its own 16-bit register called `ax`, and `ax` splits further into two 8-bit halves, `ah` (high) and `al` (low).

<p align=center>
    <img src="assets/x86-registers.svg" width="760" alt="eax contains ax in its low half, and ax contains ah and al">
</p>
<p align=center><sub>The nested register names.</sub></p>

`ebx`, `ecx`, and `edx` work the same way (`bx`, `bh`, `bl`, and so on). `ebp`, `esp`, `esi`, and `edi` have 16-bit versions (`bp`, `sp`, `si`, `di`) but no 8-bit ones.

These are not separate registers. They are windows onto the same bits, so writing one changes the others:

```asm
mov eax, 0xf0f0f0f0   ; eax = 0xf0f0f0f0
mov ax,  0xabab       ; eax = 0xf0f0abab   (only the low 16 bits changed)
add eax, 1            ; eax = 0xf0f0abac

mov eax, 0xabababab
mov al,  0xff         ; eax = 0xabababff
add eax, 1            ; eax = 0xababac00   (the carry rippled up)

mov eax, 0xabababab
mov al,  0xff
add al,  1            ; eax = 0xababab00   (al wrapped to 00 and the carry went nowhere)
```

The last two examples differ by one letter and give different answers. `add eax, 1` is a 32-bit addition, so the carry out of the low byte lands in the next byte. `add al, 1` is an 8-bit addition, so `ff + 1 = 00` and the carry is simply dropped.

---

<a id="5"></a>

## Reading an Instruction

The shape of an x86 instruction is an opcode, then operands separated by commas, with the **destination on the left**:

```asm
mov eax, 53        ; eax = 53
mov eax, ebx       ; eax = ebx
add eax, ebx       ; eax = eax + ebx
```

A few syntax rules that catch people the first time:

- Comments start with `;` and run to the end of the line.
- Numeric literals must begin with a digit. Decimal is `53`, hex is `0x53` or `53h`, binary is `010101b`. A hex number that starts with a letter needs a leading zero: `0ffh` or `0xff`, never `ffh`, which the assembler reads as a label.
- Compare `mov bh, ah` (copy the register `ah` into `bh`) with `mov bh, 0ah` (put the number ten into `bh`). One letter again.

Unlike E20, one x86 opcode accepts several *kinds* of operand. `mov` alone covers what E20 split across `movi`, `lw`, `sw`, and a register copy. Here is the same idea in both languages:

| E20 | IA-32 |
|---|---|
| `movi $1, 20` | `mov eax, 20` |
| `addi $1, $1, 1` | `inc eax` or `add eax, 1` |
| `add $1, $1, $2` | `add eax, ebx` |
| `jeq $1, $2, foobar` | `cmp eax, ebx` then `je foobar` |
| `lw $1, 20($0)` | `mov eax, [20]` |
| `lw $1, 0($2)` | `mov eax, [ebx]` |
| `lw $1, 20($2)` | `mov eax, [ebx+20]` |
| `sw $1, 20($0)` | `mov [20], eax` |
| `lw`, `addi`, `sw` to bump a memory cell | `inc dword [20]` |

Two things to notice. First, x86 can do arithmetic straight on memory, which E20 could not: a three-instruction load-modify-store becomes one. Second, `jeq` compared and jumped in one instruction, while x86 splits it: `cmp` sets flags, and a separate conditional jump reads them.

---

<a id="6"></a>

## Memory Operands: What the Brackets Mean

Square brackets always mean "go to memory". No brackets means the value itself.

```asm
mov eax, 5            ; immediate: eax = 5
mov eax, ebx          ; register:  eax = ebx
mov eax, [5]          ; memory: eax = the 32-bit value starting at address 5
mov eax, [some_label] ; same, with a name for the address
mov eax, [ebx]        ; eax = the value at the address held in ebx
```

That last form is a pointer dereference. `ebx` holds an address, and the brackets follow it.

A memory operand can also add an offset or a scaled register: `[ebx+20]`, `[some_string+ebx]`, `[some_array+ebx*4]`.

Two rules that follow from the hardware:

1. You cannot move into an immediate: `mov 53, eax` is meaningless.
2. At most one memory operand per instruction: `mov [eax], [ebx]` is illegal. Go through a register:

```asm
mov ecx, [ebx]
mov [eax], ecx
```

### How big is the access?

The size of a memory access comes from the other operand. If it is `eax`, the access is 4 bytes; `ax`, 2 bytes; `ah`, 1 byte:

```asm
mov eax, [ebx]   ; read a DWORD
mov ax,  [ebx]   ; read a WORD
mov ah,  [ebx]   ; read a BYTE
```

Whichever size, the *pointer* is always a 32-bit register, because it is an address.

When no register is involved, nothing says how much you mean:

```asm
mov [my_data], 53h      ; error: operation size not specified
mov dword [my_data], 53h   ; four bytes: 00 00 00 53
mov word  [my_data], 53h   ; two bytes:  00 53
mov byte  [my_data], 53h   ; one byte:   53
```

The assembler refuses to guess, which is a kindness: a wrong guess here would silently overwrite neighbouring bytes.

---

<a id="7"></a>

## Bytes, Words, and Which End Comes First

E20 had 16-bit cells: one address, one value. x86 memory is made of **bytes**: every address holds 8 bits. A 32-bit register therefore occupies four consecutive addresses, and we have to decide in what order the four bytes go.

Intel's answer is **little-endian**: the least-significant byte goes at the lowest address.

If `eax = 0xabcdef12` and we run `mov [foobar], eax`:

| address | `foobar+0` | `foobar+1` | `foobar+2` | `foobar+3` |
|---|---|---|---|---|
| byte | `12` | `ef` | `cd` | `ab` |

<p align=center>
    <img src="assets/x86-little-endian.svg" width="760" alt="the four bytes of eax stored in reverse order in memory, least significant first">
</p>
<p align=center><sub>Little-endian: the byte order flips on the way to memory.</sub></p>

It looks backwards on the page, but it is consistent: reading with `mov ebx, [foobar]` collects the four bytes in the same order and gives back `0xabcdef12`.

The same rule holds for smaller sizes. With `ax = 0xabcd`, `mov [foobar], ax` writes `cd` at `foobar+0` and `ab` at `foobar+1`. With `ah` or `al`, one byte, so there is nothing to reorder.

### Mixing sizes

Little-endian becomes visible when you read back with a different size from what you wrote:

```asm
mov eax, 0x12345678
mov [foobar], eax       ; foobar+0..3 = 78 56 34 12
mov bx, [foobar]        ; bx = 0x5678
mov ch, [foobar]        ; ch = 0x78
```

Both reads start at `foobar` and take the lowest-addressed bytes, which are the *least* significant ones.

### Try this one

```asm
mov eax, 0xabcdef       ; eax = 0x00abcdef
mov [foobar], eax
mov [foobar+2], eax
mov [foobar+4], ah
```

What does the six-byte array starting at `foobar` look like at the end?

The first store gives `ef cd ab 00`. The second starts two bytes later, so it overwrites `foobar+2` and `foobar+3` and extends the array to `foobar+5`, giving `ef cd ef cd ab 00`. The third writes `ah = 0xcd` to `foobar+4`, replacing `ab`. Final: `ef cd ef cd cd 00`.

---

<a id="8"></a>

## Sections and Directives: Laying Out Data

An x86 program is divided into **sections**, and you tell the assembler which one you are writing into:

| section | what goes there |
|---|---|
| `.text` | your code |
| `.data` | global data that starts with a value |
| `.bss` | global data that starts uninitialised (just reserved space) |

```asm
section .data
my_favorite_string: db "Here is an initialized value."
some_number: dd 42

section .bss
uninitialized_32byte_buffer: resb 32

section .text
global _start
_start:                      ; the first instruction to run
    mov [uninitialized_32byte_buffer], ah
```

Two kinds of line appear in there, and the difference matters.

**Instructions** (`mov`, `add`, `jmp`) are translated by the assembler into machine-code bytes. **Directives** (`section`, `db`, `global`, `equ`) are instructions *to the assembler*. They shape the output but are not themselves executed.

| directive | meaning |
|---|---|
| `section` | the following lines go into this section |
| `db`, `dw`, `dd`, `dq` | put initialised bytes, words, dwords, qwords into memory |
| `resb`, `resw`, `resd`, `resq` | reserve space, with no initial value |
| `global` | make this symbol visible to the linker |
| `equ` | define a constant at assembly time |

The size names, which you will see everywhere:

| name | size | directive | register example |
|---|---|---|---|
| byte | 8 bits | `db` | `ah`, `al` |
| word | 16 bits | `dw` | `ax`, `bx` |
| dword | 32 bits | `dd` | `eax`, `ebx` |
| qword | 64 bits | `dq` | `rax` (x86-64 only) |

A label's value is the address of the line it names. So after `age: dd 0`, writing `mov ebx, age` puts the *address* in `ebx`, and `mov eax, [age]` puts the *value stored there* in `eax`. The brackets are the entire difference again.

Several values in one directive are laid out back to back:

```
morestuff: dd 96, 42, 99     ; at morestuff, morestuff+4, morestuff+8
stuffstuff: dw 96, 42, 99    ; at +0, +2, +4
bytestuff: db 96, 42, 99     ; at +0, +1, +2
```

---

<a id="9"></a>

## Arrays and Strings

An array is consecutive elements of equal size, so element *n* of an array of *s*-byte elements lives at

> address = base + *n* × *s*

and x86 has an operand form that computes that in one go:

```
mov eax, [arr + ebx*4]     ; eax = arr[ebx], for an array of dwords
```

Here `arr` is the base address, `ebx` is the index, and the `*4` is the element size (the hardware allows scale factors 1, 2, 4, or 8). Compare with E20, where you would shift or add in a loop to build that address by hand.

### Strings

There is no single way to store a string. Every representation has to answer two questions: how are characters encoded, and how do we know where the string ends?

**C-style** strings end with a zero byte:

```
mystring: db "Hello", 0       ; 48 65 6c 6c 6f 00
```

Easy to write, and any length is allowed, but finding the length means walking the whole string, and the body cannot contain a zero byte.

**Pascal-style** strings carry their length in front:

```
mystring: db 5, "Hello"       ; 05 48 65 6c 6c 6f
```

Length is instant and the body can hold any byte, but a one-byte length caps the string at 255 characters.

**Multi-byte encodings** such as UTF-16 use two or more bytes per character, so they can hold other alphabets and emoji, but indexing and length are harder. How the string is *encoded* and how its length is *marked* are independent choices.

---

<a id="10"></a>

## From Reading to Writing

You can now read a line like

```
mov ah, [some_string+ebx]
```

and say which register is written, how many bytes are read and from where. Now we write, and we do it by building six small programs, each one a step past the last. Anything new shows up at the moment a program needs it.

| | E20 | x86 |
|---|---|---|
| Add | `add $3, $1, $2` (three operands) | `add eax, ebx` (the left one is also an input) |
| Branch | `jeq $1, $2, label` (one instruction) | `cmp eax, ebx` then `je label` (two) |
| Stop | `halt` | ask the operating system to end your process |

Every program is built the same way (swap in its name):

```
nasm -f elf -gstabs hello.asm
ld -o hello -m elf_i386 hello.o
./hello
echo $?
```

`nasm` turns text into an object file, `ld` links that into an executable, and `echo $?` shows the exit code of whatever ran last.

---

<a id="11"></a>

## Program 1: Do Nothing

Our first goal is gloriously unambitious: start, then stop without crashing.

```asm
section .text
global _start
_start:
        mov eax, 1              ; the request: exit
        mov ebx, 0              ; the exit code
        int 80h                 ; ask the kernel
```

`_start:` is where execution begins, and `global _start` lets the linker find it. If we just ran out of instructions the processor would carry on into whatever bytes came next and crash, so we ask the operating system to end us. You ask by filling in registers and executing `int 80h` (also written `int 0x80`): `eax` says which request, and for exit, `ebx` is the exit code.

Run it and nothing appears. That is success! `echo $?` prints `0`.

---

<a id="12"></a>

## Program 2: Calculate

Let's work out (7 + 5 - 2) * 2 + 1. We can't print numbers yet, so we cheat politely and hand the answer back as the exit code.

```asm
section .text
global _start
_start:
        mov ebx, 7
        add ebx, 5              ; 12
        sub ebx, 2              ; 10
        imul ebx, 2             ; 20
        inc ebx                 ; 21
        mov eax, 1              ; exit, with ebx as the code
        int 80h
```

The left operand takes the answer. `inc` adds one (`dec` subtracts one). We compute in `ebx` because `eax` is needed for the request number at the end. `echo $?` prints `21`. An exit code is a single byte (0 to 255), so it is a peephole, not a printer.

---

<a id="13"></a>

## Program 3: Say Hello

Your program cannot touch the screen. The hardware belongs to the operating system, and a program that wants something done has to ask. The asking is called a **system call**.

On 32-bit Linux you put your request in registers and execute `int 0x80` (also written `int 80h`). That is a software **interrupt**: the processor stops running your code, jumps into the kernel, the kernel does the job, and execution comes back to the next instruction.

<p align=center>
    <img src="assets/asm-syscall.svg" width="760" alt="eax holds the call number, ebx ecx edx hold the arguments, int 0x80 crosses into the kernel">
</p>
<p align=center><sub>A form with four boxes.</sub></p>

| `eax` | Call | `ebx` | `ecx` | `edx` |
|:-:|---|---|---|---|
| 1 | exit | exit code | | |
| 3 | read | file descriptor | buffer address | most bytes to read |
| 4 | write | file descriptor | buffer address | number of bytes |

A **file descriptor** is a small number naming a source or destination of bytes: 0 is standard input (usually your keyboard), 1 is standard output, 2 is standard error.

```asm
section .data
hello:     db "Hello, world", 10
hello_len  equ $-hello          ; 13

section .text
global _start
_start:
        mov eax, 4              ; write
        mov ebx, 1              ; to standard output
        mov ecx, hello          ; the address, no brackets
        mov edx, hello_len      ; how many bytes
        int 80h

        mov eax, 1              ; exit
        mov ebx, 0
        int 80h
```

`db` lays down bytes, and the 10 is a newline. The string doesn't know its own length, so `equ $-hello` ("here minus the start") has the assembler count for us.

The classic bug is `mov ecx, [hello]`, which hands over the first four *characters* as if they were an address.

---

<a id="14"></a>

## Program 4: Capitalise One Letter

Start with `hello` in memory and print `Hello`, without retyping the string. Letters are just numbers: `'a'` is 97 and `'A'` is 65, and every lowercase letter sits exactly 32 above its capital.

```asm
section .data
msg:     db "hello", 10
msg_len  equ $-msg

section .text
global _start
_start:
        mov al, [msg]           ; load one byte
        sub al, 32              ; 'h' becomes 'H'
        mov [msg], al           ; store it back

        mov eax, 4
        mov ebx, 1
        mov ecx, msg
        mov edx, msg_len
        int 80h

        mov eax, 1              ; exit
        mov ebx, 0
        int 80h
```

The register you name decides how much memory you touch. `al` reads one byte; `eax` would have grabbed `hell` all at once (`0x6c6c6568`, little-endian).

---

<a id="15"></a>

## Program 5: Capitalise Them All

Same three lines, five times over. Copying them is no fun (imagine five hundred letters), so we loop with an index in `ecx`.

```c
i = 0;
do { msg[i] -= 32; i++; } while (i != len);
```

```asm
section .data
msg:  db "hello"
len   equ $-msg                 ; 5: letters only
      db 10

section .text
global _start
_start:
        mov ecx, 0
top:    mov al, [msg+ecx]
        sub al, 32
        mov [msg+ecx], al
        inc ecx
        cmp ecx, len
        jne top

        mov eax, 4
        mov ebx, 1
        mov ecx, msg            ; the loop is done with ecx
        mov edx, len+1          ; letters plus the newline
        int 80h

        mov eax, 1              ; exit
        mov ebx, 0
        int 80h
```

<br>

### Asking "are we done?"

E20 compared and jumped in one instruction. x86 splits the job. First `cmp a, b` computes `a - b`, **throws the result away**, and records facts about it in the **flags**. Then a conditional jump reads those flags.

| Flag | Set when |
|:-:|---|
| `ZF` | the result was zero |
| `SF` | the result's top bit is 1 (looks negative) |
| `CF` | the subtraction needed a borrow (unsigned went below zero) |
| `OF` | the signed result did not fit |

<p align=center>
    <img src="assets/asm-flags.svg" width="760" alt="cmp subtracts, discards the answer and sets flags, then a conditional jump reads the flags">
</p>
<p align=center><sub>One instruction writes the flags, the next reads them.</sub></p>

Here `jne top` means "if `ecx` isn't `len` yet, go again". You will also meet `xor ecx, ecx` (set to zero), and counting down with `dec ecx` followed by `jnz top`, which needs no `cmp` because `dec` sets the flags itself. `mov` leaves the flags alone, but most arithmetic doesn't, so keep each `cmp` right next to its jump.

---

<a id="16"></a>

## Program 6: Only the Letters

Hand program 5 the string `hello, world` and it mangles the comma (44 - 32 = 12, which isn't printable). We want `if (c >= 'a' && c <= 'z') c -= 32;`. Assembly has no `if`, so we test the *opposite* and jump over the body.

```asm
section .data
msg:  db "hello, world"
len   equ $-msg                 ; 12
      db 10

section .text
global _start
_start:
        mov ecx, 0
top:    mov al, [msg+ecx]
        cmp al, 'a'
        jb  next                ; below 'a': leave it
        cmp al, 'z'
        ja  next                ; above 'z': leave it
        sub al, 32
        mov [msg+ecx], al
next:   inc ecx
        cmp ecx, len
        jne top

        mov eax, 4
        mov ebx, 1
        mov ecx, msg
        mov edx, len+1
        int 80h

        mov eax, 1              ; exit
        mov ebx, 0
        int 80h
```

Out comes `HELLO, WORLD`, punctuation intact.

If there were an `else`, the `if` body would need to end with a `jmp` past it. This is the line everybody forgets:

```asm
        cmp eax, 53
        jne else_part
        dec eax
        jmp end_if              ; do not fall into the else
else_part:
        inc eax
end_if:
```

<br>

### Why `jb` and not `jl`?

Is `1000000110010001` bigger than `0000000000110000`? It depends on who is asking.

| | bits | unsigned | two's complement |
|---|---|:-:|:-:|
| `ax` | `0x8191` | 33169 | -32367 |
| `bx` | `0x0030` | 48 | 48 |

The processor cannot know which you meant, so there are two families of jumps. `cmp` is the same for both.

| Meaning | Signed | Unsigned |
|---|:-:|:-:|
| less than | `jl` | `jb` (below) |
| less than or equal | `jle` | `jbe` |
| greater than | `jg` | `ja` (above) |
| greater than or equal | `jge` | `jae` |

<p align=center>
    <img src="assets/asm-signed.svg" width="760" alt="the same bit pattern 0x8191 placed on an unsigned number line and on a signed number line">
</p>
<p align=center><sub>One pattern, two positions.</sub></p>

```asm
cmp ax, bx
jg  somewhere       ; signed:   -32367 > 48 ?   no jump
ja  elsewhere       ; unsigned:  33169 > 48 ?   jumps
```

Equality needs no family: the same bits are equal either way. A good rule of thumb is that numbers that can be negative take `l`/`g`, while addresses, sizes and characters take `b`/`a`.

<br>

### An aside: case in one bit

The two cases differ only in the bit worth 32. So `and al, 0xDF` clears it (uppercase), `or al, 0x20` sets it (lowercase), and `xor al, 0x20` flips it. These are the gates from week one, eight at a time.

---

<a id="17"></a>

## Beyond the Lecture: Reading Input

None of the rest is covered in class. It is here for the curious.

`read` is `write` pointed the other way. You must supply somewhere to put the bytes, and `.bss` is the section for space that starts empty.

```asm
section .bss
buf:    resb 32                 ; reserve 32 bytes

section .text
        mov eax, 3              ; read
        mov ebx, 0              ; from standard input
        mov ecx, buf            ; put it here
        mov edx, 32             ; no more than this
        int 80h                 ; eax = bytes actually read
```

The answer comes back in `eax`: the number of bytes read. Type `Hi!` and press Enter and you get 4, because the newline counts. A result of 0 means the input ended, and a negative result means something went wrong. There is **no** zero terminator added for you: the count is all you have.

Since the system call overwrites `eax`, move the count somewhere safe before you set up the next call.

<br>

### A whole program: shout it back

Read a line, make every lowercase letter uppercase, write it back, exit. The full file is [`code/shout.asm`](code/shout.asm).

<p align=center>
    <img src="assets/asm-plan.svg" width="760" alt="four stages: read into a buffer, uppercase each byte, write the buffer, exit">
</p>
<p align=center><sub>Four jobs, in order.</sub></p>

In ASCII, `'a'` is 97 and `'A'` is 65: every lowercase letter sits exactly 32 above its capital. So the loop body is "if this byte is between `'a'` and `'z'`, subtract 32".

```asm
section .bss
buf:    resb 32

section .text
global _start
_start:
        mov eax, 3              ; read
        mov ebx, 0
        mov ecx, buf
        mov edx, 32
        int 80h

        mov esi, eax            ; esi = number of bytes read
        mov ecx, 0              ; ecx = index
top:    cmp ecx, esi
        jge done
        mov al, [buf+ecx]
        cmp al, 'a'
        jb  next                ; below 'a': leave it
        cmp al, 'z'
        ja  next                ; above 'z': leave it
        sub al, 32
        mov [buf+ecx], al
next:   inc ecx
        jmp top

done:   mov eax, 4              ; write
        mov ebx, 1
        mov ecx, buf
        mov edx, esi            ; exactly as many as we read
        int 80h

        mov eax, 1              ; exit
        mov ebx, 0
        int 80h
```

Trace it with the input `Hi!` followed by Enter:

| `ecx` | byte | in `a`..`z`? | after |
|:-:|:-:|:-:|:-:|
| 0 | `H` (72) | no, below | `H` |
| 1 | `i` (105) | yes | `I` (73) |
| 2 | `!` (33) | no, below | `!` |
| 3 | newline (10) | no, below | newline |

`ecx` reaches 4, which equals `esi`, so we write `HI!` and the newline.

Notice `esi`. We could not keep the count in `eax`, because `al` (part of `eax`) is the byte we are working on. And if someone types more than 32 characters, we only read the first 32: the rest is left waiting for whoever reads next, usually your shell.

<br>

### Multiplying, dividing and shifting

Multiplying and dividing are stranger. Two 32-bit numbers can multiply into a 64-bit answer, so the one-operand `mul` writes the answer across **two** registers, `edx` (high half) and `eax` (low half), written `edx:eax`:

```asm
mov eax, 0x80000000
mov ecx, 4
mul ecx             ; edx = 2, eax = 0
```

<p align=center>
    <img src="assets/asm-muldiv.svg" width="760" alt="div takes the 64-bit number in edx:eax, divides by the operand, and leaves the quotient in eax and the remainder in edx">
</p>
<p align=center><sub>One instruction, two answers.</sub></p>

`div` runs that backwards. It divides the 64-bit number `edx:eax` by its operand, leaves the quotient in `eax` and the remainder in `edx`:

```asm
mov eax, 47
xor edx, edx        ; clear the high half first!
mov ecx, 5
div ecx             ; eax = 9, edx = 2
```

Forget to clear `edx` and you are dividing a gigantic number you never meant to write. If the quotient does not fit in `eax`, the processor raises a fault and your program dies. `div` is unsigned; for signed numbers use `idiv`, after `cdq`, which copies the sign of `eax` into `edx`.

- `shl` and `shr` shift left and right, filling with zeros. Shifting left by *n* multiplies by 2<sup>n</sup>, as long as nothing falls off the top.
- `sar` shifts right but copies the **sign bit**, so negative numbers stay negative.

<p align=center>
    <img src="assets/asm-shift.svg" width="760" alt="the byte 0xF0 shifted right by two: shr fills with zeros giving 0x3C, sar copies the sign bit giving 0xFC">
</p>
<p align=center><sub>Same bits in, different bits in from the left.</sub></p>

After this lecture: the stack, `push` and `pop`, `call` and `ret`, which is how assembly gets functions.
