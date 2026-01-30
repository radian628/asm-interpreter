%macro skipWhitespace 0
%%skipWhitespaceLoop:

  cmp byte [rsi], ' '
  je %%goToNextChar
  cmp byte [rsi], `\n`
  je %%goToNextChar
  cmp byte [rsi], `\t`
  je %%goToNextChar
  cmp byte [rsi], `\r`
  je %%goToNextChar

  jmp %%endSkipWhitespaceLoop

  %%goToNextChar:
    inc rsi
  jmp %%skipWhitespaceLoop
%%endSkipWhitespaceLoop:
%endmacro

; rsi = src
; return value = rcx 
%macro numCharsUntil 1
mov rcx, 0
%%loop:
  cmp byte [rsi + rcx], 0
  je %%endLoop
  cmp byte [rsi + rcx], %1
  je %%endLoop
  inc rcx
  jmp %%loop

%%endLoop:
%endmacro

; %1 = char to match
; %2 = error message
%macro expectChar 2
cmp byte [rsi], %1
je %%skipErr

  errorString %2

%%skipErr:
  inc rsi
%endmacro

; rsi = input file
; rax = output data
; r13 = 1 if expanded, 0 if not
_preprocess:
  ; [rbp - 8] = filename ptr
  ; [rbp - 16] = file data ptr
  ; [rbp - 24] = file size
  ; [rbp - 32] =  ptr to end 
  push rbp
  mov rbp, rsp
  mov r12, rbp
  mov r13, 0
  mov r14, rsi

  mov r8, 0 ; store size of dst file in r8
  _preprocessDetermineSizeLoop:

    ; check for #include
    mov rdi, includeStatement
    mov rcx, 8
    memeq rax
    cmp rax, 1
    jne _skipPreprocessDetermineSize

    mov r13, 1

    add rsi, 8
    ; handle #include
    skipWhitespace

    expectChar '"', expectedQuoteAfterInclude
  _dbg:
    ; determine num of chars until closing quote
    numCharsUntil '"'

    ; allocate buffer for filename
    ; make sure to add 1 extra byte for 
    ; the null terminator
    inc rcx
    crappyMalloc rcx
    dec rcx
    ; store copy of filename ptr on stack
    push rax 

    ; copy filename into file
    memcpy rax, rsi, rcx
    add rsi, rcx

    ; load in #include-d file
    loadFileIntoString rax
    ; push ptr to file data onto the stack
    push rax

    ; get length of file
    strlen rax
    ; push file length onto stack
    push rcx

    ; include length of #include-d file in dst length
    add r8, rcx

    ; closing quote
    expectChar '"', expectedIncludeEndQuote

    push rsi ; store copy to end of #include stmt

    jmp _preprocessDetermineSizeLoop

    _skipPreprocessDetermineSize:

      cmp byte [rsi], 0
      je _finishPreprocessDetermineSizeLoop

      inc r8
      inc rsi

      jmp _preprocessDetermineSizeLoop

  _finishPreprocessDetermineSizeLoop:
    ; space for null terminator
    inc r8
    crappyMalloc r8
    ; store dst str in rax
    mov r9, rax
    ; store "write head" ptr of dst str in r10
    mov r10, rax
    mov rsi, r14
  
  _preprocessSubstituteLoop:
    
    mov rdi, includeStatement
    mov rcx, 8
    memeq rax
    cmp rax, 1
    jne _skipPreprocessSubstitute

    ; skip past #include stmt
    mov rsi, [r12 - 32]
    ; copy file data onto stack
    strcpy r10, [r12 - 16]
    ; move "write head" forward by filesize
    add r10, [r12 - 24]
    ; go to next #include
    sub r12, 32

  _skipPreprocessSubstitute:
    cmp byte [rsi], 0
    je _finishPreprocess

    ; copy single character
    mov rax, [rsi]
    mov [r10], rax 
    ; go to next chars
    inc rsi
    inc r10
    jmp _preprocessSubstituteLoop

  _finishPreprocess:
    mov rsp, rbp
    mov rax, r9
    pop rbp
    ret