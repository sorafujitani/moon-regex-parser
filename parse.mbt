///|
pub suberror ParseError {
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
      raise ParseError("unexpected metacharacter at offset \{self.offset}")
    Some(c) => {
      self.advance()
      Literal(c)
    }
    None => raise ParseError("unexpected end of pattern")
  }
}

///|
fn Parser::parse_repetition(self : Parser) -> Ast raise ParseError {
  //let child = self.parse_literal()
  let child = match self.peek() {
    Some('(') => self.parse_group()
    _ => self.parse_literal()
  }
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
fn Parser::parse_group(self : Parser) -> Ast raise ParseError {
  self.advance()
  let ast = self.parse_choice()
  match self.peek() {
    Some(')') => {
      self.advance()
      ast
    }
    _ => raise ParseError("unclosed group at offset \{self.offset}")
  }
}

///|
fn Parser::parse_concat(self : Parser) -> Ast raise ParseError {
  let children : Array[Ast] = []
  while !(self.peek() is (None | Some('|' | ')'))) {
    children.push(self.parse_repetition())
  }
  match children {
    [single] => single
    _ => Concat(children)
  }
}

fn Parser::parse_choice(self : Parser) -> Ast raise ParseError {
  let children = [self.parse_concat()]
  while self.peek() is Some('|') {
    self.advance()
    children.push(self.parse_concat())
  }
  match children {
    [single] => single
    _ => Choice(children)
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

///|
test "concatenation" {
  assert_eq(
    Parser::new("ab").parse_choice(),
    Concat([Literal('a'), Literal('b')]),
  )
}

///|
test "choice keeps left-to-right order" {
  assert_eq(
    Parser::new("a|b").parse_choice(),
    Choice([Literal('a'), Literal('b')]),
  )
}

///|
test "repetition binds tighter than concat and choice" {
  assert_eq(
    Parser::new("a|b*").parse_choice(),
    Choice([Literal('a'), Repetition(Literal('b'), Star)]),
  )
}

///|
test "group resets to choice level" {
  assert_eq(
    Parser::new("(a|b)c").parse_choice(),
    Concat([Choice([Literal('a'), Literal('b')]), Literal('c')]),
  )
  assert_eq(
    Parser::new("(a|b)*").parse_choice(),
    Repetition(Choice([Literal('a'), Literal('b')]), Star),
  )
}

///|
test "unclosed group is rejected" {
  try Parser::new("(a").parse_choice() catch {
    ParseError(msg) => assert_true(msg.contains("unclosed"))
  } noraise {
    _ => fail("expected a parse error")
  }
}
