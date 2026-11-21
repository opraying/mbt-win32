///|
/// Curated `cfg.h` device-node problem / status constants. `cfg.rdl` has 0 extern fns.

///|
pub const NUM_CM_PROB : Int = 58

///|
pub const CM_PROB_NOT_CONFIGURED : Int = 1

///|
pub const CM_PROB_DEVLOADER_FAILED : Int = 2

///|
pub const CM_PROB_OUT_OF_MEMORY : Int = 3

///|
pub const CM_PROB_FAILED_START : Int = 10

///|
pub const CM_PROB_NORMAL_CONFLICT : Int = 12

///|
pub const CM_PROB_NEED_RESTART : Int = 14

///|
pub const CM_PROB_REENUMERATION : Int = 15

///|
pub const CM_PROB_REINSTALL : Int = 18

///|
pub const CM_PROB_REGISTRY : Int = 19

///|
pub const CM_PROB_WILL_BE_REMOVED : Int = 21

///|
pub const CM_PROB_DISABLED : Int = 22

///|
pub const CM_PROB_DEVICE_NOT_THERE : Int = 24

///|
pub const CM_PROB_FAILED_INSTALL : Int = 28

///|
pub const CM_PROB_HARDWARE_DISABLED : Int = 29

///|
pub const CM_PROB_DISABLED_SERVICE : Int = 32

///|
pub const CM_PROB_DRIVER_FAILED_LOAD : Int = 39

///|
pub const CM_PROB_DRIVER_BLOCKED : Int = 48

///|
pub const CM_PROB_UNSIGNED_DRIVER : Int = 52

///|
pub const DN_ROOT_ENUMERATED : Int = 1

///|
pub const DN_DRIVER_LOADED : Int = 2

///|
pub const DN_STARTED : Int = 8

///|
pub const DN_HAS_PROBLEM : Int = 1024

///|
pub const DN_DISABLEABLE : Int = 8192

///|
pub const DN_REMOVABLE : Int = 16384

///|
pub const DN_NEED_RESTART : Int = 256

///|
pub const DN_DRIVER_BLOCKED : Int = 64

///|
pub const LCPRI_FORCECONFIG : Int = 0

///|
pub const LCPRI_BOOTCONFIG : Int = 1

///|
pub const LCPRI_NORMAL : Int = 12288

///|
pub const LCPRI_DISABLED : Int = 65535
