///|
pub(all) enum Quantifier {
  Star
  Plus
  Question
} derive(Debug, Eq)

///|
pub(all) enum Ast {
  Literal(Char)
  Concat(Array[Ast])
  Choice(Array[Ast])
  Repetition(Ast, Quantifier)
} derive(Debug, Eq)

///|
test "ast construction and equality" {
  let ast = Repetition(Choice([Literal('a'), Literal('b')]), Star)
  assert_eq(ast, Repetition(Choice([Literal('a'), Literal('b')]), Star))
  assert_true(ast != Repetition(Choice([Literal('a'), Literal('b')]), Plus))
}
