///|
/// Curated `qos.h` service-type constants. `qos.rdl` has 0 extern fns;
/// runtime QOS APIs are in `qos2` (qwave.dll).

///|
pub const SERVICETYPE_NOTRAFFIC : UInt = 0U

///|
pub const SERVICETYPE_BESTEFFORT : UInt = 1U

///|
pub const SERVICETYPE_CONTROLLEDLOAD : UInt = 2U

///|
pub const SERVICETYPE_GUARANTEED : UInt = 3U

///|
pub const SERVICETYPE_NETWORK_UNAVAILABLE : UInt = 4U

///|
pub const SERVICETYPE_GENERAL_INFORMATION : UInt = 5U

///|
pub const SERVICETYPE_NOCHANGE : UInt = 6U

///|
pub const SERVICETYPE_NONCONFORMING : UInt = 9U

///|
pub const SERVICETYPE_NETWORK_CONTROL : UInt = 10U

///|
pub const SERVICETYPE_QUALITATIVE : UInt = 13U

///|
pub const QOS_NOT_SPECIFIED : UInt = 4294967295U

///|
pub const POSITIVE_INFINITY_RATE : UInt = 4294967294U
