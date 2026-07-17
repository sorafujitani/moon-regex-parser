// Blackbox tests run against the package's public API. Use `@moon-regex-parser` to import.
// Prefer high-level behaviors over implementation details.
// Run `moon test` to execute and `moon test --update` to refresh snapshots.

///|
test "parse accepts the spec examples" {
  assert_eq(@moon-regex-parser.parse("a"), Literal('a'))
  assert_eq(
    @moon-regex-parser.parse("(a|b)*"),
    Repetition(Choice([Literal('a'), Literal('b')]), Star),
  )
}

///|
test "leftover input is rejected" {
  try @moon-regex-parser.parse("a)b") catch {
    ParseError(msg) => assert_true(msg.contains("unexpected character"))
  } noraise {
    _ => fail("expected a parse error")
  }
}

///|
test "edge cases from the spec" {
  assert_eq(@moon-regex-parser.parse(""), Concat([]))
  assert_eq(
    @moon-regex-parser.parse("a||b"),
    Choice([Literal('a'), Concat([]), Literal('b')]),
  )
  assert_eq(@moon-regex-parser.parse("((a))"), Literal('a'))
}

///|
test "double quantifier is rejected at the top level" {
  try @moon-regex-parser.parse("a**") catch {
    ParseError(_) => ()
  } noraise {
    _ => fail("expected a parse error")
  }
}
