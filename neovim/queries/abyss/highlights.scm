(comment) @comment.line

[
  "if"
  "else"
  "match"
] @keyword.control.conditional

[
  "while"
  "for"
  "in"
] @keyword.control.repeat

"ret" @keyword.control.return

[
  "defer"
  "break"
  (continue_expression)
  "cmpt"
] @keyword.control

"fn" @keyword.function

[
  "struct"
  "enum"
  "extern"
] @keyword.storage.type

[
  "as"
  "and"
  "or"
  "not"
] @keyword.operator

[
  "true"
  "false"
] @constant.builtin.boolean

(number) @constant.numeric
(tuple_index) @constant.numeric
(string) @string
(c_string) @string
(raw_string) @string
(char) @constant.character

"@" @special
(splice_level) @special

(builtin_expression
  name: (identifier) @function.builtin)

((identifier) @type.builtin
 (#match? @type.builtin "^(Self|type|unit|bool|i8|i16|i32|i64|i128|u8|u16|u32|u64|u128|f32|f64)$"))

((identifier) @variable.builtin
 (#eq? @variable.builtin "self"))

(binding_declaration
  name: (identifier) @function
  value: (function_expression))

(binding_declaration
  name: (identifier) @function
  value: (extern_expression))

(call_expression
  function: (identifier) @function.call)

(call_expression
  function: (field_expression
    field: (identifier) @function.method))

(call_expression
  function: (contextual_member
    field: (identifier) @function.method))

(generic_type
  name: (identifier) @type)

(struct_field
  type: (identifier) @type)

(variable_declaration
  type: (identifier) @type)

(type_pattern
  name: (identifier) @type
  type: (identifier) @type)

(function_expression
  return_type: (identifier) @type)

(function_type
  return_type: (identifier) @type)

(extern_expression
  return_type: (identifier) @type)

(pointer_type
  type: (identifier) @type)

(array_type
  element_type: (identifier) @type)

(union_type
  left: (identifier) @type)

(union_type
  right: (identifier) @type)

(cast_expression
  type: (identifier) @type)

(enum_expression
  backing_type: (identifier) @type)

(typed_literal
  type: (identifier) @type)

(binding_declaration
  name: (identifier) @type
  value: [(struct_expression) (nominal_tuple) (enum_expression)])

((identifier) @type
 (#match? @type "^[A-Z][a-zA-Z0-9_]*$"))

(enum_variant
  name: (identifier) @type.enum.variant)

(parameter
  name: (identifier) @variable.parameter)

(parameter_group
  name: (identifier) @variable.parameter)

(for_expression
  variables: (identifier) @variable)

(match_expression
  binder: (identifier) @variable)

(variable_declaration
  name: (identifier) @variable)

(variable_declaration
  pattern: (identifier) @variable)

(field_expression
  field: (identifier) @variable.other.member)

(contextual_member
  field: (identifier) @variable.other.member)

(field_initializer
  name: (identifier) @variable.other.member)

(struct_field
  name: (identifier) @variable.other.member)

[
  "::"
  ":="
  "="
  "+="
  "-="
  "*="
  "/="
  "%="
  "&="
  "|="
  "^="
  "<<="
  ">>="
  "+"
  "-"
  "*"
  "/"
  "%"
  "&"
  "|"
  "^"
  "~"
  "<<"
  ">>"
  "=="
  "!="
  "<"
  "<="
  ">"
  ">="
] @operator

[
  "("
  ")"
  "["
  "]"
  "{"
  "}"
] @punctuation.bracket

[
  ","
  ":"
  "."
] @punctuation.delimiter
