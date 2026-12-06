<h2 align=center>Week XIV</h2>

<h1 align=center>Where Did I Put That? The x86 Stack and Functions</h1>

---

## Sections

1. [**Somewhere to Put Things Down**](#1)
2. [**Program 7: Put It Down, Pick It Up**](#2)
3. [**Program 8: Go There and Come Back**](#3)
4. [**Program 9: Parameters and the Frame**](#4)
5. [**Program 10: Functions That Call Functions**](#5)
6. [**Program 11: Local Variables**](#6)
7. [**Program 12: A Function That Calls Itself**](#7)
8. [**When It Goes Wrong**](#8)
9. [**Try It Yourself**](#9)
10. [**Cheat Sheet**](#10)

---

Our [first six programs](README.md) could add, print, loop and decide, but each was one long piece of code. If you wanted to capitalise two strings, you copied the loop and pasted it. Yuck. Here we give our programs functions, and to do that we need somewhere to put things down while we go off and do something else.

Every program here is built like the earlier ones (swap in its name):

```
nasm -f elf -gstabs gcd.asm
ld -o gcd -m elf_i386 gcd.o
./gcd
echo $?
```

The addresses in the pictures below are short, made-up ones. Real ones are eight hex digits and much harder on the eyes.

---

<a id="1"></a>

## Somewhere to Put Things Down

A stack is a pile of plates: you add to the top and take from the top. The last thing in is the first thing out. That's precisely the shape of function calls, because if `main` calls `f` and `f` calls `g`, then `g` finishes first, then `f`, then `main`. Whatever was saved most recently is wanted back first.

On x86 the stack is nothing exotic. It's a stretch of ordinary memory, plus one register, `esp` (the **stack pointer**), holding the address of the most recently pushed item. Linux has already pointed `esp` somewhere sensible by the time `_start` runs, so you don't set it up.

<br>

### Push and pop

| Instruction | The same thing, spelled out |
|---|---|
| `push ebx` | `sub esp, 4` then `mov [esp], ebx` |
| `pop ebx` | `mov ebx, [esp]` then `add esp, 4` |

The 4 is there because we're pushing 32-bit values.

<br>

### It grows downward

This is the part that trips everyone up. Pushing makes `esp` **smaller**. In our pictures higher addresses are at the top, so the pile hangs downward like stalactites, and the "top of the stack" is the item lowest on the page.

```
address
 ffd0    ...      whatever was already there
 ffcc    5        first push
 ffc8    9        second push   <- esp
```

---

<a id="2"></a>

## Program 7: Put It Down, Pick It Up

Let's swap `ebx` and `ecx` without borrowing a third register.

```asm
section .text
global _start
_start:
        mov ebx, 5
        mov ecx, 9
        push ebx
        push ecx
        pop ebx
        pop ecx
        mov eax, 1
        int 80h
```

| After | `esp` | `[ffcc]` | `[ffc8]` | `ebx` | `ecx` |
|---|:-:|:-:|:-:|:-:|:-:|
| the two `mov`s | `ffd0` | | | 5 | 9 |
| `push ebx` | `ffcc` | 5 | | 5 | 9 |
| `push ecx` | `ffc8` | 5 | 9 | 5 | 9 |
| `pop ebx` | `ffcc` | 5 | *9* | **9** | 9 |
| `pop ecx` | `ffd0` | *5* | *9* | 9 | **5** |

The values in italics are still sitting in memory, but they're below the stack pointer, so they aren't ours any more. The next push will scribble over them.

`push` copies: the register it read is unchanged. And because pops come back in reverse order, popping into `ebx` first hands it the 9. `echo $?` shows 9.

Notice that `esp` ends where it started. A well-behaved piece of code leaves the stack the height it found it.

---

<a id="3"></a>

## Program 8: Go There and Come Back

We want to print `hello`, capitalise it, and print it again, writing the printing code only once.

Why not `jmp`? We could certainly jump to the printing code. But at the end of it, where would we jump? The first time we want one place and the second time another, and a `jmp`'s target is fixed when you write it. We need to remember, while the program runs, where we came from.

So we put it on the stack:

- `call print` pushes the address of the **next** instruction (the *return address*), then jumps to `print`.
- `ret` pops that address and jumps to it.

The processor keeps the address of the next instruction in a register called `eip`. You can't `mov` into or out of it, but `call` pushes it and `ret` pops into it.

```asm
section .data
msg:    db "hello", 10
section .text
global _start
print:
        mov eax, 4
        mov ebx, 1
        mov ecx, msg
        mov edx, 6
        int 80h
        ret
shout:
        mov ecx, 0
top:    sub byte [msg+ecx], 32
        inc ecx
        cmp ecx, 5
        jne top
        ret
_start:
        call print
        call shout
        call print
        mov eax, 1
        mov ebx, 0
        int 80h
```

It prints `hello`, then `HELLO`. During each call, the stack holds exactly one thing, the way home:

```
first  call print:    ffcc   address of "call shout"          <- esp
       call shout:    ffcc   address of the second "call print"
second call print:    ffcc   address of "mov eax, 1"
```

Same slot, three different addresses. That's what `jmp` couldn't do.

There's one new instruction form in `shout`: `sub byte [msg+ecx], 32` loads, subtracts and stores in one go, straight on memory. Neither operand says how big the thing is, so we have to write `byte`.

Execution starts at `_start` even though two functions appear above it. The label decides, not the position in the file.

---

<a id="4"></a>

## Program 9: Parameters and the Frame

`shout` only ever works on `msg`. Now we want one function for any string, so the caller has to tell it **where** the string is and **how long** it is.

<br>

### The agreement

None of this is enforced by the processor. It's an agreement between the code that calls and the code being called:

1. The caller pushes the parameters **right to left**, then `call`s. For `caps(a, 5)` that's `push 5`, then `push a`.
2. The function returns with `ret n`, which pops the return address and then discards `n` bytes of parameters. This is **callee clean-up**.
3. An answer, if there is one, comes back in `eax`.

The 8 in `ret 8` is *not* a return value. It's a number of bytes to throw away. (The other style, caller clean-up, uses a plain `ret` followed by `add esp, 8` back in the caller. Either works as long as both sides agree.)

<br>

### Prologue and epilogue

Inside the function we need to find the parameters. We could count from `esp`, but `esp` moves with every push. So we copy it into `ebp`, the **base pointer**, and leave `ebp` put for the whole function. Our caller might be using `ebp` the same way, so we save theirs first.

```asm
        push ebp                ; prologue: save the caller's ebp
        mov ebp, esp            ;           plant our flag
        ...
        mov esp, ebp            ; epilogue: drop anything above the flag
        pop ebp                 ;           give the caller theirs back
        ret 8
```

After the prologue, the layout is always this:

| Address | Holds | Put there by |
|---|---|---|
| `[ebp+12]` | second parameter | caller: `push` |
| `[ebp+8]` | first parameter | caller: `push` |
| `[ebp+4]` | return address | `call` |
| `[ebp]` | the caller's `ebp` | callee: `push ebp` |
| `[ebp-4]` | first local | callee: `sub esp` |

Everything one call owns here is called its **stack frame**.

<br>

### The program

```asm
section .data
a:      db "hello", 10
b:      db "world", 10
section .text
global _start
caps:
        push ebp
        mov ebp, esp
        mov ebx, [ebp+8]
        mov ecx, [ebp+12]
letter: sub byte [ebx], 32
        inc ebx
        dec ecx
        jnz letter
        mov esp, ebp
        pop ebp
        ret 8
_start:
        push 5
        push a
        call caps
        push 5
        push b
        call caps
        mov eax, 4
        mov ebx, 1
        mov ecx, a
        mov edx, 12
        int 80h
        mov eax, 1
        mov ebx, 0
        int 80h
```

It prints `HELLO` and `WORLD` on two lines. The single `write` of 12 bytes works because the two strings sit next to each other in memory, newlines included.

Here is the stack during the first call, just after `mov ebp, esp`:

```
 ffcc   5                 [ebp+12]   length
 ffc8   address of a      [ebp+8]    which string
 ffc4   return address    [ebp+4]
 ffc0   0                 [ebp]      saved ebp      <- esp, ebp
```

On the second call the picture is identical except that `[ebp+8]` holds the address of `b`. The very same instruction, `mov ebx, [ebp+8]`, now finds a different string. That's what a parameter is!

---

<a id="5"></a>

## Program 10: Functions That Call Functions

We'll split the work. `toupper` takes one character and hands back its capital. `toupper_string` walks a string, calling `toupper` on every character. This time the string ends with a zero byte, so no length is needed.

```asm
section .data
msg:    db "hello, world", 10, 0
section .text
global _start
toupper:
        push ebp
        mov ebp, esp
        mov eax, [ebp+8]
        cmp al, 'a'
        jb done
        cmp al, 'z'
        ja done
        sub al, 32
done:   pop ebp
        ret 4
toupper_string:
        push ebp
        mov ebp, esp
        mov ebx, [ebp+8]
again:  xor ecx, ecx
        mov cl, [ebx]
        cmp cl, 0
        je finish
        push ecx
        call toupper
        mov [ebx], al
        inc ebx
        jmp again
finish: pop ebp
        ret 4
_start:
        push msg
        call toupper_string
        mov eax, 4
        mov ebx, 1
        mov ecx, msg
        mov edx, 13
        int 80h
        mov eax, 1
        mov ebx, 0
        int 80h
```

It prints `HELLO, WORLD`.

`xor ecx, ecx` before `mov cl, [ebx]` matters because we push all four bytes of `ecx`, and we want the other three to be zero.

While `toupper` is running on the first letter, there are two frames:

```
 ffcc   address of msg        toupper_string's parameter
 ffc8   return address        back to _start
 ffc4   saved ebp (0)         toupper_string's frame
 ffc0   104  ('h')            toupper's parameter
 ffbc   return address        back into toupper_string
 ffb8   saved ebp (ffc4)      toupper's frame      <- esp, ebp
```

Each saved `ebp` points at the frame before it. When a debugger shows you who called whom, it is walking that chain.

<br>

### Who may change which register?

`toupper_string` keeps its place in the string in `ebx`, *across a call*. That's only safe because `toupper` never touches `ebx`. Your stack frame is private, but there's only one set of registers and everybody shares it.

If a function needs a register its caller is relying on, save it and put it back:

```asm
toupper_string:
        push ebp
        mov ebp, esp
        push ebx                ; keep the caller's ebx
        ...
        pop ebx                 ; give it back (before popping ebp!)
        pop ebp
        ret 4
```

The usual convention for C compilers on 32-bit x86 is that a function must preserve `ebx`, `esi`, `edi` and `ebp`, and may freely change `eax`, `ecx` and `edx`.

---

<a id="6"></a>

## Program 11: Local Variables

How many lowercase letters are in `Hi there!`? We'll keep the count in a **local variable**, a bit of space belonging to this call alone.

To reserve space, move `esp` down and leave a gap. `sub esp, 4` gives you four bytes, reached as `[ebp-4]`. Parameters are *above* `ebp` (plus) and locals are *below* it (minus). Two locals would be `sub esp, 8`. Nothing is initialised for you, so the slot holds whatever was lying there.

```asm
section .data
msg:    db "Hi there!", 0
section .text
global _start
count:
        push ebp
        mov ebp, esp
        sub esp, 4
        mov dword [ebp-4], 0
        mov ebx, [ebp+8]
again:  mov al, [ebx]
        cmp al, 0
        je done
        cmp al, 'a'
        jb skip
        cmp al, 'z'
        ja skip
        inc dword [ebp-4]
skip:   inc ebx
        jmp again
done:   mov eax, [ebp-4]
        mov esp, ebp
        pop ebp
        ret 4
_start:
        push msg
        call count
        mov ebx, eax
        mov eax, 1
        int 80h
```

`echo $?` shows 6: `i`, `t`, `h`, `e`, `r`, `e`.

```
 ffcc   address of msg        [ebp+8]
 ffc8   return address        [ebp+4]
 ffc4   saved ebp             [ebp]      <- ebp
 ffc0   count                 [ebp-4]    <- esp
```

Two things to notice. We copy the count into `eax` **before** the epilogue, because after `mov esp, ebp` the local's slot is free space. (Handing out the address of a local after returning is the same mistake in C++.) And that one `mov esp, ebp` frees every local at once, however many there were.

Why not just put the count in `.data`? Then there would be one `count`, shared by every call. A local is fresh each time, which is about to matter a great deal.

---

<a id="7"></a>

## Program 12: A Function That Calls Itself

Euclid's method for the greatest common divisor is over two thousand years old and still how it's done:

```c
int gcd(int x, int y) {
    if (y == 0)
        return x;
    else
        return gcd(y, x % y);
}
```

We need a remainder, and for that there's `div`. It divides the 64-bit number formed by `edx` and `eax` together by its operand, leaving the quotient in `eax` and the remainder in `edx`. So **clear `edx` first**, or you'll be dividing some enormous number you never meant to write.

```asm
section .text
global _start
gcd:
        push ebp
        mov ebp, esp
        cmp dword [ebp+12], 0
        je base
        xor edx, edx
        mov eax, [ebp+8]
        div dword [ebp+12]
        push edx
        push dword [ebp+12]
        call gcd
        jmp leave_it
base:   mov eax, [ebp+8]
leave_it:
        mov esp, ebp
        pop ebp
        ret 8
_start:
        push 15
        push 25
        call gcd
        mov ebx, eax
        mov eax, 1
        int 80h
```

`echo $?` shows 5. Note the `dword` on the three memory operands: nothing else tells the assembler how big they are.

`call gcd` inside `gcd` is not special in any way. It pushes a return address and jumps, as always. The chain of calls is

```
gcd(25, 15)  ->  gcd(15, 10)  ->  gcd(10, 5)  ->  gcd(5, 0)  =  5
```

At the deepest point four frames exist at once:

| Frame | `x`, at `[ebp+8]` | `y`, at `[ebp+12]` | Waiting to return to |
|:-:|:-:|:-:|---|
| 1 | 25 | 15 | `_start` |
| 2 | 15 | 10 | frame 1 |
| 3 | 10 | 5 | frame 2 |
| 4 | 5 | 0 | frame 3 |

There's **one copy of the code and four frames of data**. `[ebp+8]` finds a different number depending on where `ebp` is pointing right now.

On the way back up, each frame does nothing but its epilogue. The answer rides along in `eax`, and `esp` ends exactly where it began. Recurse without ever reaching a base case, though, and the frames march downward until they run out of room. That's a stack overflow.

---

<a id="8"></a>

## When It Goes Wrong

`ret` trusts whatever is on top of the stack completely. It has no idea whether that number is really a return address.

| Mistake | What happens |
|---|---|
| forgetting `ret` | execution runs straight on into the next function; labels are not walls |
| a `push` with no `pop` inside a function | `ret` pops your value and jumps to it |
| plain `ret` where `ret 8` was agreed | the parameters pile up, 8 bytes per call |
| `ret 2` for two dword parameters | it counts **bytes**, so you wanted `ret 8` |
| popping before `mov esp, ebp` | you pop a local into `ebp` |
| trusting a register across a call | the callee quietly overwrites it |
| forgetting to initialise a local | you get leftovers from earlier |

That "`ret` trusts the top" rule is also behind a famous family of security holes, where too much input overflows a buffer on the stack and replaces the return address.

<br>

### A broken Fibonacci

Here `fib(0)` and `fib(1)` are both 1, the argument arrives in `eax`, and values are "saved" in registers:

```asm
section .text
global _start
fib:
        cmp eax, 2
        jae recurse
        mov eax, 1
        jmp done
recurse:
        mov ebx, eax            ; keep n in ebx
        dec eax
        call fib                ; fib(n-1)
        mov ecx, eax            ; keep that result in ecx
        mov eax, ebx
        sub eax, 2
        call fib                ; fib(n-2)
        add eax, ecx
done:   ret
_start:
        mov eax, 5
        call fib
        mov ebx, eax
        mov eax, 1
        int 80h
```

`fib(5)` should be 8. Can you see why it isn't?

<details>
<summary>Answer</summary>

There is only one `ebx` and one `ecx` in the whole machine. The recursive call runs this very same code, which writes its own values into them. By the time it returns, your `n` and your result are gone. The program doesn't crash, it just gives a wrong number, which is the worst kind of bug. Keep anything you need after a call on the stack.

</details>

<br>

The repaired version does exactly that:

```asm
section .text
global _start
fib:
        push ebp
        mov ebp, esp
        mov eax, [ebp+8]
        cmp eax, 2
        jae recurse
        mov eax, 1
        jmp done
recurse:
        dec eax
        push eax
        call fib
        push eax
        mov eax, [ebp+8]
        sub eax, 2
        push eax
        call fib
        pop ebx
        add eax, ebx
done:   pop ebp
        ret 4
_start:
        push 10
        call fib
        mov ebx, eax
        mov eax, 1
        int 80h
```

`fib(10)` is 89, and `echo $?` agrees.

---

<a id="9"></a>

## Try It Yourself

Do these on paper, drawing the stack, before you open an answer.

1. What are `eax`, `ebx` and `ecx` afterwards, and where is `esp` compared with where it began?

```asm
mov eax, 1
mov ebx, 2
mov ecx, 3
push eax
push ebx
push ecx
pop eax
pop ebx
```

<details>
<summary>Answer</summary>

`eax` = 3, `ebx` = 2, `ecx` = 3. `esp` is 4 bytes lower, since there were three pushes and two pops.

</details>

2. What does `eax` get, and what number belongs after `ret`?

```asm
        push 30
        push 20
        push 10
        call f
        ...
f:      push ebp
        mov ebp, esp
        mov eax, [ebp+12]
        ...
        ret ?
```

<details>
<summary>Answer</summary>

`[ebp+8]` is 10, so `eax` = 20. Three dwords of parameters means `ret 12`.

</details>

3. Trace the repaired Fibonacci with `push 3`. What is the exit code?

<details>
<summary>Answer</summary>

The exit code is 3: `fib(3)` = `fib(2)` + `fib(1)`, and `fib(2)` = `fib(1)` + `fib(0)` = 2.

</details>

4. Change program 12 to compute `gcd(48, 18)`. How many frames exist at the deepest point?

<details>
<summary>Answer</summary>

Push 18, then 48. The chain is (48, 18), (18, 12), (12, 6), (6, 0): four frames, and the answer is 6.

</details>

---

<a id="10"></a>

## Cheat Sheet

| Instruction | Does |
|---|---|
| `push x` | `esp -= 4`, store `x` at `[esp]` |
| `pop x` | load `[esp]` into `x`, `esp += 4` |
| `call f` | push the next instruction's address, jump to `f` |
| `ret` | pop an address, jump to it |
| `ret n` | the same, then `esp += n` |

```
caller:   push parameters, right to left
          call f
callee:   push ebp
          mov ebp, esp
          sub esp, N            ; locals, if any
          ...                   ; answer goes in eax
          mov esp, ebp
          pop ebp
          ret M                 ; M = bytes of parameters
```
