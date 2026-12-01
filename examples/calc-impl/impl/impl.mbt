///|
#export_name("my:calc/calc#add")
pub fn wasm_export_add(a : UInt, b : UInt) -> UInt {
  let calculator = @calc.Calculator::{}
  calculator.add(a, b)
}
