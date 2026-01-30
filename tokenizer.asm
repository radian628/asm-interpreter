; r8 = src string 
; r9 = dst buffer
; rsi = number of bytes used in src buffer
; rdi = number of bytes used in dst buffer
_tokenize:
  mov rbx, 0
  mov rsi, 0
  mov rdi, 0
  _tokenLoop:
    ; store current char in bl
    mov bl, byte [r8 + rsi]

    ; handle null terminator
    cmp bl, 0
    je _endTokenLoop

    ; skip whitespace tokens
    cmp bl, ' '
    je _ignoreSingleChar
    cmp bl, `\t`
    je _ignoreSingleChar
    cmp bl, `\r`
    je _ignoreSingleChar
    cmp bl, `\n`
    je _ignoreSingleChar

    ; skip line comments
    cmp bl, '/'
    jne _ignoreLineComment
    mov bl, [r8 + rsi + 1]
    cmp bl, '/'
    je _lineComment
    _ignoreLineComment:
    mov bl, [r8 + rsi]

    ; detect number
    cmp bl, '0'
    jl _skipNumber
    cmp bl, '9'
    jg _skipNumber
    jmp _number
    _skipNumber:

    ; detect string literal
    cmp bl, '"'
    je _stringLiteral

    ; detect open paren
    cmp bl, '('
    je _openParen

    ; detect close paren
    cmp bl, ')'
    je _closeParen

    ; 'def'
    mov rdx, rsi
    cmp bl, 'd'
    jne _skipDef
    inc rdx
    mov bl, [r8 + rdx]
    cmp bl, 'e'
    jne _skipDef
    inc rdx
    mov bl, [r8 + rdx]
    cmp bl, 'f'
    jne _skipDef
    jmp _def
    _skipDef:

    ; detect identifiers (any combination of non-whitespace chars)
    ; identifier tag (0)
    mov byte [r9 + rdi], 0
    inc rdi
    ; chars in identifier
    _identifierLoop:
      mov bl, [r8 + rsi]

      ; skip whitespace
      cmp bl, ' '
      je _endIdentifierLoop
      cmp bl, `\t`
      je _endIdentifierLoop
      cmp bl, `\r`
      je _endIdentifierLoop
      cmp bl, `\n`
      je _endIdentifierLoop
      ; skip null byte
      cmp bl, 0
      je _endIdentifierLoop
      ; skip special chars
      cmp bl, '('
      je _endIdentifierLoop
      cmp bl, ')'
      je _endIdentifierLoop 

      ; append character
      mov [r9 + rdi], bl
      inc rdi

      inc rsi
      jmp _identifierLoop

    _endIdentifierLoop:
      ; add a null terminator to the identifier 
      mov byte [r9 + rdi], 0
      inc rdi
      jmp _skip

    _number:
      mov byte [r9 + rdi], 1
      inc rdi 
      mov rax, 0
      _digitLoop:
        mov bl, [r8 + rsi]

        ; make sure bl is a valid digit
        ; if not, end early
        cmp bl, '0'
        jl _endDigitLoop
        cmp bl, '9'
        jg _endDigitLoop

        ; multiply by 10 to prep for next digit
        mov rcx, 10
        mul rcx

        ; add next digit
        sub bl, 48
        add rax, rbx
        inc rsi
        jmp _digitLoop
      _endDigitLoop:
        ; append number to output buffer
        mov [r9 + rdi], rax
        add rdi, 8
        jmp _skip

    _stringLiteral:
      add rsi, 1
      mov byte [r9 + rdi], 2
      inc rdi
      _stringLiteralLoop:
        ; store current char in bl
        mov bl, [r8 + rsi]

        ; encounter quote -> end loop early
        cmp bl, '"'
        je _endStringLiteralLoop

        ; check for backslash
        cmp bl, `\\`
        jne _skipBackslashEscape
        ; be very careful here, for some reason
        ; moving comments/whitespace around
        ; causes these instructions to randomly
        ; disappear from the binary
        mov rbx, 0 
        mov bl, [r8 + rsi + 1]
        cmp bl, `\\`
        je _backslashEscapeBackslash
        ; check for \"
        cmp bl, '"'
        je _backslashEscapeQuote
        jmp _skipBackslashEscape

        ; append a backslash to the string
        _backslashEscapeBackslash:
          add rsi, 2
          mov byte [r9 + rdi], `\\`
          inc rdi
          jmp _skipStringLiteralLoop

        ; append a quote to the string
        _backslashEscapeQuote:
          add rsi, 2
          mov byte [r9 + rdi], '"'
          inc rdi
          jmp _skipStringLiteralLoop

        _skipBackslashEscape:

          ; append a character normally (no esc seq)
          add rsi, 1
          mov [r9 + rdi], bl
          inc rdi

        _skipStringLiteralLoop:
        jmp _stringLiteralLoop

        ; add a null terminator to the string literal
      _endStringLiteralLoop:
        inc rsi
        mov byte [r9 + rdi], 0
        inc rdi
        jmp _skip

    _openParen:
      add rsi, 1
      mov byte [r9 + rdi], 3
      inc rdi
      jmp _skip

    _closeParen:
      add rsi, 1
      mov byte [r9 + rdi], 4
      inc rdi
      jmp _skip

    _def:
      add rsi, 3
      mov byte [r9 + rdi], 5
      inc rdi
      jmp _skip

    _ignoreSingleChar:
      add rsi, 1
      jmp _skip

    _lineComment:
      _lineCommentLoop:
        inc rsi
        mov bl, [r8 + rsi]
        cmp bl, 0
        je _endTokenLoop
        cmp bl, `\n`
        jne _lineCommentLoop
      jmp _skip

    _skip:
      jmp _tokenLoop

  _endTokenLoop:
  mov byte [r9 + rdi], 6
  inc rdi
  ret 
