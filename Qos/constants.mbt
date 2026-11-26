///|
/// Curated `qos.h` service-type constants. `qos.rdl` has 0 extern fns;
/// runtime QOS APIs are in `qos2` (qwave.dll).

///|
pub const SERVICETYPE_NOTRAFFIC : UInt32 = 0U

///|
pub const SERVICETYPE_BESTEFFORT : UInt32 = 1U

///|
pub const SERVICETYPE_CONTROLLEDLOAD : UInt32 = 2U

///|
pub const SERVICETYPE_GUARANTEED : UInt32 = 3U

///|
pub const SERVICETYPE_NETWORK_UNAVAILABLE : UInt32 = 4U

///|
pub const SERVICETYPE_GENERAL_INFORMATION : UInt32 = 5U

///|
pub const SERVICETYPE_NOCHANGE : UInt32 = 6U

///|
pub const SERVICETYPE_NONCONFORMING : UInt32 = 9U

///|
pub const SERVICETYPE_NETWORK_CONTROL : UInt32 = 10U

///|
pub const SERVICETYPE_QUALITATIVE : UInt32 = 13U

///|
pub const QOS_NOT_SPECIFIED : UInt32 = 4294967295U

///|
pub const POSITIVE_INFINITY_RATE : UInt32 = 4294967294U
