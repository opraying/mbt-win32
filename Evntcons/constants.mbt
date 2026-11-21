///|
/// Curated `evntcons.h` ETW enable/header flags. Functions emit from allowlist.

///|
pub const EVENT_ENABLE_PROPERTY_SID : Int = 1

///|
pub const EVENT_ENABLE_PROPERTY_TS_ID : Int = 2

///|
pub const EVENT_ENABLE_PROPERTY_STACK_TRACE : Int = 4

///|
pub const EVENT_ENABLE_PROPERTY_PSM_KEY : Int = 8

///|
pub const EVENT_ENABLE_PROPERTY_IGNORE_KEYWORD_0 : Int = 16

///|
pub const EVENT_ENABLE_PROPERTY_PROVIDER_GROUP : Int = 32

///|
pub const EVENT_ENABLE_PROPERTY_ENABLE_KEYWORD_0 : Int = 64

///|
pub const EVENT_ENABLE_PROPERTY_PROCESS_START_KEY : Int = 128

///|
pub const EVENT_ENABLE_PROPERTY_EVENT_KEY : Int = 256

///|
pub const EVENT_ENABLE_PROPERTY_EXCLUDE_INPRIVATE : Int = 512

///|
pub const EVENT_ENABLE_PROPERTY_ENABLE_SILOS : Int = 1024

///|
pub const EVENT_ENABLE_PROPERTY_SOURCE_CONTAINER_TRACKING : Int = 2048

///|
pub const EVENT_HEADER_EXT_TYPE_RELATED_ACTIVITYID : Int = 1

///|
pub const EVENT_HEADER_EXT_TYPE_SID : Int = 2

///|
pub const EVENT_HEADER_EXT_TYPE_STACK_TRACE32 : Int = 5

///|
pub const EVENT_HEADER_EXT_TYPE_STACK_TRACE64 : Int = 6

///|
pub const EVENT_HEADER_EXT_TYPE_EVENT_KEY : Int = 10

///|
pub const EVENT_HEADER_EXT_TYPE_MAX : Int = 19

///|
pub const PROCESS_TRACE_MODE_REAL_TIME : Int = 256

///|
pub const PROCESS_TRACE_MODE_RAW_TIMESTAMP : Int = 4096

///|
pub const PROCESS_TRACE_MODE_EVENT_RECORD : Int = 268435456

///|
pub const EVENT_HEADER_FLAG_EXTENDED_INFO : Int = 1

///|
pub const EVENT_HEADER_FLAG_PRIVATE_SESSION : Int = 2

///|
pub const EVENT_HEADER_FLAG_STRING_ONLY : Int = 4

///|
pub const EVENT_HEADER_FLAG_TRACE_MESSAGE : Int = 8

///|
pub const EVENT_HEADER_FLAG_NO_CPUTIME : Int = 16

///|
pub const EVENT_HEADER_FLAG_32_BIT_HEADER : Int = 32

///|
pub const EVENT_HEADER_FLAG_64_BIT_HEADER : Int = 64

///|
pub const EVENT_HEADER_FLAG_CLASSIC_HEADER : Int = 256

///|
pub const EventSecuritySetDACL : Int = 0

///|
pub const EventSecuritySetSACL : Int = 1

///|
pub const EventSecurityAddDACL : Int = 2

///|
pub const EventSecurityAddSACL : Int = 3

///|
pub const EventSecurityMax : Int = 4
