/// WIT Resolve types for MoonBit code generation

///|
/// Type reference
#derive(Show, Eq, ToJson)
pub(all) enum Type {
  Bool
  U8
  U16
  U32
  U64
  S8
  S16
  S32
  S64
  F32
  F64
  Char
  String_
  Id(Int32)
}

// Custom FromJson for Type to handle lowercase strings like "u32"

///|
pub impl @json.FromJson for Type with fn from_json(json, path) {
  match json {
    String(s) =>
      match s {
        "bool" => Bool
        "u8" => U8
        "u16" => U16
        "u32" => U32
        "u64" => U64
        "s8" => S8
        "s16" => S16
        "s32" => S32
        "s64" => S64
        "f32" => F32
        "f64" => F64
        "char" => Char
        "string" => String_
        _ => raise @json.JsonDecodeError((path, "Type: unknown type " + s))
      }
    Object(obj) => {
      // Handle {"id": 123} format for type references
      guard obj.get("id") is Some(Number(n, ..)) else {
        raise @json.JsonDecodeError((path, "Type: expected id field"))
      }
      Id(n.to_int())
    }
    Number(n, ..) => Id(n.to_int())
    _ => raise @json.JsonDecodeError((path, "Type: expected string or object"))
  }
}

///|
/// Function result
#derive(Show, Eq, FromJson, ToJson)
pub(all) enum FunctionResult {
  Named(Array[(String, Type)])
  Anon(Type)
}

///|
/// Function kind
#derive(Show, Eq, ToJson)
pub(all) enum FunctionKind {
  Freestanding
  Constructor(Int32) // type_id of the resource
  Method(Int32) // type_id of the resource
  Static(Int32) // type_id of the resource
}

// Custom FromJson for FunctionKind to handle lowercase strings and objects

///|
pub impl @json.FromJson for FunctionKind with fn from_json(json, path) {
  match json {
    String(s) =>
      match s {
        "freestanding" => Freestanding
        _ =>
          raise @json.JsonDecodeError((path, "FunctionKind: unknown kind " + s))
      }
    Object(obj) => {
      // Check for constructor
      guard obj.get("constructor") is Some(Number(n, ..)) else {
        // Check for method
        guard obj.get("method") is Some(Number(m, ..)) else {
          // Check for static
          guard obj.get("static") is Some(Number(s, ..)) else {
            raise @json.JsonDecodeError(
              (path, "FunctionKind: unknown object kind"),
            )
          }
          return Static(s.to_int())
        }
        return Method(m.to_int())
      }
      return Constructor(n.to_int())
    }
    _ =>
      raise @json.JsonDecodeError(
        (path, "FunctionKind: expected string or object"),
      )
  }
}

///|
/// Function definition
#derive(Show, Eq, ToJson)
pub(all) struct Function {
  name : String
  kind : FunctionKind
  params : Array[(String, Type)]
  result : Type?
}

// Custom FromJson for Function to handle params format

///|
pub impl @json.FromJson for Function with fn from_json(json, path) {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Function: expected object"))
  }
  let name = match obj.get("name") {
    Some(String(s)) => s
    _ => raise @json.JsonDecodeError((path, "Function: missing name"))
  }
  let kind : FunctionKind = match obj.get("kind") {
    Some(k) => @json.from_json(k, path=path.add_key("kind"))
    _ => Freestanding
  }
  // Parse params: [{"name": "a", "type": "u32"}, ...]
  let params : Array[(String, Type)] = match obj.get("params") {
    Some(Array(arr)) => {
      let result : Array[(String, Type)] = []
      for i, item in arr {
        guard item is Object(param_obj) else {
          raise @json.JsonDecodeError(
            (path, "Function: param should be object"),
          )
        }
        let pname = match param_obj.get("name") {
          Some(String(s)) => s
          _ =>
            raise @json.JsonDecodeError((path, "Function: param missing name"))
        }
        let ptype : Type = match param_obj.get("type") {
          Some(t) =>
            @json.from_json(
              t,
              path=path.add_key("params").add_index(i).add_key("type"),
            )
          _ =>
            raise @json.JsonDecodeError((path, "Function: param missing type"))
        }
        result.push((pname, ptype))
      }
      result
    }
    _ => []
  }
  let result : Type? = match obj.get("result") {
    Some(Null) | None => None
    Some(r) => Some(@json.from_json(r, path=path.add_key("result")))
  }
  { name, kind, params, result, }
}

///|
/// World item
#derive(Show, Eq, ToJson)
pub(all) enum WorldItem {
  Interface(InterfaceRef)
  Function(Function)
  Type(Int32)
}

// Custom FromJson for WorldItem to handle lowercase keys

///|
pub impl @json.FromJson for WorldItem with fn from_json(json, path) {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "WorldItem: expected object"))
  }
  match obj.get("interface") {
    Some(iface) => {
      let iref : InterfaceRef = @json.from_json(
        iface,
        path=path.add_key("interface"),
      )
      Interface(iref)
    }
    None =>
      match obj.get("function") {
        Some(func) => {
          let f : Function = @json.from_json(
            func,
            path=path.add_key("function"),
          )
          Function(f)
        }
        None =>
          match obj.get("type") {
            Some(t) => {
              let type_id = match t {
                Number(n, ..) => n.to_int()
                Object(tobj) =>
                  match tobj.get("id") {
                    Some(Number(n, ..)) => n.to_int()
                    _ =>
                      raise @json.JsonDecodeError(
                        (path.add_key("type"), "WorldItem: invalid type id"),
                      )
                  }
                _ =>
                  raise @json.JsonDecodeError(
                    (path.add_key("type"), "WorldItem: invalid type id"),
                  )
              }
              Type(type_id)
            }
            None =>
              raise @json.JsonDecodeError(
                (path, "WorldItem: expected interface, function, or type"),
              )
          }
      }
  }
}

///|
#derive(Show, Eq, FromJson, ToJson)
pub(all) struct InterfaceRef {
  id : Int32
}

///|
/// Interface definition
#derive(Show, Eq, ToJson)
pub(all) struct Interface {
  name : String?
  functions : Map[String, Function]
  types : Map[String, Int32]
  pkg : Int32?
}

// Custom FromJson for Interface to handle package field name

///|
pub impl @json.FromJson for Interface with fn from_json(json, path) {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "Interface: expected object"))
  }
  let name : String? = match obj.get("name") {
    Some(String(s)) => Some(s)
    Some(Null) | None => None
    _ => raise @json.JsonDecodeError((path, "Interface: name should be string"))
  }
  let functions : Map[String, Function] = match obj.get("functions") {
    Some(f) => @json.from_json(f, path=path.add_key("functions"))
    None => {}
  }
  let types : Map[String, Int32] = match obj.get("types") {
    Some(t) => @json.from_json(t, path=path.add_key("types"))
    None => {}
  }
  // Handle both "pkg" and "package" field names
  let pkg : Int32? = match obj.get("package") {
    Some(Number(n, ..)) => Some(n.to_int())
    Some(Null) | None =>
      match obj.get("pkg") {
        Some(Number(n, ..)) => Some(n.to_int())
        _ => None
      }
    _ => None
  }
  { name, functions, types, pkg, }
}

///|
/// World definition
#derive(Show, Eq, ToJson)
pub(all) struct World {
  name : String
  imports : Map[String, WorldItem]
  exports : Map[String, WorldItem]
  pkg : Int32?
}

// Custom FromJson for World to handle package field name

///|
pub impl @json.FromJson for World with fn from_json(json, path) {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "World: expected object"))
  }
  let name = match obj.get("name") {
    Some(String(s)) => s
    _ => raise @json.JsonDecodeError((path, "World: missing name"))
  }
  let imports : Map[String, WorldItem] = match obj.get("imports") {
    Some(i) => @json.from_json(i, path=path.add_key("imports"))
    None => {}
  }
  let exports : Map[String, WorldItem] = match obj.get("exports") {
    Some(e) => @json.from_json(e, path=path.add_key("exports"))
    None => {}
  }
  // Handle both "pkg" and "package" field names
  let pkg : Int32? = match obj.get("package") {
    Some(Number(n, ..)) => Some(n.to_int())
    Some(Null) | None =>
      match obj.get("pkg") {
        Some(Number(n, ..)) => Some(n.to_int())
        _ => None
      }
    _ => None
  }
  { name, imports, exports, pkg, }
}

///|
/// Package name
#derive(Show, Eq, ToJson)
pub(all) struct PackageName {
  ns : String // namespace field renamed
  name : String
  version : String?
}

// Custom FromJson for PackageName to handle "my:calc" format

///|
pub impl @json.FromJson for PackageName with fn from_json(json, path) {
  match json {
    String(s) => {
      // Parse "namespace:name" or "namespace:name@version"
      let parts : Array[String] = s
        .split(":")
        .map(fn(sv) { sv.to_string() })
        .collect()
      if parts.length() >= 2 {
        let ns = parts[0]
        let rest = parts[1]
        let name_ver : Array[String] = rest
          .split("@")
          .map(fn(sv) { sv.to_string() })
          .collect()
        let name = name_ver[0]
        let version : String? = if name_ver.length() > 1 {
          Some(name_ver[1])
        } else {
          None
        }
        { ns, name, version, }
      } else {
        { ns: "", name: s, version: None, }
      }
    }
    Object(obj) => {
      let ns = match obj.get("namespace") {
        Some(String(s)) => s
        _ => ""
      }
      let name = match obj.get("name") {
        Some(String(s)) => s
        _ => ""
      }
      let version : String? = match obj.get("version") {
        Some(String(s)) => Some(s)
        _ => None
      }
      { ns, name, version, }
    }
    _ => {
      let msg = "PackageName: expected string or object"
      raise @json.JsonDecodeError((path, msg))
    }
  }
}

///|
/// Parse package name from string like "wasi:http@0.2.0"
pub fn PackageName::parse(s : String) -> PackageName? {
  let at_parts : Array[String] = s
    .split("@")
    .map(fn(sv) { sv.to_string() })
    .collect()
  let name_part = at_parts[0]
  let version : String? = if at_parts.length() > 1 {
    Some(at_parts[1])
  } else {
    None
  }
  let colon_parts : Array[String] = name_part
    .split(":")
    .map(fn(sv) { sv.to_string() })
    .collect()
  if colon_parts.length() >= 2 {
    Some({ ns: colon_parts[0], name: colon_parts[1], version, })
  } else {
    None
  }
}

///|
pub fn PackageName::to_string(self : PackageName) -> String {
  let sb = StringBuilder::new()
  sb.write_string(self.ns)
  sb.write_string(":")
  sb.write_string(self.name)
  match self.version {
    Some(v) => {
      sb.write_string("@")
      sb.write_string(v)
    }
    None => ()
  }
  sb.to_string()
}

///|
/// Package definition
#derive(Show, Eq, FromJson, ToJson)
pub(all) struct Package {
  name : PackageName
  interfaces : Map[String, Int32]
  worlds : Map[String, Int32]
}

///|
/// Type definition owner
#derive(Show, Eq, ToJson)
pub(all) enum TypeOwner {
  Interface(Int32)
  World(Int32)
  None
}

///|
pub impl @json.FromJson for TypeOwner with fn from_json(json, _path) {
  match json {
    Null => None
    Object(obj) => {
      guard obj.get("interface") is Some(Number(n, ..)) else {
        guard obj.get("world") is Some(Number(m, ..)) else { None }
        World(m.to_int())
      }
      Interface(n.to_int())
    }
    _ => None
  }
}

///|
/// Record field
#derive(Show, Eq, ToJson)
pub(all) struct RecordField {
  name : String
  field_type : Type
}

///|
pub impl @json.FromJson for RecordField with fn from_json(json, path) {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "RecordField: expected object"))
  }
  let name = match obj.get("name") {
    Some(String(s)) => s
    _ => raise @json.JsonDecodeError((path, "RecordField: missing name"))
  }
  let field_type : Type = match obj.get("type") {
    Some(t) => @json.from_json(t, path=path.add_key("type"))
    _ => raise @json.JsonDecodeError((path, "RecordField: missing type"))
  }
  { name, field_type, }
}

///|
/// Variant case
#derive(Show, Eq, ToJson)
pub(all) struct VariantCase {
  name : String
  case_type : Type?
}

///|
pub impl @json.FromJson for VariantCase with fn from_json(json, path) {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "VariantCase: expected object"))
  }
  let name = match obj.get("name") {
    Some(String(s)) => s
    _ => raise @json.JsonDecodeError((path, "VariantCase: missing name"))
  }
  let case_type : Type? = match obj.get("type") {
    Some(Null) | None => None
    Some(t) => Some(@json.from_json(t, path=path.add_key("type")))
  }
  { name, case_type, }
}

///|
/// Handle kind for resource references
#derive(Show, Eq, ToJson)
pub(all) enum HandleKind {
  Own(Int32) // type_id of the resource
  Borrow(Int32) // type_id of the resource
}

///|
pub impl @json.FromJson for HandleKind with fn from_json(json, path) {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "HandleKind: expected object"))
  }
  match obj.get("own") {
    Some(Number(n, ..)) => return Own(n.to_int())
    _ => ()
  }
  match obj.get("borrow") {
    Some(Number(n, ..)) => return Borrow(n.to_int())
    _ => ()
  }
  raise @json.JsonDecodeError((path, "HandleKind: unknown handle kind"))
}

///|
/// Type kind
#derive(Show, Eq, ToJson)
pub(all) enum TypeKind {
  Record(Array[RecordField])
  Variant(Array[VariantCase])
  List(Type)
  Option(Type)
  Result(ok~ : Type?, err~ : Type?)
  Tuple(Array[Type])
  Flags(Array[String])
  Enum(Array[String])
  Alias(Type)
  Resource // opaque resource type
  Handle(HandleKind) // own<T> or borrow<T>
}

///|
pub impl @json.FromJson for TypeKind with fn from_json(json, path) {
  // Handle string kinds (like "resource")
  match json {
    String(s) =>
      match s {
        "resource" => return Resource
        _ =>
          raise @json.JsonDecodeError(
            (path, "TypeKind: unknown string kind " + s),
          )
      }
    _ => ()
  }
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "TypeKind: expected object or string"))
  }
  // Check each possible kind
  match obj.get("record") {
    Some(Object(rec)) =>
      match rec.get("fields") {
        Some(Array(fields)) => {
          let parsed : Array[RecordField] = []
          for i, f in fields {
            parsed.push(
              @json.from_json(
                f,
                path=path.add_key("record").add_key("fields").add_index(i),
              ),
            )
          }
          return Record(parsed)
        }
        _ => ()
      }
    _ => ()
  }
  match obj.get("variant") {
    Some(Object(variant_obj)) =>
      match variant_obj.get("cases") {
        Some(Array(cases)) => {
          let parsed : Array[VariantCase] = []
          for i, c in cases {
            parsed.push(
              @json.from_json(
                c,
                path=path.add_key("variant").add_key("cases").add_index(i),
              ),
            )
          }
          return Variant(parsed)
        }
        _ => ()
      }
    _ => ()
  }
  match obj.get("list") {
    Some(t) => return List(@json.from_json(t, path=path.add_key("list")))
    _ => ()
  }
  match obj.get("option") {
    Some(t) => return Option(@json.from_json(t, path=path.add_key("option")))
    _ => ()
  }
  match obj.get("result") {
    Some(Object(res)) => {
      let ok : Type? = match res.get("ok") {
        Some(Null) | None => None
        Some(t) =>
          Some(@json.from_json(t, path=path.add_key("result").add_key("ok")))
      }
      let err : Type? = match res.get("err") {
        Some(Null) | None => None
        Some(t) =>
          Some(@json.from_json(t, path=path.add_key("result").add_key("err")))
      }
      return Result(ok~, err~)
    }
    _ => ()
  }
  match obj.get("tuple") {
    Some(Object(tup)) =>
      match tup.get("types") {
        Some(Array(types)) => {
          let parsed : Array[Type] = []
          for i, t in types {
            parsed.push(
              @json.from_json(
                t,
                path=path.add_key("tuple").add_key("types").add_index(i),
              ),
            )
          }
          return Tuple(parsed)
        }
        _ => ()
      }
    _ => ()
  }
  match obj.get("flags") {
    Some(Object(fl)) =>
      match fl.get("flags") {
        Some(Array(flags)) => {
          let parsed : Array[String] = []
          for f in flags {
            guard f is Object(fobj) else { continue }
            match fobj.get("name") {
              Some(String(s)) => parsed.push(s)
              _ => ()
            }
          }
          return Flags(parsed)
        }
        _ => ()
      }
    _ => ()
  }
  match obj.get("enum") {
    Some(Object(en)) =>
      match en.get("cases") {
        Some(Array(cases)) => {
          let parsed : Array[String] = []
          for c in cases {
            guard c is Object(cobj) else { continue }
            match cobj.get("name") {
              Some(String(s)) => parsed.push(s)
              _ => ()
            }
          }
          return Enum(parsed)
        }
        _ => ()
      }
    _ => ()
  }
  // Alias type (direct type reference)
  match obj.get("type") {
    Some(t) => return Alias(@json.from_json(t, path=path.add_key("type")))
    _ => ()
  }
  // Handle type (own<T> or borrow<T>)
  match obj.get("handle") {
    Some(h) => return Handle(@json.from_json(h, path=path.add_key("handle")))
    _ => ()
  }
  raise @json.JsonDecodeError((path, "TypeKind: unknown kind"))
}

///|
/// Type definition
#derive(Show, Eq, ToJson)
pub(all) struct TypeDef {
  name : String?
  kind : TypeKind
  owner : TypeOwner
}

///|
pub impl @json.FromJson for TypeDef with fn from_json(json, path) {
  guard json is Object(obj) else {
    raise @json.JsonDecodeError((path, "TypeDef: expected object"))
  }
  let name : String? = match obj.get("name") {
    Some(String(s)) => Some(s)
    _ => None
  }
  let kind : TypeKind = match obj.get("kind") {
    Some(k) => @json.from_json(k, path=path.add_key("kind"))
    _ => raise @json.JsonDecodeError((path, "TypeDef: missing kind"))
  }
  let owner : TypeOwner = match obj.get("owner") {
    Some(o) => @json.from_json(o, path=path.add_key("owner"))
    _ => TypeOwner::None
  }
  { name, kind, owner, }
}

///|
/// Full resolve structure
#derive(Show, Eq, FromJson, ToJson)
pub(all) struct Resolve {
  worlds : Array[World]
  interfaces : Array[Interface]
  types : Array[TypeDef]
  packages : Array[Package]
}

///|
/// Input from resolve-json tool
#derive(Show, Eq, FromJson, ToJson)
pub(all) struct ResolveInput {
  resolve : Resolve
  world_id : Int32
}
