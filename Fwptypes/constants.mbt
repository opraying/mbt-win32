///|
/// Curated `fwptypes.h` WFP action/condition flags. `fwptypes.rdl` has 0 extern fns.

///|
pub const FWP_ACTION_BLOCK : Int = 4097

///|
pub const FWP_ACTION_PERMIT : Int = 4098

///|
pub const FWP_ACTION_CONTINUE : Int = 8198

///|
pub const FWP_ACTION_NONE : Int = 7

///|
pub const FWP_ACTION_NONE_NO_MATCH : Int = 8

///|
pub const FWP_ACTION_CALLOUT_TERMINATING : Int = 20483

///|
pub const FWP_ACTION_CALLOUT_INSPECTION : Int = 24580

///|
pub const FWP_ACTION_CALLOUT_UNKNOWN : Int = 16389

///|
pub const FWP_ACTION_FLAG_TERMINATING : Int = 4096

///|
pub const FWP_ACTION_FLAG_NON_TERMINATING : Int = 8192

///|
pub const FWP_ACTION_FLAG_CALLOUT : Int = 16384

///|
pub const FWP_ACTRL_MATCH_FILTER : Int = 1

///|
pub const FWP_CONDITION_FLAG_IS_LOOPBACK : Int = 1

///|
pub const FWP_CONDITION_FLAG_IS_IPSEC_SECURED : Int = 2

///|
pub const FWP_CONDITION_FLAG_IS_REAUTHORIZE : Int = 4

///|
pub const FWP_CONDITION_FLAG_IS_WILDCARD_BIND : Int = 8

///|
pub const FWP_FILTER_ENUM_FLAG_BEST_TERMINATING_MATCH : Int = 1

///|
pub const FWP_FILTER_ENUM_FLAG_SORTED : Int = 2

///|
pub const FWP_CALLOUT_FLAG_CONDITIONAL_ON_FLOW : Int = 1

///|
pub const FWP_CALLOUT_FLAG_ALLOW_OFFLOAD : Int = 2

///|
pub const FWP_V6_ADDR_SIZE : Int = 16

///|
pub const FWP_BYTE_ARRAY6_SIZE : Int = 6

///|
pub const FWP_BYTEMAP_ARRAY64_SIZE : Int = 8
