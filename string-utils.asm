

%macro memcpy 3
push rsi
push rdi
push rcx
mov rdi, %1 ; dst 
mov rsi, %2 ; src
mov rcx, %3 ; len

; clear direction flag so movsb increments ptrs
cld
; perform memcpy
rep movsb

pop rcx
pop rdi
pop rsi
%endmacro

; rsi = mem1
; rdi = mem2
; rcx = size
; %1 = destination
%macro memeq 1
push rsi
push rdi
cld
repe cmpsb
cmp rcx, 0
jne %%skipEq
  mov %1, 1
  jmp %%skipNotEq
%%skipEq:
  mov %1, 0 
%%skipNotEq:
pop rdi
pop rsi
%endmacro

; %1 - dst
; %2 - src
%macro strcpy 2
  push rsi
  push rdi
  push rax
  push rbx
  mov rsi, %2
  mov rdi, %1
  mov rax, 0

%%strcpyLoop:
  mov rbx, [rsi + rax]
  cmp rbx, 0
  je %%endStrcpyLoop
  mov [rdi + rax], rbx
  inc rax
  jmp %%strcpyLoop

%%endStrcpyLoop:

  pop rbx
  pop rax
  pop rdi
  pop rsi
%endmacro

; length -> rcx 
%macro strlen 1
  push rsi
  push rbx
  mov rsi, %1
  mov rcx, 0

%%strlenLoop:
  mov bl, [rsi + rcx]
  cmp bl, 0
  je %%strlenLoopEnd
  inc rcx
  jmp %%strlenLoop
%%strlenLoopEnd:
  pop rbx
  pop rsi
%endmacro



; returns via r11
; 1 -> equal, 0 -> not equal
%macro streq 2
push rax
push rbx
push rcx
push rdx
push r8
push r9
mov r8, %1
mov r9, %2
mov rcx, 0
mov rax, 0
mov rbx, 0

%%cmpLoop:
  mov dl, [r8 + rcx]
  cmp dl, [r9 + rcx]

  jne %%notEq

  cmp dl, 0
  je %%eq

  inc rcx
  jmp %%cmpLoop 

%%eq:
  mov r11, 1
  jmp %%endStreq

%%notEq:
  mov r11, 0
  jmp %%endStreq

%%endStreq:
  pop r9
  pop r8
  pop rdx
  pop rcx
  pop rbx
  pop rax
%endmacro

; parameter is the size
; returns via rax
%macro crappyMalloc 1
push rdi
push rsi
push rdx
push r10
push r8
push r9
push rcx

mov rsi, %1
mov rax, 9
mov rdi, 0
mov rdx, ~0
; https://www.man7.org/linux/man-pages/man2/mmap.2.html
mov r10, 0x1 | 0x20 ; MAP_SHARED | MAP_ANONYMOUS
mov r8, -1
mov r9, 0
syscall

pop rcx
pop r9
pop r8
pop r10
pop rdx
pop rsi
pop rdi
%endmacro

; load file, given filename
; returns pointer to file via rax
%macro loadFileIntoString 1
push rdi
push rsi
push rdx
push r8
push r9

; open file
mov rdi, %1
mov rax, 2
mov rsi, 0 ; no flags
mov rdx, 0 ; O_RDONLY
syscall
mov r8, rax ; move fd into r8

; determine file size with fstat
sub rsp, 0x90 ; sizeof(struct stat)
mov rax, 5
mov rdi, r8
mov rsi, rsp
syscall

; allocate memory for file
mov rax, [rsp + 0x30] ; offsetof(struct stat, st_size) = 0x30
add rax, 1 ; null terminator
mov r9, rax
crappyMalloc rax
push rax

; read file into memory
mov rax, 0
mov rdi, r8
mov rsi, [rsp]
mov rdx, r9
syscall

; close file
mov rax, 3
mov rdi, r8
syscall

; pop ptr to file str back into rax
pop rax

; pop stat struct off stack
add rsp, 0x90

pop r9
pop r8
pop rdx
pop rsi
pop rdi
%endmacro

