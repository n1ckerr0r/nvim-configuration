; Compatibility query for the Nix tree-sitter-python parser.
; The upstream nvim-treesitter query currently uses newer nodes such as
; "except*", which breaks highlighting completely with this parser version.

(comment) @comment

(identifier) @variable

(attribute
  attribute: (identifier) @property)

(call
  function: (identifier) @function.call)

(call
  function: (attribute
    attribute: (identifier) @function.call))

[
  (integer)
  (float)
] @number

[
  (string)
  (concatenated_string)
] @string

[
  "="
  "+"
  "-"
  "*"
  "/"
  "//"
  "%"
  "**"
  "=="
  "!="
  "<"
  "<="
  ">"
  ">="
] @operator

[
  "."
  ","
  ":"
] @punctuation.delimiter

[
  "("
  ")"
  "["
  "]"
  "{"
  "}"
] @punctuation.bracket

[
  "and"
  "as"
  "assert"
  "async"
  "await"
  "class"
  "def"
  "del"
  "elif"
  "else"
  "except"
  "finally"
  "for"
  "from"
  "global"
  "if"
  "import"
  "in"
  "is"
  "lambda"
  "nonlocal"
  "not"
  "or"
  "pass"
  "raise"
  "return"
  "try"
  "while"
  "with"
  "yield"
] @keyword
