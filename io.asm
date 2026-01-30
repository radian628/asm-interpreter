
%macro writeString 1
  push rax
  push rsi
  push rdi
  push rdx
  push rcx
    mov rsi, %1
    mov rax, 1
    mov rdi, 1
    mov rdx, 1
  %%readStringLoop:
    syscall
    inc rsi
    cmp byte [rsi], 0
    jne %%readStringLoop
  pop rcx
  pop rdx
  pop rdi
  pop rsi
  pop rax
%endmacro

%macro errorString 1
writeString %1
mov rax, 60
syscall
%endmacro

%macro exit 0
mov rax, 60
syscall
%endmacro

%macro readInt 0
    mov rax, 0
    mov rdi, 0
    mov rsi, readIntBuffer
    mov rdx, 20
    syscall

    ; rax = number to output
    ; rbx = 10
    ; rsi = pointer to buffer
    ; rsi = digits
    ; rcx = digit count
    sub rax, 1
    mov rcx, rax
    mov rsi, readIntBuffer
    mov rax, 0
    mov rbx, 10

  %%mulLoop:
    mul rbx
    xor rdx, rdx
    mov dl, [rsi]
    sub rdx, 48
    add rax, rdx
    inc rsi
    loop %%mulLoop
%endmacro

%macro writeInt 0
  push rax
  push rbx
  push rcx
  push rdx
  push rsi
  push rdi

  mov rdi, writeIntBuffer
  dec rdi

  %%writeIntLoop:
    mov rbx, 10
    mov rdx, 0
    cqo
    div rbx
    mov [rdi], dl
    add byte [rdi], 48

    dec rdi

    cmp rax, 0
    jne %%writeIntLoop

    mov rdx, writeIntBuffer
    sub rdx, rdi
    mov rax, 1
    mov rsi, rdi
    inc rsi
    mov rdi, 1
    syscall

  pop rdi
  pop rsi
  pop rdx
  pop rcx
  pop rbx
  pop rax
%endmacro