///|
/// Curated Win32 error / HRESULT constants from `winerror.h`.
///
/// `winerror.rdl` is constant-only (~7450 entries, 0 functions). Win32Tools does
/// not yet project winmd/RDL constants into MoonBit, so this package keeps a
/// small stable subset by hand (same approach as `@Foundation`). Expand as
/// callers need; do not dump the full RDL here.

///|
/// `ERROR_SUCCESS` / `NO_ERROR`
pub const ERROR_SUCCESS : Int32 = 0

///|
pub const NO_ERROR : Int32 = 0

///|
pub const ERROR_FILE_NOT_FOUND : Int32 = 2

///|
pub const ERROR_PATH_NOT_FOUND : Int32 = 3

///|
pub const ERROR_ACCESS_DENIED : Int32 = 5

///|
pub const ERROR_INVALID_HANDLE : Int32 = 6

///|
pub const ERROR_NOT_ENOUGH_MEMORY : Int32 = 8

///|
pub const ERROR_INVALID_PARAMETER : Int32 = 87

///|
pub const ERROR_INSUFFICIENT_BUFFER : Int32 = 122

///|
pub const ERROR_ALREADY_EXISTS : Int32 = 183

///|
pub const ERROR_IO_PENDING : Int32 = 997

///|
pub const ERROR_BROKEN_PIPE : Int32 = 109

///|
pub const ERROR_MORE_DATA : Int32 = 234

///|
pub const ERROR_NO_MORE_FILES : Int32 = 18

///|
pub const ERROR_OPERATION_ABORTED : Int32 = 995

///|
pub const ERROR_HANDLE_EOF : Int32 = 38

///|
pub const ERROR_SHARING_VIOLATION : Int32 = 32

///|
pub const ERROR_LOCK_VIOLATION : Int32 = 33

///|
pub const ERROR_MOD_NOT_FOUND : Int32 = 126

///|
pub const ERROR_PROC_NOT_FOUND : Int32 = 127

///|
pub const ERROR_BUSY : Int32 = 170

///|
pub const ERROR_CANCELLED : Int32 = 1223

///|
pub const ERROR_TIMEOUT : Int32 = 1460

///|
pub const ERROR_NO_DATA : Int32 = 232

///|
pub const ERROR_PIPE_BUSY : Int32 = 231

///|
pub const ERROR_DISK_FULL : Int32 = 112

///|
pub const ERROR_DIR_NOT_EMPTY : Int32 = 145

///|
pub const ERROR_WRITE_PROTECT : Int32 = 19

///|
pub const ERROR_NOT_READY : Int32 = 21

///|
pub const ERROR_SEM_TIMEOUT : Int32 = 121

///|
pub const ERROR_BAD_PATHNAME : Int32 = 161

///|
/// `WAIT_TIMEOUT` as Win32 error code (also a wait status; see `@Foundation`).
pub const WAIT_TIMEOUT : Int32 = 258

///|
/// HRESULT success (`S_OK`). Not present as a named const in winerror.rdl; value is 0.
pub const S_OK : Int32 = 0

///|
pub const S_FALSE : Int32 = 1

///|
pub const E_NOTIMPL : Int32 = -2147467263 // 0x80004001

///|
pub const E_POINTER : Int32 = -2147467261 // 0x80004003

///|
pub const E_ABORT : Int32 = -2147467260 // 0x80004004

///|
pub const E_FAIL : Int32 = -2147467259 // 0x80004005

///|
pub const E_UNEXPECTED : Int32 = -2147418113 // 0x8000FFFF

///|
pub const E_ACCESSDENIED : Int32 = -2147024891 // 0x80070005

///|
pub const E_HANDLE : Int32 = -2147024890 // 0x80070006

///|
pub const E_OUTOFMEMORY : Int32 = -2147024882 // 0x8007000E

///|
pub const E_INVALIDARG : Int32 = -2147024809 // 0x80070057
