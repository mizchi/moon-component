///|
test "module names and optional versions are read in both manifest formats" {
  let dsl =
    #|name = "local/example"
    #|version = "1.2.3"
    #|
  assert_eq(parse(dsl), Some(("local/example", Some("1.2.3"))))
  assert_eq(
    parse("{\"name\":\"local/example\"}"),
    Some(("local/example", None)),
  )
}
