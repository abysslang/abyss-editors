(comment) @comment

[
  "if"
  "else"
  "match"
  "while"
  "for"
  "in"
  "ret"
  "defer"
  "break"
  (continue_expression)
  "cmpt"
  "fn"
  "struct"
  "enum"
  "extern"
  "as"
  "and"
  "or"
  "not"
] @keyword

[
  "true"
  "false"
] @boolean

(number) @number
(tuple_index) @number
(string) @string
(c_string) @string
(raw_string) @string
(char) @string

"@" @punctuation.special
(splice_level) @punctuation.special

(builtin_expression
  name: (identifier) @function.builtin)

((identifier) @type.builtin
 (#match? @type.builtin "^(Self|type|unit|bool|i8|i16|i32|i64|i128|u8|u16|u32|u64|u128|f32|f64)$"))

((identifier) @variable.special
 (#eq? @variable.special "self"))

(binding_declaration
  name: (identifier) @function
  value: (function_expression))

(binding_declaration
  name: (identifier) @function
  value: (extern_expression))

(call_expression
  function: (identifier) @function)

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
  name: (identifier) @constant)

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
  field: (identifier) @property)

(contextual_member
  field: (identifier) @property)

(field_initializer
  name: (identifier) @property)

(struct_field
  name: (identifier) @property)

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
