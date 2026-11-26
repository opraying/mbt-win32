///|
/// Curated `cfg.h` device-node problem / status constants. `cfg.rdl` has 0 extern fns.

///|
pub const NUM_CM_PROB : Int32 = 58

///|
pub const CM_PROB_NOT_CONFIGURED : Int32 = 1

///|
pub const CM_PROB_DEVLOADER_FAILED : Int32 = 2

///|
pub const CM_PROB_OUT_OF_MEMORY : Int32 = 3

///|
pub const CM_PROB_FAILED_START : Int32 = 10

///|
pub const CM_PROB_NORMAL_CONFLICT : Int32 = 12

///|
pub const CM_PROB_NEED_RESTART : Int32 = 14

///|
pub const CM_PROB_REENUMERATION : Int32 = 15

///|
pub const CM_PROB_REINSTALL : Int32 = 18

///|
pub const CM_PROB_REGISTRY : Int32 = 19

///|
pub const CM_PROB_WILL_BE_REMOVED : Int32 = 21

///|
pub const CM_PROB_DISABLED : Int32 = 22

///|
pub const CM_PROB_DEVICE_NOT_THERE : Int32 = 24

///|
pub const CM_PROB_FAILED_INSTALL : Int32 = 28

///|
pub const CM_PROB_HARDWARE_DISABLED : Int32 = 29

///|
pub const CM_PROB_DISABLED_SERVICE : Int32 = 32

///|
pub const CM_PROB_DRIVER_FAILED_LOAD : Int32 = 39

///|
pub const CM_PROB_DRIVER_BLOCKED : Int32 = 48

///|
pub const CM_PROB_UNSIGNED_DRIVER : Int32 = 52

///|
pub const DN_ROOT_ENUMERATED : Int32 = 1

///|
pub const DN_DRIVER_LOADED : Int32 = 2

///|
pub const DN_STARTED : Int32 = 8

///|
pub const DN_HAS_PROBLEM : Int32 = 1024

///|
pub const DN_DISABLEABLE : Int32 = 8192

///|
pub const DN_REMOVABLE : Int32 = 16384

///|
pub const DN_NEED_RESTART : Int32 = 256

///|
pub const DN_DRIVER_BLOCKED : Int32 = 64

///|
pub const LCPRI_FORCECONFIG : Int32 = 0

///|
pub const LCPRI_BOOTCONFIG : Int32 = 1

///|
pub const LCPRI_NORMAL : Int32 = 12288

///|
pub const LCPRI_DISABLED : Int32 = 65535
