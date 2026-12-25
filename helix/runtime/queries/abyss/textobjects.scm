(function_expression
  body: (_) @function.inside) @function.around

(extern_expression
  body: (_) @function.inside) @function.around

(struct_expression) @class.around
(nominal_tuple) @class.around
(enum_expression) @class.around

(parameter) @parameter.around
(parameter) @parameter.inside
(parameter_group) @parameter.around
(parameter_group) @parameter.inside

(comment) @comment.around
(comment) @comment.inside
