///|
/// Curated `tcpestats.h` enum values. `tcpestats.rdl` has 0 extern fns;
/// runtime APIs are in `iphlpapi` (`GetPerTcpConnectionEStats`, …).

///|
/// TCP_BOOLEAN_OPTIONAL
pub const TcpBoolOptDisabled : Int32 = 0

///|
pub const TcpBoolOptEnabled : Int32 = 1

///|
pub const TcpBoolOptUnchanged : Int32 = -1

///|
/// TCP_ESTATS_TYPE
pub const TcpConnectionEstatsSynOpts : Int32 = 0

///|
pub const TcpConnectionEstatsData : Int32 = 1

///|
pub const TcpConnectionEstatsSndCong : Int32 = 2

///|
pub const TcpConnectionEstatsPath : Int32 = 3

///|
pub const TcpConnectionEstatsSendBuff : Int32 = 4

///|
pub const TcpConnectionEstatsRec : Int32 = 5

///|
pub const TcpConnectionEstatsObsRec : Int32 = 6

///|
pub const TcpConnectionEstatsBandwidth : Int32 = 7

///|
pub const TcpConnectionEstatsFineRtt : Int32 = 8

///|
pub const TcpConnectionEstatsMaximum : Int32 = 9

///|
/// TCP_SOFT_ERROR
pub const TcpErrorNone : Int32 = 0

///|
pub const TcpErrorBelowDataWindow : Int32 = 1

///|
pub const TcpErrorAboveDataWindow : Int32 = 2

///|
pub const TcpErrorDataChecksumError : Int32 = 7

///|
pub const TcpErrorDataLengthError : Int32 = 8
