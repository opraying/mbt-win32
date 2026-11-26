///|
/// Typed helpers over Esent sys bindings.
/// Status (`0` = success) → `Result[Unit, Int32]`.
#cfg(platform="windows")
pub fn try_jet_add_column_w(
  sesid : UInt64,
  tableid : UInt64,
  sz_column_name : Bytes,
  pcolumndef : Bytes,
  pv_default : UInt64,
  cb_default : UInt32,
  pcolumnid : UInt64,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sz_column_name)
  let st = jet_add_column_w(
    sesid,
    tableid,
    @Win32Runtime.wide_cstr_ptr(sz_column_name),
    pcolumndef,
    pv_default,
    cb_default,
    pcolumnid,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_add_column_w(
  sesid : UInt64,
  tableid : UInt64,
  sz_column_name : Bytes,
  pcolumndef : Bytes,
  pv_default : UInt64,
  cb_default : UInt32,
  pcolumnid : UInt64,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(tableid)
  ignore(sz_column_name)
  ignore(pcolumndef)
  ignore(pv_default)
  ignore(cb_default)
  ignore(pcolumnid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_attach_database2w(
  sesid : UInt64,
  sz_filename : Bytes,
  cpg_database_size_max : UInt32,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sz_filename)
  let st = jet_attach_database2w(
    sesid,
    @Win32Runtime.wide_cstr_ptr(sz_filename),
    cpg_database_size_max,
    grbit,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_attach_database2w(
  sesid : UInt64,
  sz_filename : Bytes,
  cpg_database_size_max : UInt32,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(sz_filename)
  ignore(cpg_database_size_max)
  ignore(grbit)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_begin_session_w(
  instance : UInt64,
  psesid : Bytes,
  sz_user_name : Bytes,
  sz_password : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sz_user_name)
  defer @Win32Runtime.keep_alive(sz_password)
  let st = jet_begin_session_w(
    instance,
    psesid,
    @Win32Runtime.wide_cstr_ptr(sz_user_name),
    @Win32Runtime.wide_cstr_ptr(sz_password),
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_begin_session_w(
  instance : UInt64,
  psesid : Bytes,
  sz_user_name : Bytes,
  sz_password : Bytes,
) -> Result[Unit, Int32] {
  ignore(instance)
  ignore(psesid)
  ignore(sz_user_name)
  ignore(sz_password)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_begin_transaction(sesid : UInt64) -> Result[Unit, Int32] {
  let st = jet_begin_transaction(sesid)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_begin_transaction(sesid : UInt64) -> Result[Unit, Int32] {
  ignore(sesid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_close_database(
  sesid : UInt64,
  dbid : UInt32,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  let st = jet_close_database(sesid, dbid, grbit)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_close_database(
  sesid : UInt64,
  dbid : UInt32,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(dbid)
  ignore(grbit)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_close_table(
  sesid : UInt64,
  tableid : UInt64,
) -> Result[Unit, Int32] {
  let st = jet_close_table(sesid, tableid)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_close_table(
  sesid : UInt64,
  tableid : UInt64,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(tableid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_commit_transaction(
  sesid : UInt64,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  let st = jet_commit_transaction(sesid, grbit)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_commit_transaction(
  sesid : UInt64,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(grbit)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_create_database2w(
  sesid : UInt64,
  sz_filename : Bytes,
  cpg_database_size_max : UInt32,
  pdbid : Bytes,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sz_filename)
  let st = jet_create_database2w(
    sesid,
    @Win32Runtime.wide_cstr_ptr(sz_filename),
    cpg_database_size_max,
    pdbid,
    grbit,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_create_database2w(
  sesid : UInt64,
  sz_filename : Bytes,
  cpg_database_size_max : UInt32,
  pdbid : Bytes,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(sz_filename)
  ignore(cpg_database_size_max)
  ignore(pdbid)
  ignore(grbit)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_create_instance2w(
  pinstance : Bytes,
  sz_instance_name : Bytes,
  sz_display_name : Bytes,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sz_instance_name)
  defer @Win32Runtime.keep_alive(sz_display_name)
  let st = jet_create_instance2w(
    pinstance,
    @Win32Runtime.wide_cstr_ptr(sz_instance_name),
    @Win32Runtime.wide_cstr_ptr(sz_display_name),
    grbit,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_create_instance2w(
  pinstance : Bytes,
  sz_instance_name : Bytes,
  sz_display_name : Bytes,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  ignore(pinstance)
  ignore(sz_instance_name)
  ignore(sz_display_name)
  ignore(grbit)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_create_table_w(
  sesid : UInt64,
  dbid : UInt32,
  sz_table_name : Bytes,
  l_pages : UInt32,
  l_density : UInt32,
  ptableid : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sz_table_name)
  let st = jet_create_table_w(
    sesid,
    dbid,
    @Win32Runtime.wide_cstr_ptr(sz_table_name),
    l_pages,
    l_density,
    ptableid,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_create_table_w(
  sesid : UInt64,
  dbid : UInt32,
  sz_table_name : Bytes,
  l_pages : UInt32,
  l_density : UInt32,
  ptableid : Bytes,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(dbid)
  ignore(sz_table_name)
  ignore(l_pages)
  ignore(l_density)
  ignore(ptableid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_delete(sesid : UInt64, tableid : UInt64) -> Result[Unit, Int32] {
  let st = jet_delete(sesid, tableid)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_delete(sesid : UInt64, tableid : UInt64) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(tableid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_detach_database2w(
  sesid : UInt64,
  sz_filename : Bytes,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sz_filename)
  let st = jet_detach_database2w(
    sesid,
    @Win32Runtime.wide_cstr_ptr(sz_filename),
    grbit,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_detach_database2w(
  sesid : UInt64,
  sz_filename : Bytes,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(sz_filename)
  ignore(grbit)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_end_session(
  sesid : UInt64,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  let st = jet_end_session(sesid, grbit)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_end_session(
  sesid : UInt64,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(grbit)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_get_table_column_info_w(
  sesid : UInt64,
  tableid : UInt64,
  sz_column_name : Bytes,
  pv_result : UInt64,
  cb_max : UInt32,
  info_level : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sz_column_name)
  let st = jet_get_table_column_info_w(
    sesid,
    tableid,
    @Win32Runtime.wide_cstr_ptr(sz_column_name),
    pv_result,
    cb_max,
    info_level,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_get_table_column_info_w(
  sesid : UInt64,
  tableid : UInt64,
  sz_column_name : Bytes,
  pv_result : UInt64,
  cb_max : UInt32,
  info_level : UInt32,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(tableid)
  ignore(sz_column_name)
  ignore(pv_result)
  ignore(cb_max)
  ignore(info_level)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_init(pinstance : UInt64) -> Result[Unit, Int32] {
  let st = jet_init(pinstance)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_init(pinstance : UInt64) -> Result[Unit, Int32] {
  ignore(pinstance)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_move(
  sesid : UInt64,
  tableid : UInt64,
  c_row : Int32,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  let st = jet_move(sesid, tableid, c_row, grbit)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_move(
  sesid : UInt64,
  tableid : UInt64,
  c_row : Int32,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(tableid)
  ignore(c_row)
  ignore(grbit)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_open_database_w(
  sesid : UInt64,
  sz_filename : Bytes,
  sz_connect : Bytes,
  pdbid : Bytes,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sz_filename)
  defer @Win32Runtime.keep_alive(sz_connect)
  let st = jet_open_database_w(
    sesid,
    @Win32Runtime.wide_cstr_ptr(sz_filename),
    @Win32Runtime.wide_cstr_ptr(sz_connect),
    pdbid,
    grbit,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_open_database_w(
  sesid : UInt64,
  sz_filename : Bytes,
  sz_connect : Bytes,
  pdbid : Bytes,
  grbit : UInt32,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(sz_filename)
  ignore(sz_connect)
  ignore(pdbid)
  ignore(grbit)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_open_table_w(
  sesid : UInt64,
  dbid : UInt32,
  sz_table_name : Bytes,
  pv_parameters : UInt64,
  cb_parameters : UInt32,
  grbit : UInt32,
  ptableid : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(sz_table_name)
  let st = jet_open_table_w(
    sesid,
    dbid,
    @Win32Runtime.wide_cstr_ptr(sz_table_name),
    pv_parameters,
    cb_parameters,
    grbit,
    ptableid,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_open_table_w(
  sesid : UInt64,
  dbid : UInt32,
  sz_table_name : Bytes,
  pv_parameters : UInt64,
  cb_parameters : UInt32,
  grbit : UInt32,
  ptableid : Bytes,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(dbid)
  ignore(sz_table_name)
  ignore(pv_parameters)
  ignore(cb_parameters)
  ignore(grbit)
  ignore(ptableid)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_prepare_update(
  sesid : UInt64,
  tableid : UInt64,
  prep : UInt32,
) -> Result[Unit, Int32] {
  let st = jet_prepare_update(sesid, tableid, prep)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_prepare_update(
  sesid : UInt64,
  tableid : UInt64,
  prep : UInt32,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(tableid)
  ignore(prep)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_retrieve_column(
  sesid : UInt64,
  tableid : UInt64,
  columnid : UInt32,
  pv_data : UInt64,
  cb_data : UInt32,
  pcb_actual : UInt64,
  grbit : UInt32,
  pretinfo : UInt64,
) -> Result[Unit, Int32] {
  let st = jet_retrieve_column(
    sesid, tableid, columnid, pv_data, cb_data, pcb_actual, grbit, pretinfo,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_retrieve_column(
  sesid : UInt64,
  tableid : UInt64,
  columnid : UInt32,
  pv_data : UInt64,
  cb_data : UInt32,
  pcb_actual : UInt64,
  grbit : UInt32,
  pretinfo : UInt64,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(tableid)
  ignore(columnid)
  ignore(pv_data)
  ignore(cb_data)
  ignore(pcb_actual)
  ignore(grbit)
  ignore(pretinfo)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_rollback(sesid : UInt64, grbit : UInt32) -> Result[Unit, Int32] {
  let st = jet_rollback(sesid, grbit)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_rollback(sesid : UInt64, grbit : UInt32) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(grbit)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_set_column(
  sesid : UInt64,
  tableid : UInt64,
  columnid : UInt32,
  pv_data : UInt64,
  cb_data : UInt32,
  grbit : UInt32,
  psetinfo : UInt64,
) -> Result[Unit, Int32] {
  let st = jet_set_column(
    sesid, tableid, columnid, pv_data, cb_data, grbit, psetinfo,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_set_column(
  sesid : UInt64,
  tableid : UInt64,
  columnid : UInt32,
  pv_data : UInt64,
  cb_data : UInt32,
  grbit : UInt32,
  psetinfo : UInt64,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(tableid)
  ignore(columnid)
  ignore(pv_data)
  ignore(cb_data)
  ignore(grbit)
  ignore(psetinfo)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_term(instance : UInt64) -> Result[Unit, Int32] {
  let st = jet_term(instance)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_term(instance : UInt64) -> Result[Unit, Int32] {
  ignore(instance)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_term2(instance : UInt64, grbit : UInt32) -> Result[Unit, Int32] {
  let st = jet_term2(instance, grbit)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_term2(instance : UInt64, grbit : UInt32) -> Result[Unit, Int32] {
  ignore(instance)
  ignore(grbit)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_jet_update(
  sesid : UInt64,
  tableid : UInt64,
  pv_bookmark : UInt64,
  cb_bookmark : UInt32,
  pcb_actual : UInt64,
) -> Result[Unit, Int32] {
  let st = jet_update(sesid, tableid, pv_bookmark, cb_bookmark, pcb_actual)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_jet_update(
  sesid : UInt64,
  tableid : UInt64,
  pv_bookmark : UInt64,
  cb_bookmark : UInt32,
  pcb_actual : UInt64,
) -> Result[Unit, Int32] {
  ignore(sesid)
  ignore(tableid)
  ignore(pv_bookmark)
  ignore(cb_bookmark)
  ignore(pcb_actual)
  Ok(())
}
