///|
/// Typed `FOLDERID_*` known-folder GUIDs (for `@Shlobj_core.known_folder_path`).
/// Pure values: available on every host.

///|
/// `FOLDERID_LocalAppData` = `{f1b32785-6fba-4fcf-9d55-7b8e7f157091}`.
pub fn folderid_local_app_data() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0xf1b32785U, 0x6fba, 0x4fcf, b'\x9d', b'\x55', b'\x7b', b'\x8e', b'\x7f', b'\x15',
    b'\x70', b'\x91',
  )
}

///|
/// `FOLDERID_RoamingAppData` = `{3eb685db-65f9-4cf6-a03a-e3ef65729f3d}`.
pub fn folderid_roaming_app_data() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0x3eb685dbU, 0x65f9, 0x4cf6, b'\xa0', b'\x3a', b'\xe3', b'\xef', b'\x65', b'\x72',
    b'\x9f', b'\x3d',
  )
}

///|
/// `FOLDERID_Documents` = `{fdd39ad0-238f-46af-adb4-6c85480369c7}`.
pub fn folderid_documents() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0xfdd39ad0U, 0x238f, 0x46af, b'\xad', b'\xb4', b'\x6c', b'\x85', b'\x48', b'\x03',
    b'\x69', b'\xc7',
  )
}

///|
/// `FOLDERID_Desktop` = `{b4bfcc3a-db2c-424c-b029-7fe99a87c641}`.
pub fn folderid_desktop() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0xb4bfcc3aU, 0xdb2c, 0x424c, b'\xb0', b'\x29', b'\x7f', b'\xe9', b'\x9a', b'\x87',
    b'\xc6', b'\x41',
  )
}

///|
/// `FOLDERID_Profile` = `{5e6c858f-0e22-4760-9afe-ea3317b67173}`.
pub fn folderid_profile() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0x5e6c858fU, 0x0e22, 0x4760, b'\x9a', b'\xfe', b'\xea', b'\x33', b'\x17', b'\xb6',
    b'\x71', b'\x73',
  )
}

///|
/// `FOLDERID_Windows` = `{f38bf404-1d43-42f2-9305-67de0b28fc23}`.
pub fn folderid_windows() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0xf38bf404U, 0x1d43, 0x42f2, b'\x93', b'\x05', b'\x67', b'\xde', b'\x0b', b'\x28',
    b'\xfc', b'\x23',
  )
}

///|
/// `FOLDERID_System` = `{1ac14e77-02e7-4e5d-b744-2eb1ae5198b7}`.
pub fn folderid_system() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0x1ac14e77U, 0x02e7, 0x4e5d, b'\xb7', b'\x44', b'\x2e', b'\xb1', b'\xae', b'\x51',
    b'\x98', b'\xb7',
  )
}
