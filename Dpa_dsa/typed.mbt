///|
/// Typed helpers over Dpa_dsa sys bindings.
/// BOOL → `result_from_bool`.

#cfg(platform="windows")
pub fn clone(hdpa : UInt64, hdpa_new : UInt64) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let h = dpa__clone(hdpa, hdpa_new)
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

#cfg(not(platform="windows"))
pub fn clone(hdpa : UInt64, hdpa_new : UInt64) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(hdpa)
  ignore(hdpa_new)
  Ok(0)
}

#cfg(platform="windows")
pub fn create(c_item_grow : Int32) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let h = dpa__create(c_item_grow)
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

#cfg(not(platform="windows"))
pub fn create(c_item_grow : Int32) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(c_item_grow)
  Ok(0)
}

#cfg(platform="windows")
pub fn create_ex(cp_grow : Int32, hheap : UInt64) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let h = dpa__create_ex(cp_grow, hheap)
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

#cfg(not(platform="windows"))
pub fn create_ex(cp_grow : Int32, hheap : UInt64) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(cp_grow)
  ignore(hheap)
  Ok(0)
}

#cfg(platform="windows")
pub fn delete_all_ptrs(hdpa : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dpa__delete_all_ptrs(hdpa))
}

#cfg(not(platform="windows"))
pub fn delete_all_ptrs(hdpa : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hdpa)
  Ok(())
}

#cfg(platform="windows")
pub fn destroy(hdpa : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dpa__destroy(hdpa))
}

#cfg(not(platform="windows"))
pub fn destroy(hdpa : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hdpa)
  Ok(())
}

#cfg(platform="windows")
pub fn grow(pdpa : UInt64, cp : Int32) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dpa__grow(pdpa, cp))
}

#cfg(not(platform="windows"))
pub fn grow(pdpa : UInt64, cp : Int32) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(pdpa)
  ignore(cp)
  Ok(())
}

#cfg(platform="windows")
pub fn insert_ptr(hdpa : UInt64, i : Int32, p : UInt64) -> Result[Int32, @Win32Runtime.Win32Error] {
  let i = dpa__insert_ptr(hdpa, i, p)
  if i < 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(i)
  }
}

#cfg(not(platform="windows"))
pub fn insert_ptr(hdpa : UInt64, i : Int32, p : UInt64) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(hdpa)
  ignore(i)
  ignore(p)
  Ok(0)
}

#cfg(platform="windows")
pub fn set_ptr(hdpa : UInt64, i : Int32, p : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dpa__set_ptr(hdpa, i, p))
}

#cfg(not(platform="windows"))
pub fn set_ptr(hdpa : UInt64, i : Int32, p : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hdpa)
  ignore(i)
  ignore(p)
  Ok(())
}

#cfg(platform="windows")
pub fn try_clone(hdsa : UInt64) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let h = dsa__clone(hdsa)
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

#cfg(not(platform="windows"))
pub fn try_clone(hdsa : UInt64) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(hdsa)
  Ok(0)
}

#cfg(platform="windows")
pub fn try_create(cb_item : Int32, c_item_grow : Int32) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let h = dsa__create(cb_item, c_item_grow)
  if h == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(h)
  }
}

#cfg(not(platform="windows"))
pub fn try_create(cb_item : Int32, c_item_grow : Int32) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(cb_item)
  ignore(c_item_grow)
  Ok(0)
}

#cfg(platform="windows")
pub fn delete_all_items(hdsa : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dsa__delete_all_items(hdsa))
}

#cfg(not(platform="windows"))
pub fn delete_all_items(hdsa : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hdsa)
  Ok(())
}

#cfg(platform="windows")
pub fn delete_item(hdsa : UInt64, i : Int32) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dsa__delete_item(hdsa, i))
}

#cfg(not(platform="windows"))
pub fn delete_item(hdsa : UInt64, i : Int32) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hdsa)
  ignore(i)
  Ok(())
}

#cfg(platform="windows")
pub fn try_destroy(hdsa : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dsa__destroy(hdsa))
}

#cfg(not(platform="windows"))
pub fn try_destroy(hdsa : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hdsa)
  Ok(())
}

#cfg(platform="windows")
pub fn get_item(hdsa : UInt64, i : Int32, pitem : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dsa__get_item(hdsa, i, pitem))
}

#cfg(not(platform="windows"))
pub fn get_item(hdsa : UInt64, i : Int32, pitem : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hdsa)
  ignore(i)
  ignore(pitem)
  Ok(())
}

#cfg(platform="windows")
pub fn insert_item(hdsa : UInt64, i : Int32, pitem : UInt64) -> Result[Int32, @Win32Runtime.Win32Error] {
  let i = dsa__insert_item(hdsa, i, pitem)
  if i < 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(i)
  }
}

#cfg(not(platform="windows"))
pub fn insert_item(hdsa : UInt64, i : Int32, pitem : UInt64) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(hdsa)
  ignore(i)
  ignore(pitem)
  Ok(0)
}

#cfg(platform="windows")
pub fn set_item(hdsa : UInt64, i : Int32, pitem : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(dsa__set_item(hdsa, i, pitem))
}

#cfg(not(platform="windows"))
pub fn set_item(hdsa : UInt64, i : Int32, pitem : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hdsa)
  ignore(i)
  ignore(pitem)
  Ok(())
}

#cfg(platform="windows")
pub fn set_ptr_w(ppsz : Bytes, psz : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(str__set_ptr_w(ppsz, psz))
}

#cfg(not(platform="windows"))
pub fn set_ptr_w(ppsz : Bytes, psz : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(ppsz)
  ignore(psz)
  Ok(())
}
