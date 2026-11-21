///|
/// Shared Win32 constants used across packages.
/// Not emitted from winmd/RDL — keep the small, stable set here and import
/// `@Foundation` from hand-written code / examples.
///
/// Values match the Windows SDK headers (`winbase.h` / `winerror.h` / `errhandlingapi`).

/// WaitForSingleObject / WaitForMultipleObjects status codes (DWORD).
pub const WAIT_OBJECT_0 : UInt = 0U

///|
pub const WAIT_ABANDONED : UInt = 0x00000080U

///|
pub const WAIT_TIMEOUT : UInt = 0x00000102U

///|
pub const WAIT_FAILED : UInt = 0xFFFFFFFFU

/// Infinite timeout (`dwMilliseconds`) for wait APIs.
pub const INFINITE : UInt = 0xFFFFFFFFU

/// SetErrorMode / SetThreadErrorMode flags.
pub const SEM_FAILCRITICALERRORS : UInt = 0x0001U

///|
pub const SEM_NOGPFAULTERRORBOX : UInt = 0x0002U

///|
pub const SEM_NOALIGNMENTFAULTEXCEPT : UInt = 0x0004U

///|
pub const SEM_NOOPENFILEERRORBOX : UInt = 0x8000U

/// Win32 BOOL literals.
pub const FALSE : Int32 = 0

///|
pub const TRUE : Int32 = 1

/// HANDLE sentinel (all bits set). Bindings map HANDLE → `UInt64`.
pub const INVALID_HANDLE_VALUE : UInt64 = 0xFFFFFFFFFFFFFFFFUL

/// Access mask bits for `CreateFile*` / `dwDesiredAccess` (`GENERIC_*`).
pub const GENERIC_READ : UInt = 0x80000000U

///|
pub const GENERIC_WRITE : UInt = 0x40000000U

///|
pub const GENERIC_EXECUTE : UInt = 0x20000000U

///|
pub const GENERIC_ALL : UInt = 0x10000000U

/// Share mode bits for `CreateFile*` / `dwShareMode` (`FILE_SHARE_*`).
pub const FILE_SHARE_READ : UInt = 0x00000001U

///|
pub const FILE_SHARE_WRITE : UInt = 0x00000002U

///|
pub const FILE_SHARE_DELETE : UInt = 0x00000004U

/// Common `dwFlagsAndAttributes` value (`FILE_ATTRIBUTE_NORMAL`).
pub const FILE_ATTRIBUTE_NORMAL : UInt = 0x00000080U

/// Creation disposition for `CreateFile*` (`dwCreationDisposition`).
pub const CREATE_NEW : UInt = 1U

///|
pub const CREATE_ALWAYS : UInt = 2U

///|
pub const OPEN_EXISTING : UInt = 3U

///|
pub const OPEN_ALWAYS : UInt = 4U

///|
pub const TRUNCATE_EXISTING : UInt = 5U
