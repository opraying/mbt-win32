///|
/// Curated `windef.h` DPI / HFILE sentinels. `windef.rdl` has 0 extern fns.
/// DPI_AWARENESS_CONTEXT_* are opaque pseudo-handles stored as Int here.

///|
pub const APP_LOCAL_DEVICE_ID_SIZE : Int = 32

///|
pub const HFILE_ERROR : Int = -1

///|
pub const DPI_AWARENESS_CONTEXT_UNAWARE : Int = -1

///|
pub const DPI_AWARENESS_CONTEXT_SYSTEM_AWARE : Int = -2

///|
pub const DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE : Int = -3

///|
pub const DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 : Int = -4

///|
pub const DPI_AWARENESS_CONTEXT_UNAWARE_GDISCALED : Int = -5
