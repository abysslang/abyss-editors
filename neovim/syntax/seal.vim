if exists("b:current_syntax")
  finish
endif

syn match sealComment "--.*$"
syn keyword sealKeyword theorem goal prove by import fn lam
syn keyword sealContract byte pair read buffer loop length requires ensures invariant where returns dest unchanged when store old layout fill map fold copy move contains equal cleared variant modifies region disjoint alias readonly let inline runtime link backing load8 load16 load32 load64 store8 store16 store32 store64
syn match sealContract "\<contains\>"
syn keyword sealBuiltin refl sym trans comb abs beta normalize assume mp deduct inst_type inst typeof bdd
syn keyword sealWordOp add sub mul div rem max implies null fresh base aligned fits carry borrow overflow sub_overflow eq lt le slt and or xor not select
syn keyword sealStdlib tactics loops lift atArg chain thenConv joinConv byReduction prefix suffix
syn keyword sealType bool u8 u16 u32 u64 ptr
syn keyword sealConstant zero one full machine result offset value
syn keyword sealRegister rax rcx rdx rbx rbp rsi rdi r8 r9 r10 r11 r12 r13 r14 r15
syn match sealBit "\<[xn][0-7]\>"
syn match sealHole "?"
syn match sealNumber "\<\%(0[xX]\x\+\|[0-9]\+\)\>"
syn match sealUserType "\<[A-Z][a-zA-Z0-9_']*\>"
syn match sealCall "\<[a-z_][a-zA-Z0-9_']*\ze\s*("
syn match sealOperator ":=\|->\|=>\|[!<>=]=\|[-+*/%&|^=<>:.]"

hi def link sealComment Comment
hi def link sealKeyword Keyword
hi def link sealContract PreProc
hi def link sealBuiltin Function
hi def link sealWordOp Function
hi def link sealStdlib Support
hi def link sealType Type
hi def link sealUserType Type
hi def link sealConstant Constant
hi def link sealRegister Identifier
hi def link sealBit Constant
hi def link sealHole Special
hi def link sealNumber Number
hi def link sealCall Function
hi def link sealOperator Operator

let b:current_syntax = "seal"
