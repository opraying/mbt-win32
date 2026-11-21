test "package readme links to Microsoft documentation when the page exists" {
  assert_eq(
    package_blurb("Sysinfoapi", "metadata/win32/sysinfoapi.rdl", ""),
    "MoonBit bindings to the Win32 [sysinfoapi](https://learn.microsoft.com/windows/win32/api/sysinfoapi/) header.",
  )
  assert_eq(
    package_blurb("Sal", "metadata/win32/sal.rdl", ""),
    "MoonBit bindings to the Win32 `sal` header.",
  )
  assert_eq(
    package_blurb("Windows_Foundation", "", "Windows.Foundation"),
    "MoonBit bindings to the WinRT namespace [Windows.Foundation](https://learn.microsoft.com/uwp/api/windows.foundation).",
  )
  assert_eq(
    package_readme(
      "Sysinfoapi",
      "MoonBit bindings to the Win32 [sysinfoapi](https://learn.microsoft.com/windows/win32/api/sysinfoapi/) header.",
    ),
    "# Sysinfoapi\n\nMoonBit bindings to the Win32 [sysinfoapi](https://learn.microsoft.com/windows/win32/api/sysinfoapi/) header.\n\nPart of [win32](../README.md).\n",
  )
}
