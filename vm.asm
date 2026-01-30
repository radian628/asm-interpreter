; %1 - opcode
; %2 - label
%macro jumpInstr 2
cmp rbx, %1
je %2
%endmacro

%macro popsf 1
pop %1
%endmacro

%macro pushsf 1
push %1
%endmacro

%macro simpleBinOp 1
popsf rax
popsf rcx
%1 rcx, rax
pushsf rcx
%endmacro

%macro simpleCompareOp 1
popsf rax
popsf rcx
cmp rcx, rax
mov rax, 0
%1 al
pushsf rax
%endmacro

%macro stkcall 1
mov [r9], r8
add r9, 8
mov r8, %1
%endmacro

; r8 = bytecode
; r9 = fn stack
_run:
  _runLoop:
    mov rbx, [r8]
    jumpInstr 0, _runLoad
    jumpInstr 1, _runAdd
    jumpInstr 2, _runSub
    jumpInstr 3, _runMul
    jumpInstr 4, _runDiv
    jumpInstr 5, _runMod
    jumpInstr 6, _runGreaterThan
    jumpInstr 7, _runLessThan
    jumpInstr 8, _runEqualTo
    jumpInstr 9, _runGreaterEqual
    jumpInstr 10, _runLessEqual
    jumpInstr 11, _runAnd
    jumpInstr 12, _runOr
    jumpInstr 13, _runNot
    jumpInstr 14, _runRef
    jumpInstr 15, _runIfElse
    jumpInstr 16, _runJmpIfTrue
    jumpInstr 17, _runSyscall
    jumpInstr 18, _runCall
    jumpInstr 19, _runRet
    jumpInstr 20, _runJmp
    jumpInstr 21, _runHalt
    jumpInstr 22, _runTop
    jumpInstr 23, _runMemcpy
    jumpInstr 24, _runDup
    jumpInstr 25, _runSyscallw
    jumpInstr 26, _runSwp
    jumpInstr 27, _runSetrsp
    jumpInstr 28, _runReserve
    jumpInstr 29, _runDebug
    jumpInstr 30, _runPushRbp
    jumpInstr 31, _runPopRbp
    jumpInstr 32, _runSetRbp

    _runLoad:
      push qword [r8 + 16]
      add r8, 16
      jmp _finishRunLoop
    
    _runAdd:
      simpleBinOp add
      jmp _finishRunLoop

    _runSub:
      simpleBinOp sub
      jmp _finishRunLoop

    _runMul:
      popsf rax
      popsf rcx
      imul rcx
      pushsf rax
      jmp _finishRunLoop

    _runDiv:
      popsf rcx
      popsf rax
      mov rdx, 0
      idiv rcx
      pushsf rax
      jmp _finishRunLoop

    _runMod:
      popsf rcx
      popsf rax
      mov rdx, 0
      idiv rcx
      pushsf rdx
      jmp _finishRunLoop

    _runGreaterThan:
      simpleCompareOp setg
      jmp _finishRunLoop

    _runLessThan:
      simpleCompareOp setl
      jmp _finishRunLoop

    _runEqualTo:
      simpleCompareOp setz
      jmp _finishRunLoop

    _runGreaterEqual:
      simpleCompareOp setge
      jmp _finishRunLoop

    _runLessEqual:
      simpleCompareOp setle
      jmp _finishRunLoop

    _runAnd:
      simpleBinOp and
      jmp _finishRunLoop

    _runOr:
      simpleBinOp or
      jmp _finishRunLoop

    _runNot:
      popsf rax
      or rax, ~1
      not rax
      pushsf rax
      jmp _finishRunLoop

    ; TODO: rewrite this
    _runRef:
      ; get number of elements to go back in the stack
      popsf rcx
      ; get current ebp into rax
      mov rax, rbp 
      _refLoop:
        cmp rcx, 0
        je _endRefLoop
        ; deref ebp
        mov rax, [rax]
        dec rcx
        jmp _refLoop
      _endRefLoop:
      ; add 8 to saved rax to point to actual stackframe
      add rax, 8
      pushsf rax
      jmp _finishRunLoop

    _runIfElse:
      popsf rax ; else
      popsf rcx ; if
      popsf rdx ; cond

      cmp rdx, 0
      je _runElse
        stkcall rcx
        jmp _finishRunLoopSkipIncrement

      _runElse:
        stkcall rax
        jmp _finishRunLoopSkipIncrement

    _runJmpIfTrue:
      popsf rax ; addr
      popsf rcx ; cond

      ; if false, do nothing
      cmp rcx, 0
      je _finishRunLoop

      ; if true, jump (relative)
      mov r8, rax
      jmp _finishRunLoopSkipIncrement 

    _runSyscall:
      mov rbx, r8
      mov r14, r9
      popsf r9
      popsf r8
      popsf r10
      popsf rdx
      popsf rsi
      popsf rdi
      popsf rax
      syscall
      mov r9, r14
      mov r8, rbx
      jmp _finishRunLoop

    _runCall:
      popsf rax
      stkcall rax
      jmp _finishRunLoopSkipIncrement
      
    _runRet:
      sub r9, 8
      mov r8, [r9]
      jmp _finishRunLoop

    _runJmp:
      popsf r8
      jmp _finishRunLoopSkipIncrement

    _runHalt:
      exit 

    _runTop:
      mov rax, rsp
      pushsf rax
      jmp _finishRunLoop

    _runMemcpy:
      popsf rcx ; count
      popsf rsi ; src
      popsf rdi ; dst

      memcpy rdi, rsi, rcx
      jmp _finishRunLoop

    _runDup:
      pop rax
      push rax 
      push rax
      jmp _finishRunLoop

    _runSyscallw:
      mov rbx, r8
      mov r14, r9
      popsf r9
      popsf r8
      popsf r10
      popsf rdx
      popsf rsi
      popsf rdi
      popsf rax
      syscall
      pushsf rax
      mov r9, r14
      mov r8, rbx
      jmp _finishRunLoop

    _runSwp:
      pop rax
      pop rbx
      push rax
      push rbx
      jmp _finishRunLoop

    _runSetrsp:
      pop rax
      mov rsp, rax
      jmp _finishRunLoop

    _runReserve:
      sub rsp, 8
      jmp _finishRunLoop

    _runDebug:
      jmp _finishRunLoop

    _runPushRbp:
      push rbp
      jmp _finishRunLoop

    _runPopRbp:
      pop rbp
      jmp _finishRunLoop

    _runSetRbp:
      mov rbp, rsp
      jmp _finishRunLoop
      
  _finishRunLoop:
    add r8, 8
  _finishRunLoopSkipIncrement:
    jmp _runLoop