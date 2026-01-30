%include "io.asm"

section .data
  badArgCM: db "Expected exactly one argument (input filename)", 10, 0
  spacesM: db "   ", 0
  newlineM: db 10, 0

  helloWorldFile: db "helloworld.txt", 0

  readIntBuffer: db 21 dup 0

  writeIntBuffer: db 21 dup 0

  tokensTestDst: db 65536 dup 0
  bytecodeTestDst: db 131072 dup 0
  symbolTable: db 32768 dup 0
  jumpStack: db 32768 dup 0
  returnStack: db 32768 dup 0
  globalMemory: db 32768 dup 0

  ;  sourceCodeTest: db '1 2 + 3 * range (4 factorial "str" reverse)', 0
  ; sourceCodeTest: db '1 2 +', 0
  ; sourceCodeTest: db "10 20 +", 0
  ; sourceCodeTest: db "1 asdasd", 0
  ; sourceCodeTest: db "asdasd", 0
  ; sourceCodeTest: db "call", 0
  ; sourceCodeTest: db "2 (2 *) call", 0
  ; sourceCodeTest: db "def dbl (2 *) 2 dbl", 0
  ; sourceCodeTest: db "60 3 0 0 0 0 0 syscall", 0
  ; sourceCodeTest: db `"1234567890test\n" 1 1 2 & 15 0 0 0 syscall`, 0
  ; sourceCodeTest: db `helloworld 1 1 2 & 11 0 0 0 syscall 60 0 0 0 0 0 0 syscall def helloworld ("helloworld\n")`, 0
  ; sourceCodeTest: db `60 4 dbl 0 0 0 0 0 syscall def dbl (2 *)`, 0
  sourceCodeTest: db `60 3 (3 *) call 0 0 0 0 0 syscall`, 0
  ; sourceCodeTest: db `@label jmp 60 1 0 0 0 0 0 syscall @@label 60 2 0 0 0 0 0 syscall`, 0

  %include "compiler-defs.asm"
  %include "preprocessor-defs.asm"

global _start

section .text

%include "string-utils.asm"
%include "tokenizer.asm"
%include "compiler.asm"
%include "vm.asm"
%include "preprocessor.asm"

  ; ptrs to args are pushed onto the stack
  ; and then argc is pushed onto the stack
  _start:
    cmp qword [rsp], 2
    je _skipBadArgC

      errorString badArgCM

    _skipBadArgC:

    mov rax, [rsp + 16]

    loadFileIntoString rax

    _preprocessAsLongAsPossible:
      mov rsi, rax
      call _preprocess
      cmp r13, 1
      je _preprocessAsLongAsPossible


    ; mov rax, 1
    ; mov rdi, 1
    ; mov rsi, intro
    ; mov rdx, introLen
    ; syscall
    mov r8, rax
    mov r9, tokensTestDst
    call _tokenize

    ; mov rax, 1
    ; mov rdi, 1
    ; mov rsi, tokensTestDst
    ; mov rdx, 16384
    ; syscall

    mov r8, tokensTestDst
    mov r9, bytecodeTestDst
    mov r10, symbolTable
    mov r14, jumpStack
    mov r15, globalMemory
    call _compile

    
    ; mov rax, 1
    ; mov rdi, 1
    ; mov rsi, bytecodeTestDst
    ; mov rdx, 16384
    ; syscall

    mov r8, bytecodeTestDst
    mov r9, returnStack
    call _run

    ; writeString readIntBuffer
    mov rax, 60
    syscall
    ret