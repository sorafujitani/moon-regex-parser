///|
priv suberror ParseError {
  ParseError(String)
} derive(Debug)

///|
priv struct Parser {
  pattern : String
  mut offset : Int
}

///|
fn Parser::new(pattern : String) -> Parser {
  Parser::{ pattern, offset: 0 }
}

///|
fn Parser::peek(self : Parser) -> Char? {
  if self.offset < self.pattern.length() {
    self.pattern[self.offset].to_char()
  } else {
    None
  }
}

///|
fn Parser::advance(self : Parser) -> Unit {
  self.offset += 1
}

///|
fn Parser::parse_literal(self : Parser) -> Ast raise ParseError {
  match self.peek() {
    Some('\\') => {
      self.advance()
      match self.peek() {
        Some(c) => {
          self.advance()
          Literal(c)
        }
        None => raise ParseError("pattern ends with a trailing backslash")
      }
    }
    Some('(' | ')' | '*' | '=' | '?' | '|') =>
      raise ParseError("enexpected metacharacter at offset \{self.offset}")
    Some(c) => {
      self.advance()
      Literal(c)
    }
    None => raise ParseError("unexpected end of pattern")
  }
}

///|
fn Parser::parse_repetition(self : Parser) -> Ast raise ParseError {
  let child = self.parse_literal()
  match self.peek() {
    Some('*') => {
      self.advance()
      Repetition(child, Star)
    }
    Some('+') => {
      self.advance()
      Repetition(child, Plus)
    }
    Some('?') => {
      self.advance()
      Repetition(child, Question)
    }
    _ => child
  }
}

///|
test "peek does not consume" {
  let p = Parser::new("ab")
  assert_eq(p.peek(), Some('a'))
  assert_eq(p.peek(), Some('a'))
}

///|
test "advance moves to next char" {
  let p = Parser::new("ab")
  p.advance()
  assert_eq(p.peek(), Some('b'))
  p.advance()
  assert_eq(p.peek(), None)
}

///|
test "literal consumes a plain char" {
  let p = Parser::new("ab")

  assert_eq(p.parse_literal(), Literal('a'))
  assert_eq(p.parse_literal(), Literal('b'))
}

///|
test "escaped metacharacter becoms literal" {
  let p = Parser::new("\\*")
  assert_eq(p.parse_literal(), Literal('*'))
}

///|
test "bare metacharacter is refected" {
  let p = Parser::new("*")
  try p.parse_literal() catch {
    ParseError(msg) => assert_true(msg.contains("metacharacter"))
  } noraise {
    _ => fail("expected a parse error")
  }
}

///|
test "quantifiers wrap the preceding literal" {
  assert_eq(
    Parser::new("a*").parse_repetition(),
    Repetition(Literal('a'), Star),
  )
  assert_eq(
    Parser::new("a+").parse_repetition(),
    Repetition(Literal('a'), Plus),
  )
  assert_eq(
    Parser::new("a?").parse_repetition(),
    Repetition(Literal('a'), Question),
  )
}

///|
test "literal without quantifier passes through" {
  let p = Parser::new("ab")
  assert_eq(p.parse_repetition(), Literal('a'))
  assert_eq(p.peek(), Some('b'))
}

///|
test "double quantifier is left for the caller" {
  let p = Parser::new("a**")
  assert_eq(p.parse_repetition(), Repetition(Literal('a'), Star))
  assert_eq(p.peek(), Some('*'))
}
