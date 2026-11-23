///|
test "Sysinfoapi processor_architecture_name maps architecture codes" {
  assert_eq(processor_architecture_name_from_id(12), "arm64")
  assert_eq(processor_architecture_name_from_id(9), "x64")
  assert_eq(processor_architecture_name_from_id(0), "x86")
  assert_eq(processor_architecture_name_from_id(5), "unknown")
  assert_eq(processor_architecture_name_from_id(65535), "unknown")
  let name = processor_architecture_name()
  assert_true(
    name == "arm64" || name == "x64" || name == "x86" || name == "unknown",
  )
}
