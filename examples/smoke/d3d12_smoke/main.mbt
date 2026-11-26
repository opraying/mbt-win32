///|
/// Windows 11 Direct3D 12 lazy-loader smoke demo (`d3d12.dll`, zero static `d3d12.lib`):
/// - On all hosts: verifies D3D12 IIDs and x64 descriptor codecs.
/// - On Windows 11 MSVC:
///   - Loads `d3d12.dll` lazily and creates an `ID3D12Device` (default adapter,
///     or DXGI WARP fallback when headless has no hardware D3D12 adapter)
///   - Creates `ID3D12CommandQueue`, `ID3D12CommandAllocator`,
///     `ID3D12GraphicsCommandList`, `ID3D12DescriptorHeap`
///   - Serializes a root signature and creates `ID3D12RootSignature`
///   - Creates `UPLOAD` + `READBACK` committed buffer resources, writes
///     `"Wave22-D3D12-OK!"` to mapped upload memory, records `CopyBufferRegion`,
///     executes on command queue, waits on `ID3D12Fence` via Win32 event,
///     reads back readback buffer and asserts exact byte-for-byte equality
///   - Releases all COM objects & handles and asserts `live_com=0`.

///|
fn check_metadata() -> Unit {
  let _ = @Dxgi.iid_idxgi_adapter1()
  let _ = @Synchapi.INFINITE_WAIT
  if @D3d12.iid_id3d12_device().to_string() !=
    "189819f1-1db6-4b57-be54-1821339b85f7" {
    abort("ID3D12Device IID mismatch")
  }
  if @D3d12.iid_id3d12_graphics_command_list().to_string() !=
    "5b160d0f-ac1b-4185-8ba8-b3ae42a5a455" {
    abort("ID3D12GraphicsCommandList IID mismatch")
  }
  let desc = @D3d12.D3d12ResourceDesc::buffer(256UL)
  let bytes = desc.to_bytes()
  if bytes.length() != @D3d12.SIZEOF_D3D12_RESOURCE_DESC ||
    @D3d12.D3d12ResourceDesc::from_bytes(bytes) != desc {
    abort("D3d12ResourceDesc round-trip mismatch")
  }
}

///|
#cfg(platform="windows")
fn create_d3d12_device() -> (@D3d12.ID3D12Device, String) raise @Win32Runtime.Win32Failure {
  let hw = Some(
    @D3d12.create_device(min_feature_level=@D3d12.D3D_FEATURE_LEVEL_11_0),
  ) catch {
    _ => None
  }
  match hw {
    Some(dev) => (dev, "default")
    None => {
      // Headless / no HW adapter fallback: IDXGIFactory4::EnumWarpAdapter (slot 27).
      let fac1 = @Dxgi.create_factory1(@Dxgi.iid_idxgi_factory1())
      defer ignore(fac1.release())
      let iid_f4 = match
        @Win32Runtime.Guid::parse("1bc6ea02-ef36-464f-bf0c-21ca39e5168a") {
        Some(g) => g
        None => abort("invalid IDXGIFactory4 GUID")
      }
      let fac4 = fac1.query_interface(iid_f4)
      defer ignore(fac4.release())
      let adapter_iid = @Dxgi.iid_idxgi_adapter1().to_bytes()
      let out8 = FixedArray::make(8, b'\x00')
      let hr = fac4.call2(
        27,
        @Win32Runtime.bytes_ptr(adapter_iid),
        @Win32Runtime.fixed_bytes_ptr(out8),
      )
      @Win32Runtime.keep_alive(adapter_iid)
      @Win32Runtime.check_hresult(hr)
      let raw = @Win32Runtime.read_u64_le_fixed(out8, 0)
      @Win32Runtime.keep_alive_fixed(out8)
      let adapter = match @Win32Runtime.ComPtr::from_raw(raw) {
        Some(p) => p
        None => @Win32Runtime.raise_hresult(0x80004003U.reinterpret_as_int())
      }
      defer ignore(adapter.release())
      (@D3d12.create_device(adapter_raw=adapter.raw()), "warp")
    }
  }
}

///|
#cfg(platform="windows")
fn run_d3d12_smoke() -> Unit raise @Win32Runtime.Win32Failure {
  if !@D3d12.d3d12_available() {
    abort("d3d12.dll unavailable on Windows 11 host")
  }
  let (dev, adapter_mode) = create_d3d12_device()
  defer ignore(dev.release())
  dev.set_name("Wave22D3D12Device")
  let nodes = dev.get_node_count()
  let reason = dev.get_device_removed_reason()
  if nodes == 0U || reason != 0 {
    abort("D3D12 device state invalid: nodes=\{nodes} reason=\{reason}")
  }
  let (luid_lo, luid_hi) = dev.get_adapter_luid()
  let cbv_inc = dev.get_descriptor_handle_increment_size(
    @D3d12.D3D12_DESCRIPTOR_HEAP_TYPE_CBV_SRV_UAV,
  )
  if cbv_inc == 0U {
    abort("CBV/SRV/UAV descriptor increment size == 0")
  }

  let queue = dev.create_command_queue(@D3d12.D3d12CommandQueueDesc::direct())
  defer ignore(queue.release())
  let q_desc = queue.get_desc()
  if q_desc.list_type != @D3d12.D3D12_COMMAND_LIST_TYPE_DIRECT {
    abort("unexpected command queue list_type: \{q_desc.list_type}")
  }

  let alloc = dev.create_command_allocator(
    @D3d12.D3D12_COMMAND_LIST_TYPE_DIRECT,
  )
  defer ignore(alloc.release())
  let cmd = dev.create_command_list(
    0U,
    @D3d12.D3D12_COMMAND_LIST_TYPE_DIRECT,
    alloc,
  )
  defer ignore(cmd.release())
  if cmd.get_type() != @D3d12.D3D12_COMMAND_LIST_TYPE_DIRECT {
    abort("unexpected command list type")
  }

  let heap = dev.create_descriptor_heap(
    @D3d12.D3d12DescriptorHeapDesc::new(
      @D3d12.D3D12_DESCRIPTOR_HEAP_TYPE_CBV_SRV_UAV,
      4U,
      flags=@D3d12.D3D12_DESCRIPTOR_HEAP_FLAG_SHADER_VISIBLE,
    ),
  )
  defer ignore(heap.release())
  let h_desc = heap.get_desc()
  let cpu_start = heap.get_cpu_descriptor_handle_for_heap_start()
  let gpu_start = heap.get_gpu_descriptor_handle_for_heap_start()
  if h_desc.num_descriptors != 4U || cpu_start == 0UL || gpu_start == 0UL {
    abort(
      "descriptor heap mismatch: count=\{h_desc.num_descriptors} cpu=\{cpu_start} gpu=\{gpu_start}",
    )
  }

  let rs_blob = @D3d12.serialize_root_signature(
    @D3d12.D3d12RootSignatureDesc::empty(),
  )
  if rs_blob.length() == 0 {
    abort("D3D12SerializeRootSignature returned empty blob")
  }
  let root_sig = dev.create_root_signature(0U, rs_blob)
  defer ignore(root_sig.release())
  root_sig.set_name("Wave22EmptyRootSig")

  let upload = dev.create_committed_resource(
    @D3d12.D3d12HeapProperties::upload(),
    @D3d12.D3D12_HEAP_FLAG_NONE,
    @D3d12.D3d12ResourceDesc::buffer(256UL),
    @D3d12.D3D12_RESOURCE_STATE_GENERIC_READ,
  )
  defer ignore(upload.release())
  let readback = dev.create_committed_resource(
    @D3d12.D3d12HeapProperties::readback(),
    @D3d12.D3D12_HEAP_FLAG_NONE,
    @D3d12.D3d12ResourceDesc::buffer(256UL),
    @D3d12.D3D12_RESOURCE_STATE_COPY_DEST,
  )
  defer ignore(readback.release())
  if upload.get_desc().width != 256UL || upload.get_gpu_virtual_address() == 0UL {
    abort("upload buffer metadata/GPU VA invalid")
  }

  let payload = b"Wave22-D3D12-OK!"
  upload.write_bytes(payload)
  cmd.copy_buffer_region(
    readback,
    0UL,
    upload,
    0UL,
    payload.length().to_uint64(),
  )
  cmd.close()
  queue.execute_command_lists([cmd])

  let fence = dev.create_fence(0UL)
  defer ignore(fence.release())
  let ev = @Synchapi.create_auto_reset_event_owned(None)
  defer ignore(ev.close())
  queue.signal(fence, 1UL)
  fence.set_event_on_completion(1UL, ev.raw())
  let waited = @Synchapi.wait_one(ev, 5000U)
  match waited {
    @Synchapi.Signaled(_) => ()
    _ => abort("D3D12 fence wait did not signal: \{waited}")
  }
  if fence.get_completed_value() < 1UL {
    abort("D3D12 fence completed value did not advance")
  }

  let got = readback.read_bytes(payload.length())
  if got != payload {
    abort("D3D12 readback payload mismatch: \{got}")
  }

  // Exercise command allocator / list reset reuse cleanly.
  alloc.reset()
  cmd.reset(alloc)
  cmd.close()

  println(
    "d3d12_smoke ok: adapter=\{adapter_mode} luid=\{luid_lo}:\{luid_hi} nodes=\{nodes} cbv_inc=\{cbv_inc} rs_bytes=\{rs_blob.length()} copy=16B fence=\{fence.get_completed_value()}",
  )
}

///|
#cfg(platform="windows")
fn run() -> Unit {
  check_metadata()
  let base_com = @Win32Runtime.live_com_ptrs()
  let base_handles = @Win32Runtime.live_handles()
  run_d3d12_smoke() catch {
    e => abort("d3d12_smoke failed: \{e}")
  }
  let leaked_com = @Win32Runtime.live_com_ptrs() - base_com
  let leaked_handles = @Win32Runtime.live_handles() - base_handles
  if leaked_com != 0L || leaked_handles != 0L {
    abort("d3d12_smoke leak: com=+\{leaked_com} handles=+\{leaked_handles}")
  }
}

///|
#cfg(not(platform="windows"))
fn run() -> Unit {
  check_metadata()
  let avail = @D3d12.d3d12_available()
  if avail {
    abort("d3d12_available() unexpectedly true on non-Windows host")
  }
  println(
    "d3d12_smoke: run on Windows (MSVC + vcvars64); metadata & struct codecs ok (live_com=\{@Win32Runtime.live_com_ptrs()})",
  )
}

///|
fn main {
  run()
}
