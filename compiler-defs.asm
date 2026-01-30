  symbolAdd: db "+", 0
  symbolSub: db "-", 0
  symbolMul: db "*", 0
  symbolDiv: db "/", 0
  symbolMod: db "%", 0
  symbolGreaterThan: db ">", 0
  symbolLessThan: db "<", 0
  symbolEqual: db "==", 0
  symbolGreaterEqual: db ">=", 0
  symbolLesserEqual: db "<=", 0
  symbolLogicalAnd: db "&&", 0
  symbolLogicalOr: db "||", 0
  symbolLogicalNot: db "!", 0
  symbolRef: db "&", 0
  symbolIfElse: db "ifelse", 0
  symbolJmpIfTrue: db "jt", 0
  symbolSyscall: db "syscall", 0
  symbolCall: db "call", 0
  symbolRet: db "ret", 0
  symbolJmp: db "jmp", 0
  symbolTop: db "top", 0
  symbolMemcpy: db "memcpy", 0
  symbolDup: db "dup", 0
  symbolSyscallw: db "syscallw", 0
  symbolSwp: db "swp", 0
  symbolSetrsp: db "setrsp", 0
  symbolReserve: db "reserve", 0
  symbolDebug: db "debug", 0
  symbolPushRbp: db "push-rbp", 0
  symbolPopRbp: db "pop-rbp", 0
  symbolSetRbp: db "set-rbp", 0

  errorMsgBadDefinition: db "Expected an identifier after 'def'", 0
  errorMsgTooManyCloseParens: db "Too many close parens!", 0
  errorMsgUnknownIdentifier: db "Unknown identifier: ", 0
  errorMsgBadOpcode: db "Unknown opcode!", 0

  debugMsgCmp: db "strcmp:",10, 0
  debugMsgGotPastDefPass: db "got past def pass", 10, 0
  newline: db 10, 0
  debugMsgFnDef: db "fndef?", 10, 0
  debugMsgBackslash: db "backslash", 10, 0
  debugMsgQuote: db "quote", 10, 0
  debugMsgNeither: db "neither", 10, 0

  