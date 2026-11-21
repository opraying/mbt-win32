///|
test "scan_ptr_type_refs_from_param_notes" {
  let mbt =
    #|// Generated
    #|/// sizeof(SECURITY_ATTRIBUTES)
    #|pub const SIZEOF_SECURITY_ATTRIBUTES : Int = 24
    #|// lp_event_attributes: *SECURITY_ATTRIBUTES (addr; 0=NULL)
    #|pub extern "C" fn create_event_a(lp_event_attributes : UInt64) -> UInt64 = "CreateEventA"
    #|// lp_buffer: *MEMORY_BASIC_INFORMATION (buffer)
    #|pub extern "C" fn virtual_query(lp_buffer : Bytes) -> UInt64 = "VirtualQuery"
    #|
  let refs = scan_ptr_type_refs(mbt)
  assert_eq(refs.length(), 2)
  inspect(refs[0], content="SECURITY_ATTRIBUTES")
  inspect(refs[1], content="MEMORY_BASIC_INFORMATION")
}

///|
test "infer_required_crates_namedpipe_to_synchapi" {
  let syn = empty_config()
  syn.framework = "Synchapi"
  syn.stub = "synchapi.generated"
  syn.struct_sizes.set("SECURITY_ATTRIBUTES", 24)
  syn.required_crates.push("Handleapi")
  let pipe = empty_config()
  pipe.framework = "Namedpipeapi"
  pipe.stub = "namedpipeapi.generated"
  pipe.struct_sizes.set("SECURITY_ATTRIBUTES", 24)
  let configs : Map[String, TranslationConfig] = Map([
    ("Synchapi", syn),
    ("Namedpipeapi", pipe),
  ])
  let mbt = "// lp_security_attributes: *SECURITY_ATTRIBUTES (addr; 0=NULL)\n"
  let deps = infer_required_crates("Namedpipeapi", configs, mbt)
  assert_eq(deps.length(), 1)
  inspect(deps[0], content="Synchapi")
  // Owner package referencing its own type → no self-dep.
  let self_deps = infer_required_crates("Synchapi", configs, mbt)
  assert_eq(self_deps.length(), 0)
}

///|
test "build_type_owners_seed_and_struct_sizes" {
  let mem = empty_config()
  mem.framework = "Memoryapi"
  mem.struct_sizes.set("MEMORY_BASIC_INFORMATION", 48)
  mem.struct_sizes.set("CUSTOM_LOCAL_STRUCT", 16)
  let configs : Map[String, TranslationConfig] = Map([("Memoryapi", mem)])
  let owners = build_type_owners(configs)
  inspect(owners.get("SECURITY_ATTRIBUTES").unwrap(), content="Synchapi")
  inspect(owners.get("MEMORY_BASIC_INFORMATION").unwrap(), content="Memoryapi")
  inspect(owners.get("CUSTOM_LOCAL_STRUCT").unwrap(), content="Memoryapi")
}
