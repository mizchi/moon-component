///|
test "calculator adds two integers" {
  let calculator = Calculator::{}
  assert_eq(calculator.add(1, 2), 3U)
}
