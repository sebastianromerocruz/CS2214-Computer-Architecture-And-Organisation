; shout.asm: read a line, uppercase it, write it back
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
