///|
/// Parse error types for both Core WASM and Component Model
#derive(Show)
pub(all) suberror ParseError {
  // Common errors
  UnexpectedEof // Unexpected end of file
  InvalidMagic // Invalid magic number
  UnsupportedVersion // Unsupported version
  InvalidFormat(String) // Invalid format
  // Component Model specific errors
  InvalidLayer // Invalid component layer byte
  UnsupportedSection(UInt32) // Unsupported section type
  InvalidSectionOrder // Invalid section order
  NestedError(String) // Error in nested module/component
}

///|
pub extend ParseError with Show::{to_string}
