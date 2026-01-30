
; %1 - opcode
; %2 - identifier
%macro builtin 2
  mov rcx, %1
  streq rax, %2
  cmp r11, 1
  je _useBuiltinOpcode
%endmacro

%define IDENT_FN_USE 0
%define IDENT_LABEL_USE 1
%define IDENT_LABEL_DEF 2
%define IDENT_FN_DEF 3
; builtins are 4 + opcode (at least 4)
%define IDENT_BUILTIN 4

; sets rcx to 4 + opcode
%macro identTypeBuiltin 2
push r8
push r9

mov rcx, %1
add rcx, IDENT_BUILTIN 
mov r9, %2
streq rax, r9

pop r9
pop r8
cmp r11, 1
je _getIdentifierTypeBuiltin

%endmacro

; rax = pointer to ident string
; rax = return value
; rdx = nonzero if there is a preceding `def`
_getIdentifierType:
  push rbx

  identTypeBuiltin 1, symbolAdd
  identTypeBuiltin 2, symbolSub
  identTypeBuiltin 3, symbolMul
  identTypeBuiltin 4, symbolDiv
  identTypeBuiltin 5, symbolMod
  identTypeBuiltin 6, symbolGreaterThan
  identTypeBuiltin 7, symbolLessThan
  identTypeBuiltin 8, symbolEqual
  identTypeBuiltin 9, symbolGreaterEqual
  identTypeBuiltin 10, symbolLesserEqual
  identTypeBuiltin 11, symbolLogicalAnd
  identTypeBuiltin 12, symbolLogicalOr
  identTypeBuiltin 13, symbolLogicalNot
  identTypeBuiltin 14, symbolRef
  identTypeBuiltin 15, symbolIfElse
  identTypeBuiltin 16, symbolJmpIfTrue
  identTypeBuiltin 17, symbolSyscall
  identTypeBuiltin 18, symbolCall
  identTypeBuiltin 19, symbolRet
  identTypeBuiltin 20, symbolJmp
  identTypeBuiltin 22, symbolTop
  identTypeBuiltin 23, symbolMemcpy
  identTypeBuiltin 24, symbolDup
  identTypeBuiltin 25, symbolSyscallw
  identTypeBuiltin 26, symbolSwp
  identTypeBuiltin 27, symbolSetrsp
  identTypeBuiltin 28, symbolReserve
  identTypeBuiltin 29, symbolDebug
  identTypeBuiltin 30, symbolPushRbp
  identTypeBuiltin 31, symbolPopRbp
  identTypeBuiltin 32, symbolSetRbp

  cmp rdx, 1
  jae _getIdentifierTypePrecedingDef

    mov bl, [rax]
    cmp bl, '@'
    jne _getIdentifierTypeFnUse
      mov bl, [rax + 1]
      cmp bl, '@'
      je _getIdentifierTypeLabelDef
        ; label use identifier
        mov rax, IDENT_LABEL_USE
        jmp _finishGetIdentifierType

      ; label definition identifier
      _getIdentifierTypeLabelDef:
        mov rax, IDENT_LABEL_DEF
        jmp _finishGetIdentifierType

    ; function use identifier
    _getIdentifierTypeFnUse:
      mov rax, IDENT_FN_USE
      jmp _finishGetIdentifierType

  ; function definition identifier
  _getIdentifierTypePrecedingDef:
    mov rax, IDENT_FN_DEF
    ; writeString debugMsgFnDef
    jmp _finishGetIdentifierType

  _getIdentifierTypeBuiltin:
    mov rax, rcx
    jmp _finishGetIdentifierType

  _finishGetIdentifierType:
  pop rbx
  ret

; rax = pointer to token
; rcx = return value
_getTokenSize:
  push rax
  push rbx
  push rdx
   
  mov bl, [rax]

  cmp bl, 0
  je _getTokenSizeIdentifier
  cmp bl, 1
  je _getTokenSizeNumber
  cmp bl, 2
  je _getTokenSizeStringLiteral
  cmp bl, 3
  je _getTokenSizeOpenParen
  cmp bl, 4
  je _getTokenSizeCloseParen
  cmp bl, 5
  je _getTokenSizeDef

  _getTokenSizeIdentifier:
  _getTokenSizeStringLiteral:
    add rax, 1
    strlen rax
    add rcx, 2
    jmp _finishGetTokenSize

  _getTokenSizeOpenParen:
  _getTokenSizeCloseParen:
  _getTokenSizeDef:
    mov rcx, 1
    jmp _finishGetTokenSize

  _getTokenSizeNumber:
    mov rcx, 9
    jmp _finishGetTokenSize

  _finishGetTokenSize:
  pop rdx
  pop rbx
  pop rax
  ret


; rax = pointer to operand
; rdx = nonzero if there is a preceding `def`
; rcx = return value
_getOperandSize:
  push rbx
  push r8
  ; token type
  mov bl, [rax]

  cmp bl, 0
  je _getOpSizeIdentifier
  cmp bl, 1
  je _getOpSizeNumber
  cmp bl, 2
  je _getOpSizeStringLiteral
  cmp bl, 3
  je _getOpSizeOpenParen
  cmp bl, 4
  je _getOpSizeCloseParen
  cmp bl, 5
  je _getOpSizeDef

  _getOpSizeIdentifier:

    add rax, 1
    call _getIdentifierType

    cmp rax, IDENT_FN_USE
    je _getOpSizeIdentifierFnUse
    cmp rax, IDENT_LABEL_USE
    je _getOpSizeIdentifierLabelUse
    cmp rax, IDENT_LABEL_DEF
    je _getOpSizeIdentifierLabelDef
    cmp rax, IDENT_FN_DEF
    je _getOpSizeIdentifierFnDef
    cmp rax, IDENT_BUILTIN
    jge _getOpSizeIdentifierBuiltin

    _getOpSizeIdentifierFnUse:
      mov rcx, 32
      jmp _finishGetOperandSize

    _getOpSizeIdentifierBuiltin:
      mov rcx, 8
      jmp _finishGetOperandSize
      
    _getOpSizeIdentifierLabelUse:
      mov rcx, 24
      jmp _finishGetOperandSize

    _getOpSizeIdentifierFnDef:
    _getOpSizeIdentifierLabelDef:
      mov rcx, 0
      jmp _finishGetOperandSize

  _getOpSizeNumber:
    mov rcx, 24
    jmp _finishGetOperandSize

  _getOpSizeStringLiteral: 
    mov rcx, 24
    jmp _finishGetOperandSize

  _getOpSizeOpenParen:
    cmp rdx, 1
    jae _getOpSizeDefOpenParen

      ; open paren for an anonymous fn definition (size = 56)
      mov rcx, 56 
      inc rax
      jmp _finishGetOperandSize

      ; open paren for a fn definition with `def` (size = 0)
    _getOpSizeDefOpenParen:
      mov rcx, 0
      inc rax
      jmp _finishGetOperandSize

  _getOpSizeCloseParen:
    mov rcx, 8
    inc rax
    jmp _finishGetOperandSize

  _getOpSizeDef:
    mov rcx, 0
    inc rax
    jmp _finishGetOperandSize

  _finishGetOperandSize:
  pop r8
  pop rbx
  ret


; r8 = src buffer
; r10 = symbol table buffer
; r14 = global memory buffer (for string literals)
; r15 = local scope stack
; rsi = memory for storing anon fn scope names
_resolveDefinitions:
  push rbp
  mov rbp, rsp
  
  mov rdx, 0
  mov rdi, 0 ; index into dst buffer
  mov r12, 0 ; last variable definition name pointer   
  mov r13, 0 ; index into symbol table buffer

  mov qword [r10], 0

  _resolveDefinitionsLoop:
    mov rax, r8
    call _getOperandSize
    push rcx ; save op size on the stack to use it later

    mov bl, byte [r8]

    cmp bl, 0
    je _resolveDefinitionsIdentifier
    cmp bl, 2
    je _resolveDefinitionsStringLiteral
    cmp bl, 3
    je _resolveDefinitionsOpenParen
    cmp bl, 4
    je _resolveDefinitionsCloseParen
    cmp bl, 5
    je _resolveDefinitionsDef
    cmp bl, 6
    je _finishResolvingDefinitions
    cmp bl, 5
    jbe _skipResolvingDefinitions

    mov rax, 0
    mov al, bl
    writeInt 
    errorString errorMsgBadOpcode

    _resolveDefinitionsStringLiteral:
      ; point to str literal
      mov rax, r8
      add rax, 1

      strlen rax

      ; add string literal to symbol table
      mov [r10], r14
      
      ; start dummy byte
      mov byte [r14], 1
      inc r14

      ; add string literal value to symbol table
      mov [r10 + 8], r14
      ; zero out next symbol table value
      mov qword [r10 + 16], 0
      add r10, 24

      ; copy to global memory
      memcpy r14, rax, rcx

      ; point to next spot in global memory
      add r14, rcx

      ; null terminator
      inc r14
      mov byte [r14], 0

      jmp _skipResolvingDefinitions

    _resolveDefinitionsIdentifier:
      ; set rax to a pointer to the identifier name
      mov rax, r8
      add rax, 1
      ; get the type of the identifier in rax
      call _getIdentifierType

      cmp rax, IDENT_LABEL_DEF
      je _resolveDefinitionsIdentifierLabelDef
      cmp rax, IDENT_FN_DEF
      je _resolveDefinitionsIdentifierFnDef
      jmp _skipResolvingDefinitions

      _resolveDefinitionsIdentifierLabelDef:
        mov rax, r8
        add rax, 2 ; add 2 to skip opcode and first '@'
        mov [r10], rax
        ; load in ptr to label
        mov rax, r9
        add rax, rdi
        mov [r10 + 8], rax
        mov qword [r10 + 16], 0 ; no inner scope pointer
        mov qword [r10 + 24], 0 ; zero out next thing  
        add r10, 24
        jmp _skipResolvingDefinitions
        
      _resolveDefinitionsIdentifierFnDef:
        ; load in r8 + rsi + 1 (string addr)
        mov rax, r8
        add rax, 1
        mov [r10], rax
        ; load in pointer to start of fn
        mov rax, r9
        add rax, rdi
        mov [r10 + 8], rax
        ; local scope
        crappyMalloc 8192 
        mov [r10 + 16], rax
        mov qword [r10 + 24], 0
        add r10, 24
        mov [r15], r10 ; push to symbol table stack
        add r15, 8
        mov r10, rax
        jmp _skipResolvingDefinitions

    _resolveDefinitionsOpenParen:
      cmp rdx, 0
      jne _resolveDefinitionsNotAnonymousFunction

        ; add entry to symbol table
        mov [r10], rsi
        mov qword [r10 + 8], 0
        crappyMalloc 8192
        mov [rsi], rax
        add rsi, 8
        mov [r10 + 16], rax
        mov qword [r10 + 24], 0
        add r10, 24

        ; push local scope
        mov [r15], r10
        add r15, 8
        mov r10, rax

      _resolveDefinitionsNotAnonymousFunction:
        mov rdx, 0
        jmp _skipResolvingDefinitions

    _resolveDefinitionsCloseParen:
      sub r15, 8
      mov r10, [r15]
      jmp _skipResolvingDefinitions

    _resolveDefinitionsDef:
      mov rdx, 1

    _skipResolvingDefinitions:
    pop rcx ; pop operand size into ecx
    add rdi, rcx ; increment size

    ; go to next token
    mov rax, r8
    call _getTokenSize
    mov rax, rcx
    ; writeInt
    ; writeString newline
    add r8, rcx
    jmp _resolveDefinitionsLoop

  _finishResolvingDefinitions:
    pop rcx
  
  pop rbp
  ret

; r10 = symbol table buffer
; rax = pointer to string to look up
; returns via rax (ptr to string if found, 0 if not)
_lookupSymbolTable:
  push r10
  push r11
  _lookupSymbolTableLoop:
    ; check if we've reached the end of the symbol table
    cmp qword [r10], 0
    je _notFoundSymbol

    streq rax, [r10]
    cmp r11, 1
    je _foundSymbol

    add r10, 24
    jmp _lookupSymbolTableLoop
  
  _foundSymbol:
    mov rax, r10
    pop r11
    pop r10
    ret

  _notFoundSymbol:
    pop r11
    pop r10
    mov rax, 0;
    ret

; r10 = symbol table buffer
; rax = pointer to string to look up
; returns via rax
; r14 = function jump stack
; r15 = offset into function jump stack 
_lookupSymbolTableTree:
  push r15
  push rbx

  cmp r15, 0
  je _tryGlobalSymbolTable

  _lookupLocalSymbolTablesLoop:
    sub r15, 16
    cmp r15, -16 
    je _tryGlobalSymbolTable

    cmp qword [r14 + r15 + 8], 0
    je _lookupLocalSymbolTablesLoop

    mov rbx, rax
    push r10
    mov r10, [r14 + r15 + 8]
    call _lookupSymbolTable
    pop r10
    cmp rax, 0
    jne _lookupSymbolTableTreeEnd
    mov rax, rbx
    
    jmp _lookupLocalSymbolTablesLoop

  _tryGlobalSymbolTable:

    call _lookupSymbolTable

  _lookupSymbolTableTreeEnd:

    pop rbx
    pop r15
    ret


; r8 = src buffer
; r9 = dst buffer
; r10 = symbol table buffer
; r14 = function jump stack
; r15 = global memory buffer
_compile:
  push rbp
  mov rbp, rsp

  push r10
  push r14
  push r15
  push r8
  mov r14, r15
  crappyMalloc 16384
  mov r15, rax
  crappyMalloc 16384
  mov rsi, rax
  push rsi
  call _resolveDefinitions
  _afterResolveDefinitions:
  pop rsi
  pop r8
  pop r15
  pop r14
  pop r10

  push rsi ; [rbp - 8] is the anon fn scope buffer

  ; writeString debugMsgGotPastDefPass

  mov rbx, 0
  mov rsi, 0 ; index into src buffer
  mov rdi, 0 ; index into dst buffer
  mov r12, 0 ; last variable definition name pointer   
  mov r13, 0 ; index into symbol table buffer
  mov r15, 0 ; index into function jump stack

  _compileLoop:

    ; get operand size and push it to stack
    mov rax, r8
    add rax, rsi
    mov rdx, r12
    call _getOperandSize

    ; mov rax, 1
    ; mov rdi, 1
    ; mov rsi, r10
    ; mov rdx, 16384
    ; syscall
    ; mov rax, 60
    ; syscall

    push rcx

    ; get token type into bl
    mov bl, byte [r8 + rsi]
    inc rsi
    
    ; select based on token type
    cmp bl, 0
    je _compileIdentifier
    cmp bl, 1
    je _compileNumber
    cmp bl, 2
    je _compileStringLiteral
    cmp bl, 3
    je _compileOpenParen
    cmp bl, 4
    je _compileCloseParen
    cmp bl, 5
    je _compileDefinition
    cmp bl, 6
    je _doneCompiling

    _compileIdentifier:
      mov rax, r8
      add rax, rsi
      mov rdx, r12
      call _getIdentifierType

      cmp rax, IDENT_FN_USE
      je _compileIdentifierFnUse
      cmp rax, IDENT_LABEL_USE
      je _compileIdentifierLabelUse
      ; cmp rax, IDENT_LABEL_DEF
      ; je _compileIdentifierLabelDef
      ; cmp rax, IDENT_FN_DEF
      ; je _compileIdentifierFnDef
      cmp rax, IDENT_BUILTIN
      jge _compileIdentifierBuiltin
      jmp _finishCompileIdentifier

      _compileIdentifierLabelUse:
      nop
      _compileIdentifierFnUse:
        mov qword [r9 + rdi], 0
        mov qword [r9 + rdi + 8], 8
        
        ; get identifier name in rax
        ; and look it up in symbol table
        mov rax, r8
        add rax, rsi
        call _lookupSymbolTableTree
        cmp rax, 0
        jne _skipUnknownIdentifierError

          _debugUnknownIdent:

          ; print error abt symbol not found
          writeString errorMsgUnknownIdentifier
          mov rax, r8
          add rax, rsi
          writeString rax
          writeString newline
          exit

        _skipUnknownIdentifierError:
          ; make sure rax is pointing to a function ptr
          ; and not the identifier string
          add rax, 8
          ; get fn ptr in rax
          mov rax, [rax]
          ; load fn ptr into bytecode
          mov qword [r9 + rdi + 16], rax
          ; even though we only need to `call` for fn identifiers,
          ; this isn't an issue because this instr will be
          ; overwritten by the next
          mov qword [r9 + rdi + 24], 18
          jmp _finishCompileIdentifier

        _compileIdentifierBuiltin:
          ; builtin opcode = rax - 4
          mov qword [r9 + rdi], rax
          sub qword [r9 + rdi], 4
          jmp _finishCompileIdentifier

      _finishCompileIdentifier:
        ; get opcode length (strlen + 1)
        mov rax, r8
        add rax, rsi
        strlen rax

        ; inc ptr into token buffer
        add rsi, rcx
        ; null terminator
        inc rsi

        jmp _skipCompileLoop

    _compileNumber:
      ; add opcode (0 = push to stack)
      mov qword [r9 + rdi], 0
      ; add size (8 bytes)
      mov qword [r9 + rdi + 8], 8
      ; add number
      mov rax, [r8 + rsi]
      mov [r9 + rdi + 16], rax
      ; update rsi
      add rsi, 8
      jmp _skipCompileLoop
      
    _compileDefinition:
      mov bl, byte [r8 + rsi]
      inc rsi
      cmp bl, 0

      ; make sure definition is followed by an identifier
      je _skipDefErr
        writeString errorMsgBadDefinition
        mov rax, 60
        syscall
      _skipDefErr:

      ; r12 = r8 + rsi
      ; this is a pointer to the definition name
      mov r12, r8
      add r12, rsi
      jmp _skipCompileLoop

    _compileOpenParen:
      cmp r12, 0
      je _anonymousFunction

      ; get current symbol table pointer in rax
      mov rax, r12
      call _lookupSymbolTableTree

      ; reset symbol name to prevent erroneous bindings
      mov r12, 0

      ; add entry to function jump table
      mov qword [r14 + r15], 0
      mov rax, [rax + 16]
      mov [r14 + r15 + 8], rax
      
      add r15, 16

      jmp _skipCompileLoop
      _anonymousFunction:
        ; INSTR TO PUSH FN PTR TO STACK
        ; opcode 0 = push to stack
        mov qword [r9 + rdi], 0
        ; push size of operand (8) to stack
        mov qword [r9 + rdi + 8], 8
        ; rax = r9 + rdi + 48
        mov rax, r9
        add rax, rdi
        add rax, 56
        mov [r9 + rdi + 16], rax

        ; JUMP TO END OF FN TO SKIP IT
        mov qword [r9 + rdi + 24], 0
        mov qword [r9 + rdi + 32], 8
        ; this should later be set
        ; to the first arg post-function
        mov qword [r9 + rdi + 40], 0

        ; jmp (opcode 20)
        mov qword [r9 + rdi + 48], 20

        

        ; store anon fn jump addr for later
        mov rax, r9
        add rax, rdi
        add rax, 40
        mov [r14 + r15], rax

        ; get scope ptr list from [rbp - 8]
        mov rax, [rbp - 8]
        mov rax, [rax] ; get ptr to actual scope 
        mov [r14 + r15 + 8], rax ; use scope ptr

        ; choose next scope ptr next time
        add qword [rbp - 8], 8

        add r15, 16

        jmp _skipCompileLoop

    _compileCloseParen:
        ; check if too many close parens
        cmp r15, 0
        jge _skipTooManyCloseParensError

        errorString errorMsgTooManyCloseParens

      _skipTooManyCloseParensError:
        ; ret instruction (opcode 19)
        mov qword [r9 + rdi], 19

        ; get entry in anon fn jump addr buffer
        sub r15, 16 
        mov rax, [r14 + r15]

        cmp rax, 0
        je _skipAnonymousFunctionSetJumpAddr

          ; set the jump addr for the anon fn
          mov rbx, r9
          add rbx, rdi
          add rbx, 8 ; need to add 8 to it to account for ret instr
          mov [rax], rbx

      _skipAnonymousFunctionSetJumpAddr:
        jmp _skipCompileLoop
    
    _compileStringLiteral:
      ; opcode 0 = load
      mov qword [r9 + rdi], 0
      mov qword [r9 + rdi + 8], 8

      mov rax, r8
      add rax, rsi

      strlen rax

      ; null terminator
      sub rsp, 1
      mov byte [rsp], 0

      ; string data
      sub rsp, rcx
      mov rbx, rsp
      memcpy rbx, rax, rcx

      ; leading '1'
      sub rsp, 1
      mov byte [rsp], 1

      ; go past str lit token in src
      add rsi, rcx
      add rsi, 1

      ; find string lit. symbol location
      mov rax, rsp
      call _lookupSymbolTableTree

      ; reset rsp
      add rsp, 2
      add rsp, rcx

      ; check if symbol exists (should always be true!!)
      cmp rax, 0
      jne _skipUnknownIdentifierErrorStringLiteral

        ; print error abt symbol not found
        writeString errorMsgUnknownIdentifier
        mov rax, r8
        add rax, rsi
        writeString rax
        writeString newline
        exit

      _skipUnknownIdentifierErrorStringLiteral:
        ; deref symbol table entry
        mov rax, [rax + 8]
        mov qword [r9 + rdi + 16], rax

      jmp _skipCompileLoop

  _skipCompileLoop:
    ; pop operand size from stack
    pop rcx
    ; go to next operand
    add rdi, rcx
    jmp _compileLoop
  
  _doneCompiling:
    pop rcx
    mov qword [r9 + rdi], 21
    add rdi, 8
    add rsp, 8
    pop rbp
    ret