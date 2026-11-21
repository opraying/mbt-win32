///|
/// Curated `tcpestats.h` enum values. `tcpestats.rdl` has 0 extern fns;
/// runtime APIs are in `iphlpapi` (`GetPerTcpConnectionEStats`, …).

/// TCP_BOOLEAN_OPTIONAL
pub const TcpBoolOptDisabled : Int = 0

///|
pub const TcpBoolOptEnabled : Int = 1

///|
pub const TcpBoolOptUnchanged : Int = -1

/// TCP_ESTATS_TYPE
pub const TcpConnectionEstatsSynOpts : Int = 0

///|
pub const TcpConnectionEstatsData : Int = 1

///|
pub const TcpConnectionEstatsSndCong : Int = 2

///|
pub const TcpConnectionEstatsPath : Int = 3

///|
pub const TcpConnectionEstatsSendBuff : Int = 4

///|
pub const TcpConnectionEstatsRec : Int = 5

///|
pub const TcpConnectionEstatsObsRec : Int = 6

///|
pub const TcpConnectionEstatsBandwidth : Int = 7

///|
pub const TcpConnectionEstatsFineRtt : Int = 8

///|
pub const TcpConnectionEstatsMaximum : Int = 9

/// TCP_SOFT_ERROR
pub const TcpErrorNone : Int = 0

///|
pub const TcpErrorBelowDataWindow : Int = 1

///|
pub const TcpErrorAboveDataWindow : Int = 2

///|
pub const TcpErrorDataChecksumError : Int = 7

///|
pub const TcpErrorDataLengthError : Int = 8
