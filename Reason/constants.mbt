///|
/// Curated `reason.h` shutdown-reason flags. `reason.rdl` has 0 extern fns.

///|
pub const MAX_NUM_REASONS : Int32 = 256

///|
pub const MAX_REASON_BUGID_LEN : Int32 = 32

///|
pub const MAX_REASON_COMMENT_LEN : Int32 = 512

///|
pub const MAX_REASON_DESC_LEN : Int32 = 256

///|
pub const MAX_REASON_NAME_LEN : Int32 = 64

///|
pub const POLICY_SHOWREASONUI_NEVER : Int32 = 0

///|
pub const POLICY_SHOWREASONUI_ALWAYS : Int32 = 1

///|
pub const POLICY_SHOWREASONUI_WORKSTATIONONLY : Int32 = 2

///|
pub const POLICY_SHOWREASONUI_SERVERONLY : Int32 = 3

///|
pub const SHTDN_REASON_FLAG_COMMENT_REQUIRED : Int32 = 16777216

///|
pub const SHTDN_REASON_FLAG_DIRTY_PROBLEM_ID_REQUIRED : Int32 = 33554432

///|
pub const SHTDN_REASON_FLAG_CLEAN_UI : Int32 = 67108864

///|
pub const SHTDN_REASON_FLAG_DIRTY_UI : Int32 = 134217728

///|
pub const SHTDN_REASON_FLAG_USER_DEFINED : Int32 = 1073741824

///|
/// Planned bit (`0x80000000`)
pub const SHTDN_REASON_FLAG_PLANNED : UInt32 = 2147483648U

///|
pub const SHTDN_REASON_MAJOR_OTHER : Int32 = 0

///|
pub const SHTDN_REASON_MAJOR_HARDWARE : Int32 = 65536

///|
pub const SHTDN_REASON_MAJOR_OPERATINGSYSTEM : Int32 = 131072

///|
pub const SHTDN_REASON_MAJOR_SOFTWARE : Int32 = 196608

///|
pub const SHTDN_REASON_MAJOR_APPLICATION : Int32 = 262144

///|
pub const SHTDN_REASON_MAJOR_SYSTEM : Int32 = 327680

///|
pub const SHTDN_REASON_MAJOR_POWER : Int32 = 393216

///|
pub const SHTDN_REASON_MINOR_MAINTENANCE : Int32 = 1

///|
pub const SHTDN_REASON_MINOR_INSTALLATION : Int32 = 2

///|
pub const SHTDN_REASON_MINOR_HUNG : Int32 = 5

///|
pub const SHTDN_REASON_MINOR_BLUESCREEN : Int32 = 15
