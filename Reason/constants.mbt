///|
/// Curated `reason.h` shutdown-reason flags. `reason.rdl` has 0 extern fns.

///|
pub const MAX_NUM_REASONS : Int = 256

///|
pub const MAX_REASON_BUGID_LEN : Int = 32

///|
pub const MAX_REASON_COMMENT_LEN : Int = 512

///|
pub const MAX_REASON_DESC_LEN : Int = 256

///|
pub const MAX_REASON_NAME_LEN : Int = 64

///|
pub const POLICY_SHOWREASONUI_NEVER : Int = 0

///|
pub const POLICY_SHOWREASONUI_ALWAYS : Int = 1

///|
pub const POLICY_SHOWREASONUI_WORKSTATIONONLY : Int = 2

///|
pub const POLICY_SHOWREASONUI_SERVERONLY : Int = 3

///|
pub const SHTDN_REASON_FLAG_COMMENT_REQUIRED : Int = 16777216

///|
pub const SHTDN_REASON_FLAG_DIRTY_PROBLEM_ID_REQUIRED : Int = 33554432

///|
pub const SHTDN_REASON_FLAG_CLEAN_UI : Int = 67108864

///|
pub const SHTDN_REASON_FLAG_DIRTY_UI : Int = 134217728

///|
pub const SHTDN_REASON_FLAG_USER_DEFINED : Int = 1073741824

/// Planned bit (`0x80000000`)
pub const SHTDN_REASON_FLAG_PLANNED : UInt = 2147483648U

///|
pub const SHTDN_REASON_MAJOR_OTHER : Int = 0

///|
pub const SHTDN_REASON_MAJOR_HARDWARE : Int = 65536

///|
pub const SHTDN_REASON_MAJOR_OPERATINGSYSTEM : Int = 131072

///|
pub const SHTDN_REASON_MAJOR_SOFTWARE : Int = 196608

///|
pub const SHTDN_REASON_MAJOR_APPLICATION : Int = 262144

///|
pub const SHTDN_REASON_MAJOR_SYSTEM : Int = 327680

///|
pub const SHTDN_REASON_MAJOR_POWER : Int = 393216

///|
pub const SHTDN_REASON_MINOR_MAINTENANCE : Int = 1

///|
pub const SHTDN_REASON_MINOR_INSTALLATION : Int = 2

///|
pub const SHTDN_REASON_MINOR_HUNG : Int = 5

///|
pub const SHTDN_REASON_MINOR_BLUESCREEN : Int = 15
