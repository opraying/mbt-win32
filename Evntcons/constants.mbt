///|
/// Curated `evntcons.h` ETW enable/header flags. Functions emit from allowlist.

///|
pub const EVENT_ENABLE_PROPERTY_SID : Int32 = 1

///|
pub const EVENT_ENABLE_PROPERTY_TS_ID : Int32 = 2

///|
pub const EVENT_ENABLE_PROPERTY_STACK_TRACE : Int32 = 4

///|
pub const EVENT_ENABLE_PROPERTY_PSM_KEY : Int32 = 8

///|
pub const EVENT_ENABLE_PROPERTY_IGNORE_KEYWORD_0 : Int32 = 16

///|
pub const EVENT_ENABLE_PROPERTY_PROVIDER_GROUP : Int32 = 32

///|
pub const EVENT_ENABLE_PROPERTY_ENABLE_KEYWORD_0 : Int32 = 64

///|
pub const EVENT_ENABLE_PROPERTY_PROCESS_START_KEY : Int32 = 128

///|
pub const EVENT_ENABLE_PROPERTY_EVENT_KEY : Int32 = 256

///|
pub const EVENT_ENABLE_PROPERTY_EXCLUDE_INPRIVATE : Int32 = 512

///|
pub const EVENT_ENABLE_PROPERTY_ENABLE_SILOS : Int32 = 1024

///|
pub const EVENT_ENABLE_PROPERTY_SOURCE_CONTAINER_TRACKING : Int32 = 2048

///|
pub const EVENT_HEADER_EXT_TYPE_RELATED_ACTIVITYID : Int32 = 1

///|
pub const EVENT_HEADER_EXT_TYPE_SID : Int32 = 2

///|
pub const EVENT_HEADER_EXT_TYPE_STACK_TRACE32 : Int32 = 5

///|
pub const EVENT_HEADER_EXT_TYPE_STACK_TRACE64 : Int32 = 6

///|
pub const EVENT_HEADER_EXT_TYPE_EVENT_KEY : Int32 = 10

///|
pub const EVENT_HEADER_EXT_TYPE_MAX : Int32 = 19

///|
pub const PROCESS_TRACE_MODE_REAL_TIME : Int32 = 256

///|
pub const PROCESS_TRACE_MODE_RAW_TIMESTAMP : Int32 = 4096

///|
pub const PROCESS_TRACE_MODE_EVENT_RECORD : Int32 = 268435456

///|
pub const EVENT_HEADER_FLAG_EXTENDED_INFO : Int32 = 1

///|
pub const EVENT_HEADER_FLAG_PRIVATE_SESSION : Int32 = 2

///|
pub const EVENT_HEADER_FLAG_STRING_ONLY : Int32 = 4

///|
pub const EVENT_HEADER_FLAG_TRACE_MESSAGE : Int32 = 8

///|
pub const EVENT_HEADER_FLAG_NO_CPUTIME : Int32 = 16

///|
pub const EVENT_HEADER_FLAG_32_BIT_HEADER : Int32 = 32

///|
pub const EVENT_HEADER_FLAG_64_BIT_HEADER : Int32 = 64

///|
pub const EVENT_HEADER_FLAG_CLASSIC_HEADER : Int32 = 256

///|
pub const EventSecuritySetDACL : Int32 = 0

///|
pub const EventSecuritySetSACL : Int32 = 1

///|
pub const EventSecurityAddDACL : Int32 = 2

///|
pub const EventSecurityAddSACL : Int32 = 3

///|
pub const EventSecurityMax : Int32 = 4
