///|
extern "C" fn win32_d3d12_mock_lifecycle_self_test_ffi() -> Int32 = "win32_d3d12_mock_lifecycle_self_test"

///|
test "D3d12 Wave 22 IIDs, struct codecs, availability, and mock COM ABI lifecycle" {
  let iids = [
    (
      "ID3D12Object",
      iid_id3d12_object(),
      "c4fec28f-7966-4e95-9f94-f431cb56c3b8",
    ),
    (
      "ID3D12DeviceChild",
      iid_id3d12_device_child(),
      "905db94b-a00c-4140-9df5-2b64ca9ea357",
    ),
    (
      "ID3D12Device",
      iid_id3d12_device(),
      "189819f1-1db6-4b57-be54-1821339b85f7",
    ),
    (
      "ID3D12CommandQueue",
      iid_id3d12_command_queue(),
      "0ec870a6-5d7e-4c22-8cfc-5baae07616ed",
    ),
    (
      "ID3D12CommandAllocator",
      iid_id3d12_command_allocator(),
      "6102dee4-af59-4b09-b999-b44d73f09b24",
    ),
    (
      "ID3D12CommandList",
      iid_id3d12_command_list(),
      "7116d91c-e7e4-47ce-b8c6-ec8168f437e5",
    ),
    (
      "ID3D12GraphicsCommandList",
      iid_id3d12_graphics_command_list(),
      "5b160d0f-ac1b-4185-8ba8-b3ae42a5a455",
    ),
    (
      "ID3D12Pageable",
      iid_id3d12_pageable(),
      "63ee58fb-1268-4835-86da-f008ce62f0d6",
    ),
    (
      "ID3D12Resource",
      iid_id3d12_resource(),
      "696442be-a72e-4059-bc79-5b5c98040fad",
    ),
    (
      "ID3D12DescriptorHeap",
      iid_id3d12_descriptor_heap(),
      "8efb471d-616c-4f49-90f7-127bb763fa51",
    ),
    ("ID3D12Fence", iid_id3d12_fence(), "0a753dcf-c4d8-4b91-adf6-be5a60d95a76"),
    (
      "ID3D12PipelineState",
      iid_id3d12_pipeline_state(),
      "765a30f3-f624-4c6f-a828-ace948622445",
    ),
    (
      "ID3D12RootSignature",
      iid_id3d12_root_signature(),
      "c54a6b66-72df-4ee8-8be5-a946a1429214",
    ),
    ("ID3D12Debug", iid_id3d12_debug(), "344488b7-6846-474b-b989-f027448245e0"),
    ("ID3DBlob", iid_id3d_blob(), "8ba5fb08-5195-40e2-ac58-0d989c3a0102"),
  ]
  for pair in iids {
    assert_eq(pair.1.to_string(), pair.2)
  }

  let qd = D3d12CommandQueueDesc::direct(
    priority=D3D12_COMMAND_QUEUE_PRIORITY_HIGH,
    flags=D3D12_COMMAND_QUEUE_FLAG_DISABLE_GPU_TIMEOUT,
    node_mask=3U,
  )
  let qd_b = qd.to_bytes()
  assert_eq(qd_b.length(), SIZEOF_D3D12_COMMAND_QUEUE_DESC)
  assert_eq(D3d12CommandQueueDesc::from_bytes(qd_b), qd)

  let hd = D3d12DescriptorHeapDesc::new(
    D3D12_DESCRIPTOR_HEAP_TYPE_CBV_SRV_UAV,
    8U,
    flags=D3D12_DESCRIPTOR_HEAP_FLAG_SHADER_VISIBLE,
  )
  let hd_b = hd.to_bytes()
  assert_eq(hd_b.length(), SIZEOF_D3D12_DESCRIPTOR_HEAP_DESC)
  assert_eq(D3d12DescriptorHeapDesc::from_bytes(hd_b), hd)

  let hp = D3d12HeapProperties::upload()
  let hp_b = hp.to_bytes()
  assert_eq(hp_b.length(), SIZEOF_D3D12_HEAP_PROPERTIES)
  assert_eq(D3d12HeapProperties::from_bytes(hp_b), hp)

  let rd = D3d12ResourceDesc::buffer(
    1024UL,
    flags=D3D12_RESOURCE_FLAG_ALLOW_UNORDERED_ACCESS,
  )
  let rd_b = rd.to_bytes()
  assert_eq(rd_b.length(), SIZEOF_D3D12_RESOURCE_DESC)
  assert_eq(@Win32Runtime.read_i32_le(rd_b, 0), D3D12_RESOURCE_DIMENSION_BUFFER)
  assert_eq(@Win32Runtime.read_u64_le(rd_b, 16), 1024UL)
  assert_eq(
    @Win32Runtime.read_u32_le(rd_b, 48),
    D3D12_RESOURCE_FLAG_ALLOW_UNORDERED_ACCESS,
  )
  assert_eq(D3d12ResourceDesc::from_bytes(rd_b), rd)

  let rsd = D3d12RootSignatureDesc::empty(
    flags=D3D12_ROOT_SIGNATURE_FLAG_ALLOW_INPUT_ASSEMBLER_INPUT_LAYOUT,
  )
  let rsd_b = rsd.to_bytes()
  assert_eq(rsd_b.length(), SIZEOF_D3D12_ROOT_SIGNATURE_DESC)
  assert_eq(
    @Win32Runtime.read_u32_le(rsd_b, 32),
    D3D12_ROOT_SIGNATURE_FLAG_ALLOW_INPUT_ASSEMBLER_INPUT_LAYOUT,
  )

  let vp = D3d12Viewport::new(1280.0, 720.0)
  assert_eq(vp.to_bytes().length(), 24)
  assert_eq(D3d12Rect::new(0, 0, 1280, 720).to_bytes().length(), 16)

  // Mock C COM ABI test covers hidden-RetVal struct returns and 0 leaks.
  assert_eq(win32_d3d12_mock_lifecycle_self_test_ffi(), 1)
}

///|
test "D3d12 hardening: short buffer arguments rejected without OOB access" {
  let e_invalidarg = 0x80070057U.reinterpret_as_int()
  let short4 = FixedArray::make(4, b'\x00')
  let short4_b = Bytes::make(4, b'\x00')
  assert_eq(win32_d3d12_device_get_adapter_luid_ffi(1UL, short4), e_invalidarg)
  assert_eq(win32_d3d12_command_queue_get_desc_ffi(1UL, short4), e_invalidarg)
  assert_eq(win32_d3d12_descriptor_heap_get_desc_ffi(1UL, short4), e_invalidarg)
  assert_eq(win32_d3d12_resource_get_desc_ffi(1UL, short4), e_invalidarg)
  assert_eq(
    win32_d3d12_device_create_committed_resource_ffi(
      1UL, short4_b, 0U, short4_b, 0U, 0UL, short4_b, short4,
    ),
    e_invalidarg,
  )
  assert_eq(win32_d3d12_blob_copy_bytes_ffi(1UL, short4, 64), e_invalidarg)
  assert_eq(win32_d3d12_blob_copy_bytes_ffi(1UL, short4, -1), e_invalidarg)
  // count * 8 > cmdlists_u64_buf.length() must safely no-op
  win32_d3d12_command_queue_execute_ffi(1UL, short4_b, 4U)
  win32_d3d12_memcpy_to_mapped_ffi(1UL, short4_b, 64)
  win32_d3d12_memcpy_from_mapped_ffi(1UL, short4, 64)
}
