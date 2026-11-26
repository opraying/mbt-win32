///|
/// Curated `fwptypes.h` WFP action/condition flags. `fwptypes.rdl` has 0 extern fns.

///|
pub const FWP_ACTION_BLOCK : Int32 = 4097

///|
pub const FWP_ACTION_PERMIT : Int32 = 4098

///|
pub const FWP_ACTION_CONTINUE : Int32 = 8198

///|
pub const FWP_ACTION_NONE : Int32 = 7

///|
pub const FWP_ACTION_NONE_NO_MATCH : Int32 = 8

///|
pub const FWP_ACTION_CALLOUT_TERMINATING : Int32 = 20483

///|
pub const FWP_ACTION_CALLOUT_INSPECTION : Int32 = 24580

///|
pub const FWP_ACTION_CALLOUT_UNKNOWN : Int32 = 16389

///|
pub const FWP_ACTION_FLAG_TERMINATING : Int32 = 4096

///|
pub const FWP_ACTION_FLAG_NON_TERMINATING : Int32 = 8192

///|
pub const FWP_ACTION_FLAG_CALLOUT : Int32 = 16384

///|
pub const FWP_ACTRL_MATCH_FILTER : Int32 = 1

///|
pub const FWP_CONDITION_FLAG_IS_LOOPBACK : Int32 = 1

///|
pub const FWP_CONDITION_FLAG_IS_IPSEC_SECURED : Int32 = 2

///|
pub const FWP_CONDITION_FLAG_IS_REAUTHORIZE : Int32 = 4

///|
pub const FWP_CONDITION_FLAG_IS_WILDCARD_BIND : Int32 = 8

///|
pub const FWP_FILTER_ENUM_FLAG_BEST_TERMINATING_MATCH : Int32 = 1

///|
pub const FWP_FILTER_ENUM_FLAG_SORTED : Int32 = 2

///|
pub const FWP_CALLOUT_FLAG_CONDITIONAL_ON_FLOW : Int32 = 1

///|
pub const FWP_CALLOUT_FLAG_ALLOW_OFFLOAD : Int32 = 2

///|
pub const FWP_V6_ADDR_SIZE : Int32 = 16

///|
pub const FWP_BYTE_ARRAY6_SIZE : Int32 = 6

///|
pub const FWP_BYTEMAP_ARRAY64_SIZE : Int32 = 8
