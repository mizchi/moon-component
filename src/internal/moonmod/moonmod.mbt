///|
pub fn parse(content : String) -> (String, String?)? {
  if content.trim().has_prefix("{") {
    let json = @json.parse(content) catch { _ => return None }
    guard json is Object(fields) && fields.get("name") is Some(String(name)) else {
      return None
    }
    let version = match fields.get("version") {
      Some(String(value)) => Some(value)
      _ => None
    }
    return Some((name, version))
  }
  let result = @moon_config.parse_moon_mod(content, validate=false)
  guard result.diagnostics.errors.is_empty() else { return None }
  let mut module_name = None
  let mut version = None
  for statement in result.ast.0 {
    match statement {
      Assign({ key: "name", value: String(str~, ..), .. }) =>
        module_name = Some(str)
      Assign({ key: "version", value: String(str~, ..), .. }) =>
        version = Some(str)
      _ => ()
    }
  }
  module_name.map(name => (name, version))
}
