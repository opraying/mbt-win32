///|
#cfg(platform="windows")
fn platform_name() -> String {
  "windows"
}

///|
#cfg(not(platform="windows"))
fn platform_name() -> String {
  "not-windows"
}

///|
fn main {
  println("platform=\{platform_name()}")
}
