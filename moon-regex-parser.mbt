// Main package file for your library code.
// Put public APIs and shared helpers here.
// Keep blocks small and focused for easy refactors.

pub fn parse(pattern : String) -> Ast raise ParseError {
  let parser = Parser::new(pattern)
  let ast = parser.parse_choice()
  match parser.peek() {
    None => ast
    Some(c) =>
      raise ParseError("unexpected character '\{c}' at offset \{parser.offset}")
  }
}
