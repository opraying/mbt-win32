///|
/// Lazy-loaded Direct3D 12 (`d3d12.dll`) bindings and typed COM wrappers.
/// Zero static `d3d12.lib` link flags required; resolves `D3D12CreateDevice`,
/// `D3D12GetDebugInterface`, and `D3D12SerializeRootSignature` on demand via
/// `LoadLibraryExW(..., LOAD_LIBRARY_SEARCH_SYSTEM32)`.

// ---------------------------------------------------------------------------
// Feature levels, command lists, heaps, resources, barriers, root signatures
// ---------------------------------------------------------------------------

///|
pub const D3D_FEATURE_LEVEL_11_0 : Int32 = 0xb000

///|
pub const D3D_FEATURE_LEVEL_11_1 : Int32 = 0xb100

///|
pub const D3D_FEATURE_LEVEL_12_0 : Int32 = 0xc000

///|
pub const D3D_FEATURE_LEVEL_12_1 : Int32 = 0xc100

///|
pub const D3D_FEATURE_LEVEL_12_2 : Int32 = 0xc200

///|
pub const D3D12_COMMAND_LIST_TYPE_DIRECT : Int32 = 0

///|
pub const D3D12_COMMAND_LIST_TYPE_BUNDLE : Int32 = 1

///|
pub const D3D12_COMMAND_LIST_TYPE_COMPUTE : Int32 = 2

///|
pub const D3D12_COMMAND_LIST_TYPE_COPY : Int32 = 3

///|
pub const D3D12_COMMAND_QUEUE_PRIORITY_NORMAL : Int32 = 0

///|
pub const D3D12_COMMAND_QUEUE_PRIORITY_HIGH : Int32 = 100

///|
pub const D3D12_COMMAND_QUEUE_FLAG_NONE : UInt32 = 0

///|
pub const D3D12_COMMAND_QUEUE_FLAG_DISABLE_GPU_TIMEOUT : UInt32 = 1

///|
pub const D3D12_DESCRIPTOR_HEAP_TYPE_CBV_SRV_UAV : Int32 = 0

///|
pub const D3D12_DESCRIPTOR_HEAP_TYPE_SAMPLER : Int32 = 1

///|
pub const D3D12_DESCRIPTOR_HEAP_TYPE_RTV : Int32 = 2

///|
pub const D3D12_DESCRIPTOR_HEAP_TYPE_DSV : Int32 = 3

///|
pub const D3D12_DESCRIPTOR_HEAP_FLAG_NONE : UInt32 = 0

///|
pub const D3D12_DESCRIPTOR_HEAP_FLAG_SHADER_VISIBLE : UInt32 = 1

///|
pub const D3D12_HEAP_TYPE_DEFAULT : Int32 = 1

///|
pub const D3D12_HEAP_TYPE_UPLOAD : Int32 = 2

///|
pub const D3D12_HEAP_TYPE_READBACK : Int32 = 3

///|
pub const D3D12_HEAP_TYPE_CUSTOM : Int32 = 4

///|
pub const D3D12_CPU_PAGE_PROPERTY_UNKNOWN : Int32 = 0

///|
pub const D3D12_MEMORY_POOL_UNKNOWN : Int32 = 0

///|
pub const D3D12_HEAP_FLAG_NONE : UInt32 = 0

///|
pub const D3D12_RESOURCE_DIMENSION_UNKNOWN : Int32 = 0

///|
pub const D3D12_RESOURCE_DIMENSION_BUFFER : Int32 = 1

///|
pub const D3D12_RESOURCE_DIMENSION_TEXTURE1D : Int32 = 2

///|
pub const D3D12_RESOURCE_DIMENSION_TEXTURE2D : Int32 = 3

///|
pub const D3D12_RESOURCE_DIMENSION_TEXTURE3D : Int32 = 4

///|
pub const D3D12_TEXTURE_LAYOUT_UNKNOWN : Int32 = 0

///|
pub const D3D12_TEXTURE_LAYOUT_ROW_MAJOR : Int32 = 1

///|
pub const D3D12_RESOURCE_FLAG_NONE : UInt32 = 0

///|
pub const D3D12_RESOURCE_FLAG_ALLOW_RENDER_TARGET : UInt32 = 0x1

///|
pub const D3D12_RESOURCE_FLAG_ALLOW_DEPTH_STENCIL : UInt32 = 0x2

///|
pub const D3D12_RESOURCE_FLAG_ALLOW_UNORDERED_ACCESS : UInt32 = 0x4

///|
pub const D3D12_RESOURCE_STATE_COMMON : UInt32 = 0

///|
pub const D3D12_RESOURCE_STATE_VERTEX_AND_CONSTANT_BUFFER : UInt32 = 0x1

///|
pub const D3D12_RESOURCE_STATE_INDEX_BUFFER : UInt32 = 0x2

///|
pub const D3D12_RESOURCE_STATE_RENDER_TARGET : UInt32 = 0x4

///|
pub const D3D12_RESOURCE_STATE_UNORDERED_ACCESS : UInt32 = 0x8

///|
pub const D3D12_RESOURCE_STATE_DEPTH_WRITE : UInt32 = 0x10

///|
pub const D3D12_RESOURCE_STATE_COPY_DEST : UInt32 = 0x400

///|
pub const D3D12_RESOURCE_STATE_COPY_SOURCE : UInt32 = 0x800

///|
pub const D3D12_RESOURCE_STATE_GENERIC_READ : UInt32 = 0x1 |
  0x2 |
  0x40 |
  0x80 |
  0x200 |
  0x800

///|
pub const D3D12_RESOURCE_STATE_PRESENT : UInt32 = 0

///|
pub const D3D12_FENCE_FLAG_NONE : UInt32 = 0

///|
pub const D3D12_FENCE_FLAG_SHARED : UInt32 = 1

///|
pub const D3D_ROOT_SIGNATURE_VERSION_1_0 : Int32 = 1

///|
pub const D3D_ROOT_SIGNATURE_VERSION_1_1 : Int32 = 2

///|
pub const D3D12_ROOT_SIGNATURE_FLAG_NONE : UInt32 = 0

///|
pub const D3D12_ROOT_SIGNATURE_FLAG_ALLOW_INPUT_ASSEMBLER_INPUT_LAYOUT : UInt32 = 0x1

///|
pub const D3D12_RESOURCE_BARRIER_FLAG_NONE : UInt32 = 0

///|
pub const D3D12_RESOURCE_BARRIER_ALL_SUBRESOURCES : UInt32 = 0xFFFFFFFF

///|
pub const D3D_PRIMITIVE_TOPOLOGY_TRIANGLELIST : Int32 = 4

///|
pub const SIZEOF_D3D12_COMMAND_QUEUE_DESC : Int32 = 16

///|
pub const SIZEOF_D3D12_DESCRIPTOR_HEAP_DESC : Int32 = 16

///|
pub const SIZEOF_D3D12_HEAP_PROPERTIES : Int32 = 20

///|
pub const SIZEOF_D3D12_RESOURCE_DESC : Int32 = 56

///|
pub const SIZEOF_D3D12_ROOT_SIGNATURE_DESC : Int32 = 40

// ---------------------------------------------------------------------------
// IIDs (verified against Windows 11 SDK d3d12.h / d3d12sdklayers.h / d3dcommon.h)
// ---------------------------------------------------------------------------

///|
fn parse_iid(s : String) -> @Win32Runtime.Guid {
  match @Win32Runtime.Guid::parse(s) {
    Some(g) => g
    None => abort("invalid D3D12 GUID literal: \{s}")
  }
}

///|
pub fn iid_id3d12_object() -> @Win32Runtime.Guid {
  parse_iid("c4fec28f-7966-4e95-9f94-f431cb56c3b8")
}

///|
pub fn iid_id3d12_device_child() -> @Win32Runtime.Guid {
  parse_iid("905db94b-a00c-4140-9df5-2b64ca9ea357")
}

///|
pub fn iid_id3d12_device() -> @Win32Runtime.Guid {
  parse_iid("189819f1-1db6-4b57-be54-1821339b85f7")
}

///|
pub fn iid_id3d12_command_queue() -> @Win32Runtime.Guid {
  parse_iid("0ec870a6-5d7e-4c22-8cfc-5baae07616ed")
}

///|
pub fn iid_id3d12_command_allocator() -> @Win32Runtime.Guid {
  parse_iid("6102dee4-af59-4b09-b999-b44d73f09b24")
}

///|
pub fn iid_id3d12_command_list() -> @Win32Runtime.Guid {
  parse_iid("7116d91c-e7e4-47ce-b8c6-ec8168f437e5")
}

///|
pub fn iid_id3d12_graphics_command_list() -> @Win32Runtime.Guid {
  parse_iid("5b160d0f-ac1b-4185-8ba8-b3ae42a5a455")
}

///|
pub fn iid_id3d12_pageable() -> @Win32Runtime.Guid {
  parse_iid("63ee58fb-1268-4835-86da-f008ce62f0d6")
}

///|
pub fn iid_id3d12_resource() -> @Win32Runtime.Guid {
  parse_iid("696442be-a72e-4059-bc79-5b5c98040fad")
}

///|
pub fn iid_id3d12_descriptor_heap() -> @Win32Runtime.Guid {
  parse_iid("8efb471d-616c-4f49-90f7-127bb763fa51")
}

///|
pub fn iid_id3d12_fence() -> @Win32Runtime.Guid {
  parse_iid("0a753dcf-c4d8-4b91-adf6-be5a60d95a76")
}

///|
pub fn iid_id3d12_pipeline_state() -> @Win32Runtime.Guid {
  parse_iid("765a30f3-f624-4c6f-a828-ace948622445")
}

///|
pub fn iid_id3d12_root_signature() -> @Win32Runtime.Guid {
  parse_iid("c54a6b66-72df-4ee8-8be5-a946a1429214")
}

///|
pub fn iid_id3d12_debug() -> @Win32Runtime.Guid {
  parse_iid("344488b7-6846-474b-b989-f027448245e0")
}

///|
pub fn iid_id3d_blob() -> @Win32Runtime.Guid {
  parse_iid("8ba5fb08-5195-40e2-ac58-0d989c3a0102")
}

// ---------------------------------------------------------------------------
// Value structs (x64 binary codecs)
// ---------------------------------------------------------------------------

///|
#derive(Eq, Debug)
pub(all) struct D3d12CommandQueueDesc {
  list_type : Int32
  priority : Int32
  flags : UInt32
  node_mask : UInt32
}

///|
pub extend D3d12CommandQueueDesc with Eq::{equal, not_equal}

///|
pub extend D3d12CommandQueueDesc with @debug.Debug::{to_repr}

///|
pub fn D3d12CommandQueueDesc::direct(
  priority~ : Int32 = D3D12_COMMAND_QUEUE_PRIORITY_NORMAL,
  flags~ : UInt32 = D3D12_COMMAND_QUEUE_FLAG_NONE,
  node_mask~ : UInt32 = 0U,
) -> D3d12CommandQueueDesc {
  { list_type: D3D12_COMMAND_LIST_TYPE_DIRECT, priority, flags, node_mask, }
}

///|
pub fn D3d12CommandQueueDesc::to_bytes(self : D3d12CommandQueueDesc) -> Bytes {
  let buf = FixedArray::make(SIZEOF_D3D12_COMMAND_QUEUE_DESC, b'\x00')
  @Win32Runtime.write_i32_le(buf, 0, self.list_type)
  @Win32Runtime.write_i32_le(buf, 4, self.priority)
  @Win32Runtime.write_u32_le(buf, 8, self.flags)
  @Win32Runtime.write_u32_le(buf, 12, self.node_mask)
  Bytes::from_array(buf)
}

///|
pub fn D3d12CommandQueueDesc::from_bytes(
  buf : Bytes,
  off~ : Int32 = 0,
) -> D3d12CommandQueueDesc {
  {
    list_type: @Win32Runtime.read_i32_le(buf, off),
    priority: @Win32Runtime.read_i32_le(buf, off + 4),
    flags: @Win32Runtime.read_u32_le(buf, off + 8),
    node_mask: @Win32Runtime.read_u32_le(buf, off + 12),
  }
}

///|
#derive(Eq, Debug)
pub(all) struct D3d12DescriptorHeapDesc {
  heap_type : Int32
  num_descriptors : UInt32
  flags : UInt32
  node_mask : UInt32
}

///|
pub extend D3d12DescriptorHeapDesc with Eq::{equal, not_equal}

///|
pub extend D3d12DescriptorHeapDesc with @debug.Debug::{to_repr}

///|
pub fn D3d12DescriptorHeapDesc::new(
  heap_type : Int32,
  num_descriptors : UInt32,
  flags~ : UInt32 = D3D12_DESCRIPTOR_HEAP_FLAG_NONE,
  node_mask~ : UInt32 = 0U,
) -> D3d12DescriptorHeapDesc {
  { heap_type, num_descriptors, flags, node_mask, }
}

///|
pub fn D3d12DescriptorHeapDesc::to_bytes(
  self : D3d12DescriptorHeapDesc,
) -> Bytes {
  let buf = FixedArray::make(SIZEOF_D3D12_DESCRIPTOR_HEAP_DESC, b'\x00')
  @Win32Runtime.write_i32_le(buf, 0, self.heap_type)
  @Win32Runtime.write_u32_le(buf, 4, self.num_descriptors)
  @Win32Runtime.write_u32_le(buf, 8, self.flags)
  @Win32Runtime.write_u32_le(buf, 12, self.node_mask)
  Bytes::from_array(buf)
}

///|
pub fn D3d12DescriptorHeapDesc::from_bytes(
  buf : Bytes,
  off~ : Int32 = 0,
) -> D3d12DescriptorHeapDesc {
  {
    heap_type: @Win32Runtime.read_i32_le(buf, off),
    num_descriptors: @Win32Runtime.read_u32_le(buf, off + 4),
    flags: @Win32Runtime.read_u32_le(buf, off + 8),
    node_mask: @Win32Runtime.read_u32_le(buf, off + 12),
  }
}

///|
#derive(Eq, Debug)
pub(all) struct D3d12HeapProperties {
  heap_type : Int32
  cpu_page_property : Int32
  memory_pool_preference : Int32
  creation_node_mask : UInt32
  visible_node_mask : UInt32
}

///|
pub extend D3d12HeapProperties with Eq::{equal, not_equal}

///|
pub extend D3d12HeapProperties with @debug.Debug::{to_repr}

///|
pub fn D3d12HeapProperties::default_heap() -> D3d12HeapProperties {
  {
    heap_type: D3D12_HEAP_TYPE_DEFAULT,
    cpu_page_property: D3D12_CPU_PAGE_PROPERTY_UNKNOWN,
    memory_pool_preference: D3D12_MEMORY_POOL_UNKNOWN,
    creation_node_mask: 1U,
    visible_node_mask: 1U,
  }
}

///|
pub fn D3d12HeapProperties::upload() -> D3d12HeapProperties {
  {
    heap_type: D3D12_HEAP_TYPE_UPLOAD,
    cpu_page_property: D3D12_CPU_PAGE_PROPERTY_UNKNOWN,
    memory_pool_preference: D3D12_MEMORY_POOL_UNKNOWN,
    creation_node_mask: 1U,
    visible_node_mask: 1U,
  }
}

///|
pub fn D3d12HeapProperties::readback() -> D3d12HeapProperties {
  {
    heap_type: D3D12_HEAP_TYPE_READBACK,
    cpu_page_property: D3D12_CPU_PAGE_PROPERTY_UNKNOWN,
    memory_pool_preference: D3D12_MEMORY_POOL_UNKNOWN,
    creation_node_mask: 1U,
    visible_node_mask: 1U,
  }
}

///|
pub fn D3d12HeapProperties::to_bytes(self : D3d12HeapProperties) -> Bytes {
  let buf = FixedArray::make(SIZEOF_D3D12_HEAP_PROPERTIES, b'\x00')
  @Win32Runtime.write_i32_le(buf, 0, self.heap_type)
  @Win32Runtime.write_i32_le(buf, 4, self.cpu_page_property)
  @Win32Runtime.write_i32_le(buf, 8, self.memory_pool_preference)
  @Win32Runtime.write_u32_le(buf, 12, self.creation_node_mask)
  @Win32Runtime.write_u32_le(buf, 16, self.visible_node_mask)
  Bytes::from_array(buf)
}

///|
pub fn D3d12HeapProperties::from_bytes(
  buf : Bytes,
  off~ : Int32 = 0,
) -> D3d12HeapProperties {
  {
    heap_type: @Win32Runtime.read_i32_le(buf, off),
    cpu_page_property: @Win32Runtime.read_i32_le(buf, off + 4),
    memory_pool_preference: @Win32Runtime.read_i32_le(buf, off + 8),
    creation_node_mask: @Win32Runtime.read_u32_le(buf, off + 12),
    visible_node_mask: @Win32Runtime.read_u32_le(buf, off + 16),
  }
}

///|
#derive(Eq, Debug)
pub(all) struct D3d12ResourceDesc {
  dimension : Int32
  alignment : UInt64
  width : UInt64
  height : UInt32
  depth_or_array_size : UInt16
  mip_levels : UInt16
  format : UInt32
  sample_count : UInt32
  sample_quality : UInt32
  layout : Int32
  flags : UInt32
}

///|
pub extend D3d12ResourceDesc with Eq::{equal, not_equal}

///|
pub extend D3d12ResourceDesc with @debug.Debug::{to_repr}

///|
pub fn D3d12ResourceDesc::buffer(
  width : UInt64,
  flags~ : UInt32 = D3D12_RESOURCE_FLAG_NONE,
  alignment~ : UInt64 = 0UL,
) -> D3d12ResourceDesc {
  {
    dimension: D3D12_RESOURCE_DIMENSION_BUFFER,
    alignment,
    width,
    height: 1U,
    depth_or_array_size: (1 : UInt16),
    mip_levels: (1 : UInt16),
    format: 0U, // DXGI_FORMAT_UNKNOWN
    sample_count: 1U,
    sample_quality: 0U,
    layout: D3D12_TEXTURE_LAYOUT_ROW_MAJOR,
    flags,
  }
}

///|
pub fn D3d12ResourceDesc::to_bytes(self : D3d12ResourceDesc) -> Bytes {
  let buf = FixedArray::make(SIZEOF_D3D12_RESOURCE_DESC, b'\x00')
  @Win32Runtime.write_i32_le(buf, 0, self.dimension)
  @Win32Runtime.write_u64_le(buf, 8, self.alignment)
  @Win32Runtime.write_u64_le(buf, 16, self.width)
  @Win32Runtime.write_u32_le(buf, 24, self.height)
  @Win32Runtime.write_u16_le(buf, 28, self.depth_or_array_size)
  @Win32Runtime.write_u16_le(buf, 30, self.mip_levels)
  @Win32Runtime.write_u32_le(buf, 32, self.format)
  @Win32Runtime.write_u32_le(buf, 36, self.sample_count)
  @Win32Runtime.write_u32_le(buf, 40, self.sample_quality)
  @Win32Runtime.write_i32_le(buf, 44, self.layout)
  @Win32Runtime.write_u32_le(buf, 48, self.flags)
  Bytes::from_array(buf)
}

///|
pub fn D3d12ResourceDesc::from_bytes(
  buf : Bytes,
  off~ : Int32 = 0,
) -> D3d12ResourceDesc {
  {
    dimension: @Win32Runtime.read_i32_le(buf, off),
    alignment: @Win32Runtime.read_u64_le(buf, off + 8),
    width: @Win32Runtime.read_u64_le(buf, off + 16),
    height: @Win32Runtime.read_u32_le(buf, off + 24),
    depth_or_array_size: @Win32Runtime.read_u16_le(buf, off + 28),
    mip_levels: @Win32Runtime.read_u16_le(buf, off + 30),
    format: @Win32Runtime.read_u32_le(buf, off + 32),
    sample_count: @Win32Runtime.read_u32_le(buf, off + 36),
    sample_quality: @Win32Runtime.read_u32_le(buf, off + 40),
    layout: @Win32Runtime.read_i32_le(buf, off + 44),
    flags: @Win32Runtime.read_u32_le(buf, off + 48),
  }
}

///|
#derive(Eq, Debug)
pub(all) struct D3d12RootSignatureDesc {
  num_parameters : UInt32
  parameters_ptr : UInt64
  num_static_samplers : UInt32
  static_samplers_ptr : UInt64
  flags : UInt32
}

///|
pub extend D3d12RootSignatureDesc with Eq::{equal, not_equal}

///|
pub extend D3d12RootSignatureDesc with @debug.Debug::{to_repr}

///|
pub fn D3d12RootSignatureDesc::empty(
  flags~ : UInt32 = D3D12_ROOT_SIGNATURE_FLAG_NONE,
) -> D3d12RootSignatureDesc {
  {
    num_parameters: 0U,
    parameters_ptr: 0UL,
    num_static_samplers: 0U,
    static_samplers_ptr: 0UL,
    flags,
  }
}

///|
pub fn D3d12RootSignatureDesc::to_bytes(self : D3d12RootSignatureDesc) -> Bytes {
  let buf = FixedArray::make(SIZEOF_D3D12_ROOT_SIGNATURE_DESC, b'\x00')
  @Win32Runtime.write_u32_le(buf, 0, self.num_parameters)
  @Win32Runtime.write_u64_le(buf, 8, self.parameters_ptr)
  @Win32Runtime.write_u32_le(buf, 16, self.num_static_samplers)
  @Win32Runtime.write_u64_le(buf, 24, self.static_samplers_ptr)
  @Win32Runtime.write_u32_le(buf, 32, self.flags)
  Bytes::from_array(buf)
}

///|
#derive(Eq, Debug)
pub(all) struct D3d12Viewport {
  top_left_x : Float
  top_left_y : Float
  width : Float
  height : Float
  min_depth : Float
  max_depth : Float
}

///|
pub extend D3d12Viewport with Eq::{equal, not_equal}

///|
pub extend D3d12Viewport with @debug.Debug::{to_repr}

///|
pub fn D3d12Viewport::new(
  width : Float,
  height : Float,
  top_left_x~ : Float = 0.0,
  top_left_y~ : Float = 0.0,
  min_depth~ : Float = 0.0,
  max_depth~ : Float = 1.0,
) -> D3d12Viewport {
  { top_left_x, top_left_y, width, height, min_depth, max_depth, }
}

///|
pub fn D3d12Viewport::to_bytes(self : D3d12Viewport) -> Bytes {
  let buf = FixedArray::make(24, b'\x00')
  @Win32Runtime.write_f32_le(buf, 0, self.top_left_x)
  @Win32Runtime.write_f32_le(buf, 4, self.top_left_y)
  @Win32Runtime.write_f32_le(buf, 8, self.width)
  @Win32Runtime.write_f32_le(buf, 12, self.height)
  @Win32Runtime.write_f32_le(buf, 16, self.min_depth)
  @Win32Runtime.write_f32_le(buf, 20, self.max_depth)
  Bytes::from_array(buf)
}

///|
#derive(Eq, Debug)
pub(all) struct D3d12Rect {
  left : Int32
  top : Int32
  right : Int32
  bottom : Int32
}

///|
pub extend D3d12Rect with Eq::{equal, not_equal}

///|
pub extend D3d12Rect with @debug.Debug::{to_repr}

///|
pub fn D3d12Rect::new(
  left : Int32,
  top : Int32,
  right : Int32,
  bottom : Int32,
) -> D3d12Rect {
  { left, top, right, bottom, }
}

///|
pub fn D3d12Rect::to_bytes(self : D3d12Rect) -> Bytes {
  let buf = FixedArray::make(16, b'\x00')
  @Win32Runtime.write_i32_le(buf, 0, self.left)
  @Win32Runtime.write_i32_le(buf, 4, self.top)
  @Win32Runtime.write_i32_le(buf, 8, self.right)
  @Win32Runtime.write_i32_le(buf, 12, self.bottom)
  Bytes::from_array(buf)
}

// ---------------------------------------------------------------------------
// FFI declarations
// ---------------------------------------------------------------------------

///|
extern "C" fn win32_d3d12_available_ffi() -> Int32 = "win32_d3d12_available"

///|
#borrow(iid16, out_ptr8)
extern "C" fn win32_d3d12_create_device_ffi(
  adapter_raw : UInt64,
  min_feature_level : Int32,
  iid16 : Bytes,
  out_ptr8 : FixedArray[Byte],
) -> Int32 = "win32_d3d12_create_device"

///|
#borrow(iid16, out_ptr8)
extern "C" fn win32_d3d12_get_debug_interface_ffi(
  iid16 : Bytes,
  out_ptr8 : FixedArray[Byte],
) -> Int32 = "win32_d3d12_get_debug_interface"

///|
#borrow(desc_40b, out_blob8, out_err_blob8)
extern "C" fn win32_d3d12_serialize_root_signature_ffi(
  desc_40b : Bytes,
  version : Int32,
  out_blob8 : FixedArray[Byte],
  out_err_blob8 : FixedArray[Byte],
) -> Int32 = "win32_d3d12_serialize_root_signature"

///|
extern "C" fn win32_d3d12_device_get_node_count_ffi(dev_raw : UInt64) -> UInt32 = "win32_d3d12_device_get_node_count"

///|
extern "C" fn win32_d3d12_device_get_desc_increment_ffi(
  dev_raw : UInt64,
  heap_type : Int32,
) -> UInt32 = "win32_d3d12_device_get_desc_increment"

///|
#borrow(out_8b)
extern "C" fn win32_d3d12_device_get_adapter_luid_ffi(
  dev_raw : UInt64,
  out_8b : FixedArray[Byte],
) -> Int32 = "win32_d3d12_device_get_adapter_luid"

///|
#borrow(heap_props_20b, res_desc_56b, iid16, out_ptr8)
extern "C" fn win32_d3d12_device_create_committed_resource_ffi(
  dev_raw : UInt64,
  heap_props_20b : Bytes,
  heap_flags : UInt32,
  res_desc_56b : Bytes,
  initial_state : UInt32,
  clear_value_ptr : UInt64,
  iid16 : Bytes,
  out_ptr8 : FixedArray[Byte],
) -> Int32 = "win32_d3d12_device_create_committed_resource"

///|
extern "C" fn win32_d3d12_debug_enable_ffi(dbg_raw : UInt64) -> Unit = "win32_d3d12_debug_enable"

///|
#borrow(out_16b)
extern "C" fn win32_d3d12_command_queue_get_desc_ffi(
  queue_raw : UInt64,
  out_16b : FixedArray[Byte],
) -> Int32 = "win32_d3d12_command_queue_get_desc"

///|
#borrow(cmdlists_u64_buf)
extern "C" fn win32_d3d12_command_queue_execute_ffi(
  queue_raw : UInt64,
  cmdlists_u64_buf : Bytes,
  count : UInt32,
) -> Unit = "win32_d3d12_command_queue_execute"

///|
extern "C" fn win32_d3d12_cmdlist_get_type_ffi(cmd_raw : UInt64) -> Int32 = "win32_d3d12_cmdlist_get_type"

///|
extern "C" fn win32_d3d12_cmdlist_copy_buffer_region_ffi(
  cmd_raw : UInt64,
  dst_raw : UInt64,
  dst_off : UInt64,
  src_raw : UInt64,
  src_off : UInt64,
  num_bytes : UInt64,
) -> Unit = "win32_d3d12_cmdlist_copy_buffer_region"

///|
extern "C" fn win32_d3d12_cmdlist_resource_barrier_transition_ffi(
  cmd_raw : UInt64,
  res_raw : UInt64,
  subresource : UInt32,
  state_before : UInt32,
  state_after : UInt32,
  flags : UInt32,
) -> Unit = "win32_d3d12_cmdlist_resource_barrier_transition"

///|
extern "C" fn win32_d3d12_cmdlist_clear_rtv_ffi(
  cmd_raw : UInt64,
  rtv_cpu_ptr : UInt64,
  r : Float,
  g : Float,
  b : Float,
  a : Float,
) -> Unit = "win32_d3d12_cmdlist_clear_rtv"

///|
#borrow(out_16b)
extern "C" fn win32_d3d12_descriptor_heap_get_desc_ffi(
  heap_raw : UInt64,
  out_16b : FixedArray[Byte],
) -> Int32 = "win32_d3d12_descriptor_heap_get_desc"

///|
extern "C" fn win32_d3d12_descriptor_heap_get_cpu_start_ffi(
  heap_raw : UInt64,
) -> UInt64 = "win32_d3d12_descriptor_heap_get_cpu_start"

///|
extern "C" fn win32_d3d12_descriptor_heap_get_gpu_start_ffi(
  heap_raw : UInt64,
) -> UInt64 = "win32_d3d12_descriptor_heap_get_gpu_start"

///|
#borrow(out_56b)
extern "C" fn win32_d3d12_resource_get_desc_ffi(
  res_raw : UInt64,
  out_56b : FixedArray[Byte],
) -> Int32 = "win32_d3d12_resource_get_desc"

///|
extern "C" fn win32_d3d12_resource_get_gpu_va_ffi(res_raw : UInt64) -> UInt64 = "win32_d3d12_resource_get_gpu_va"

///|
extern "C" fn win32_d3d12_fence_get_completed_value_ffi(
  fence_raw : UInt64,
) -> UInt64 = "win32_d3d12_fence_get_completed_value"

///|
extern "C" fn win32_d3d12_blob_get_pointer_ffi(blob_raw : UInt64) -> UInt64 = "win32_d3d12_blob_get_pointer"

///|
extern "C" fn win32_d3d12_blob_get_size_ffi(blob_raw : UInt64) -> UInt64 = "win32_d3d12_blob_get_size"

///|
#borrow(out_buf)
extern "C" fn win32_d3d12_blob_copy_bytes_ffi(
  blob_raw : UInt64,
  out_buf : FixedArray[Byte],
  cap : Int32,
) -> Int32 = "win32_d3d12_blob_copy_bytes"

///|
#borrow(src)
extern "C" fn win32_d3d12_memcpy_to_mapped_ffi(
  mapped_ptr : UInt64,
  src : Bytes,
  len : Int32,
) -> Unit = "win32_d3d12_memcpy_to_mapped"

///|
#borrow(dst)
extern "C" fn win32_d3d12_memcpy_from_mapped_ffi(
  mapped_ptr : UInt64,
  dst : FixedArray[Byte],
  len : Int32,
) -> Unit = "win32_d3d12_memcpy_from_mapped"

// ---------------------------------------------------------------------------
// Helpers for decoding COM out-pointer slots
// ---------------------------------------------------------------------------

///|
fn adopt_com_out(
  out8 : FixedArray[Byte],
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let raw = @Win32Runtime.read_u64_le_fixed(out8, 0)
  @Win32Runtime.keep_alive_fixed(out8)
  match @Win32Runtime.ComPtr::from_raw(raw) {
    Some(p) => p
    None => @Win32Runtime.raise_hresult(0x80004003U.reinterpret_as_int())
  }
}

///|
fn u64_out_buf() -> FixedArray[Byte] {
  FixedArray::make(8, b'\x00')
}

///|
fn fixed_ptr(buf : FixedArray[Byte]) -> UInt64 {
  @Win32Runtime.fixed_bytes_ptr(buf)
}

// ---------------------------------------------------------------------------
// COM interface wrappers
// ---------------------------------------------------------------------------

///|
pub struct ID3DBlob {
  com : @Win32Runtime.ComPtr
}

///|
pub fn ID3DBlob::from_com_ptr(com : @Win32Runtime.ComPtr) -> ID3DBlob {
  { com, }
}

///|
pub fn ID3DBlob::from_raw(raw : UInt64) -> ID3DBlob? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn ID3DBlob::raw_ptr(self : ID3DBlob) -> UInt64 {
  self.com.raw()
}

///|
pub fn ID3DBlob::add_ref(self : ID3DBlob) -> UInt32 {
  self.com.call0(1).reinterpret_as_uint()
}

///|
pub fn ID3DBlob::release(self : ID3DBlob) -> UInt32 {
  self.com.release()
}

///|
pub fn ID3DBlob::iid() -> @Win32Runtime.Guid {
  iid_id3d_blob()
}

///|
pub fn ID3DBlob::query(
  ptr : @Win32Runtime.ComPtr,
) -> ID3DBlob raise @Win32Runtime.Win32Failure {
  { com: ptr.query_interface(iid_id3d_blob()), }
}

///|
pub fn[T : @Win32Runtime.ComInterface] ID3DBlob::cast(
  self : ID3DBlob,
) -> T raise @Win32Runtime.Win32Failure {
  self.com.query_as()
}

///|
pub impl @Win32Runtime.AsComPtr for ID3DBlob with fn as_com_ptr(self) {
  self.com
}

///|
pub extend ID3DBlob with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for ID3DBlob with fn com_iid(_) {
  iid_id3d_blob()
}

///|
pub impl @Win32Runtime.ComInterface for ID3DBlob with fn com_from_ptr(ptr) {
  { com: ptr, }
}

///|
pub extend ID3DBlob with @Win32Runtime.ComInterface::{com_iid, com_from_ptr}

///|
pub fn ID3DBlob::buffer_pointer(self : ID3DBlob) -> UInt64 {
  let ptr = win32_d3d12_blob_get_pointer_ffi(self.com.raw())
  @Win32Runtime.keep_alive_com(self.com)
  ptr
}

///|
pub fn ID3DBlob::buffer_size(self : ID3DBlob) -> UInt64 {
  let sz = win32_d3d12_blob_get_size_ffi(self.com.raw())
  @Win32Runtime.keep_alive_com(self.com)
  sz
}

///|
pub fn ID3DBlob::to_bytes(
  self : ID3DBlob,
) -> Bytes raise @Win32Runtime.Win32Failure {
  let sz64 = self.buffer_size()
  if sz64 == 0UL {
    return Bytes::make(0, b'\x00')
  }
  let sz = sz64.to_int()
  let out = FixedArray::make(sz, b'\x00')
  let copied = win32_d3d12_blob_copy_bytes_ffi(self.com.raw(), out, sz)
  @Win32Runtime.keep_alive_com(self.com)
  if copied < 0 {
    @Win32Runtime.raise_hresult(copied)
  }
  let res = Bytes::from_array(out)
  @Win32Runtime.keep_alive_fixed(out)
  res
}

///|
pub struct ID3D12Debug {
  com : @Win32Runtime.ComPtr
}

///|
pub fn ID3D12Debug::from_com_ptr(com : @Win32Runtime.ComPtr) -> ID3D12Debug {
  { com, }
}

///|
pub fn ID3D12Debug::from_raw(raw : UInt64) -> ID3D12Debug? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn ID3D12Debug::raw_ptr(self : ID3D12Debug) -> UInt64 {
  self.com.raw()
}

///|
pub fn ID3D12Debug::add_ref(self : ID3D12Debug) -> UInt32 {
  self.com.call0(1).reinterpret_as_uint()
}

///|
pub fn ID3D12Debug::release(self : ID3D12Debug) -> UInt32 {
  self.com.release()
}

///|
pub fn ID3D12Debug::iid() -> @Win32Runtime.Guid {
  iid_id3d12_debug()
}

///|
pub fn ID3D12Debug::query(
  ptr : @Win32Runtime.ComPtr,
) -> ID3D12Debug raise @Win32Runtime.Win32Failure {
  { com: ptr.query_interface(iid_id3d12_debug()), }
}

///|
pub fn[T : @Win32Runtime.ComInterface] ID3D12Debug::cast(
  self : ID3D12Debug,
) -> T raise @Win32Runtime.Win32Failure {
  self.com.query_as()
}

///|
pub impl @Win32Runtime.AsComPtr for ID3D12Debug with fn as_com_ptr(self) {
  self.com
}

///|
pub extend ID3D12Debug with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for ID3D12Debug with fn com_iid(_) {
  iid_id3d12_debug()
}

///|
pub impl @Win32Runtime.ComInterface for ID3D12Debug with fn com_from_ptr(ptr) {
  { com: ptr, }
}

///|
pub extend ID3D12Debug with @Win32Runtime.ComInterface::{com_iid, com_from_ptr}

///|
pub fn ID3D12Debug::enable_debug_layer(self : ID3D12Debug) -> Unit {
  win32_d3d12_debug_enable_ffi(self.com.raw())
  @Win32Runtime.keep_alive_com(self.com)
}

///|
pub struct ID3D12RootSignature {
  com : @Win32Runtime.ComPtr
}

///|
pub fn ID3D12RootSignature::from_com_ptr(
  com : @Win32Runtime.ComPtr,
) -> ID3D12RootSignature {
  { com, }
}

///|
pub fn ID3D12RootSignature::from_raw(raw : UInt64) -> ID3D12RootSignature? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn ID3D12RootSignature::raw_ptr(self : ID3D12RootSignature) -> UInt64 {
  self.com.raw()
}

///|
pub fn ID3D12RootSignature::add_ref(self : ID3D12RootSignature) -> UInt32 {
  self.com.call0(1).reinterpret_as_uint()
}

///|
pub fn ID3D12RootSignature::release(self : ID3D12RootSignature) -> UInt32 {
  self.com.release()
}

///|
pub fn ID3D12RootSignature::iid() -> @Win32Runtime.Guid {
  iid_id3d12_root_signature()
}

///|
pub fn ID3D12RootSignature::query(
  ptr : @Win32Runtime.ComPtr,
) -> ID3D12RootSignature raise @Win32Runtime.Win32Failure {
  { com: ptr.query_interface(iid_id3d12_root_signature()), }
}

///|
pub fn[T : @Win32Runtime.ComInterface] ID3D12RootSignature::cast(
  self : ID3D12RootSignature,
) -> T raise @Win32Runtime.Win32Failure {
  self.com.query_as()
}

///|
pub impl @Win32Runtime.AsComPtr for ID3D12RootSignature with fn as_com_ptr(self) {
  self.com
}

///|
pub extend ID3D12RootSignature with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for ID3D12RootSignature with fn com_iid(_) {
  iid_id3d12_root_signature()
}

///|
pub impl @Win32Runtime.ComInterface for ID3D12RootSignature with fn com_from_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub extend ID3D12RootSignature with @Win32Runtime.ComInterface::{
  com_iid,
  com_from_ptr,
}

///|
pub fn ID3D12RootSignature::set_name(
  self : ID3D12RootSignature,
  name : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let wide = @Win32Runtime.to_wide_cstr(name)
  let hr = self.com.call1(6, @Win32Runtime.bytes_ptr(wide))
  @Win32Runtime.keep_alive(wide)
  @Win32Runtime.check_hresult(hr)
}

///|
pub struct ID3D12PipelineState {
  com : @Win32Runtime.ComPtr
}

///|
pub fn ID3D12PipelineState::from_com_ptr(
  com : @Win32Runtime.ComPtr,
) -> ID3D12PipelineState {
  { com, }
}

///|
pub fn ID3D12PipelineState::from_raw(raw : UInt64) -> ID3D12PipelineState? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn ID3D12PipelineState::raw_ptr(self : ID3D12PipelineState) -> UInt64 {
  self.com.raw()
}

///|
pub fn ID3D12PipelineState::add_ref(self : ID3D12PipelineState) -> UInt32 {
  self.com.call0(1).reinterpret_as_uint()
}

///|
pub fn ID3D12PipelineState::release(self : ID3D12PipelineState) -> UInt32 {
  self.com.release()
}

///|
pub fn ID3D12PipelineState::iid() -> @Win32Runtime.Guid {
  iid_id3d12_pipeline_state()
}

///|
pub fn ID3D12PipelineState::query(
  ptr : @Win32Runtime.ComPtr,
) -> ID3D12PipelineState raise @Win32Runtime.Win32Failure {
  { com: ptr.query_interface(iid_id3d12_pipeline_state()), }
}

///|
pub fn[T : @Win32Runtime.ComInterface] ID3D12PipelineState::cast(
  self : ID3D12PipelineState,
) -> T raise @Win32Runtime.Win32Failure {
  self.com.query_as()
}

///|
pub impl @Win32Runtime.AsComPtr for ID3D12PipelineState with fn as_com_ptr(self) {
  self.com
}

///|
pub extend ID3D12PipelineState with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for ID3D12PipelineState with fn com_iid(_) {
  iid_id3d12_pipeline_state()
}

///|
pub impl @Win32Runtime.ComInterface for ID3D12PipelineState with fn com_from_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub extend ID3D12PipelineState with @Win32Runtime.ComInterface::{
  com_iid,
  com_from_ptr,
}

///|
pub fn ID3D12PipelineState::set_name(
  self : ID3D12PipelineState,
  name : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let wide = @Win32Runtime.to_wide_cstr(name)
  let hr = self.com.call1(6, @Win32Runtime.bytes_ptr(wide))
  @Win32Runtime.keep_alive(wide)
  @Win32Runtime.check_hresult(hr)
}

///|
pub fn ID3D12PipelineState::get_cached_blob(
  self : ID3D12PipelineState,
) -> ID3DBlob raise @Win32Runtime.Win32Failure {
  let out = u64_out_buf()
  let hr = self.com.call1(8, fixed_ptr(out))
  @Win32Runtime.check_hresult(hr)
  ID3DBlob::from_com_ptr(adopt_com_out(out))
}

///|
pub struct ID3D12Fence {
  com : @Win32Runtime.ComPtr
}

///|
pub fn ID3D12Fence::from_com_ptr(com : @Win32Runtime.ComPtr) -> ID3D12Fence {
  { com, }
}

///|
pub fn ID3D12Fence::from_raw(raw : UInt64) -> ID3D12Fence? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn ID3D12Fence::raw_ptr(self : ID3D12Fence) -> UInt64 {
  self.com.raw()
}

///|
pub fn ID3D12Fence::add_ref(self : ID3D12Fence) -> UInt32 {
  self.com.call0(1).reinterpret_as_uint()
}

///|
pub fn ID3D12Fence::release(self : ID3D12Fence) -> UInt32 {
  self.com.release()
}

///|
pub fn ID3D12Fence::iid() -> @Win32Runtime.Guid {
  iid_id3d12_fence()
}

///|
pub fn ID3D12Fence::query(
  ptr : @Win32Runtime.ComPtr,
) -> ID3D12Fence raise @Win32Runtime.Win32Failure {
  { com: ptr.query_interface(iid_id3d12_fence()), }
}

///|
pub fn[T : @Win32Runtime.ComInterface] ID3D12Fence::cast(
  self : ID3D12Fence,
) -> T raise @Win32Runtime.Win32Failure {
  self.com.query_as()
}

///|
pub impl @Win32Runtime.AsComPtr for ID3D12Fence with fn as_com_ptr(self) {
  self.com
}

///|
pub extend ID3D12Fence with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for ID3D12Fence with fn com_iid(_) {
  iid_id3d12_fence()
}

///|
pub impl @Win32Runtime.ComInterface for ID3D12Fence with fn com_from_ptr(ptr) {
  { com: ptr, }
}

///|
pub extend ID3D12Fence with @Win32Runtime.ComInterface::{com_iid, com_from_ptr}

///|
pub fn ID3D12Fence::set_name(
  self : ID3D12Fence,
  name : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let wide = @Win32Runtime.to_wide_cstr(name)
  let hr = self.com.call1(6, @Win32Runtime.bytes_ptr(wide))
  @Win32Runtime.keep_alive(wide)
  @Win32Runtime.check_hresult(hr)
}

///|
pub fn ID3D12Fence::get_completed_value(self : ID3D12Fence) -> UInt64 {
  let v = win32_d3d12_fence_get_completed_value_ffi(self.com.raw())
  @Win32Runtime.keep_alive_com(self.com)
  v
}

///|
pub fn ID3D12Fence::set_event_on_completion(
  self : ID3D12Fence,
  value : UInt64,
  event_handle : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(self.com.call2(9, value, event_handle))
}

///|
pub fn ID3D12Fence::signal(
  self : ID3D12Fence,
  value : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(self.com.call1(10, value))
}

///|
pub struct ID3D12DescriptorHeap {
  com : @Win32Runtime.ComPtr
}

///|
pub fn ID3D12DescriptorHeap::from_com_ptr(
  com : @Win32Runtime.ComPtr,
) -> ID3D12DescriptorHeap {
  { com, }
}

///|
pub fn ID3D12DescriptorHeap::from_raw(raw : UInt64) -> ID3D12DescriptorHeap? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn ID3D12DescriptorHeap::raw_ptr(self : ID3D12DescriptorHeap) -> UInt64 {
  self.com.raw()
}

///|
pub fn ID3D12DescriptorHeap::add_ref(self : ID3D12DescriptorHeap) -> UInt32 {
  self.com.call0(1).reinterpret_as_uint()
}

///|
pub fn ID3D12DescriptorHeap::release(self : ID3D12DescriptorHeap) -> UInt32 {
  self.com.release()
}

///|
pub fn ID3D12DescriptorHeap::iid() -> @Win32Runtime.Guid {
  iid_id3d12_descriptor_heap()
}

///|
pub fn ID3D12DescriptorHeap::query(
  ptr : @Win32Runtime.ComPtr,
) -> ID3D12DescriptorHeap raise @Win32Runtime.Win32Failure {
  { com: ptr.query_interface(iid_id3d12_descriptor_heap()), }
}

///|
pub fn[T : @Win32Runtime.ComInterface] ID3D12DescriptorHeap::cast(
  self : ID3D12DescriptorHeap,
) -> T raise @Win32Runtime.Win32Failure {
  self.com.query_as()
}

///|
pub impl @Win32Runtime.AsComPtr for ID3D12DescriptorHeap with fn as_com_ptr(
  self,
) {
  self.com
}

///|
pub extend ID3D12DescriptorHeap with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for ID3D12DescriptorHeap with fn com_iid(_) {
  iid_id3d12_descriptor_heap()
}

///|
pub impl @Win32Runtime.ComInterface for ID3D12DescriptorHeap with fn com_from_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub extend ID3D12DescriptorHeap with @Win32Runtime.ComInterface::{
  com_iid,
  com_from_ptr,
}

///|
pub fn ID3D12DescriptorHeap::get_desc(
  self : ID3D12DescriptorHeap,
) -> D3d12DescriptorHeapDesc raise @Win32Runtime.Win32Failure {
  let buf = FixedArray::make(SIZEOF_D3D12_DESCRIPTOR_HEAP_DESC, b'\x00')
  let hr = win32_d3d12_descriptor_heap_get_desc_ffi(self.com.raw(), buf)
  @Win32Runtime.keep_alive_com(self.com)
  @Win32Runtime.check_hresult(hr)
  let bytes = Bytes::from_array(buf)
  @Win32Runtime.keep_alive_fixed(buf)
  D3d12DescriptorHeapDesc::from_bytes(bytes)
}

///|
pub fn ID3D12DescriptorHeap::get_cpu_descriptor_handle_for_heap_start(
  self : ID3D12DescriptorHeap,
) -> UInt64 {
  let h = win32_d3d12_descriptor_heap_get_cpu_start_ffi(self.com.raw())
  @Win32Runtime.keep_alive_com(self.com)
  h
}

///|
pub fn ID3D12DescriptorHeap::get_gpu_descriptor_handle_for_heap_start(
  self : ID3D12DescriptorHeap,
) -> UInt64 {
  let h = win32_d3d12_descriptor_heap_get_gpu_start_ffi(self.com.raw())
  @Win32Runtime.keep_alive_com(self.com)
  h
}

///|
pub struct ID3D12Resource {
  com : @Win32Runtime.ComPtr
}

///|
pub fn ID3D12Resource::from_com_ptr(
  com : @Win32Runtime.ComPtr,
) -> ID3D12Resource {
  { com, }
}

///|
pub fn ID3D12Resource::from_raw(raw : UInt64) -> ID3D12Resource? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn ID3D12Resource::raw_ptr(self : ID3D12Resource) -> UInt64 {
  self.com.raw()
}

///|
pub fn ID3D12Resource::add_ref(self : ID3D12Resource) -> UInt32 {
  self.com.call0(1).reinterpret_as_uint()
}

///|
pub fn ID3D12Resource::release(self : ID3D12Resource) -> UInt32 {
  self.com.release()
}

///|
pub fn ID3D12Resource::iid() -> @Win32Runtime.Guid {
  iid_id3d12_resource()
}

///|
pub fn ID3D12Resource::query(
  ptr : @Win32Runtime.ComPtr,
) -> ID3D12Resource raise @Win32Runtime.Win32Failure {
  { com: ptr.query_interface(iid_id3d12_resource()), }
}

///|
pub fn[T : @Win32Runtime.ComInterface] ID3D12Resource::cast(
  self : ID3D12Resource,
) -> T raise @Win32Runtime.Win32Failure {
  self.com.query_as()
}

///|
pub impl @Win32Runtime.AsComPtr for ID3D12Resource with fn as_com_ptr(self) {
  self.com
}

///|
pub extend ID3D12Resource with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for ID3D12Resource with fn com_iid(_) {
  iid_id3d12_resource()
}

///|
pub impl @Win32Runtime.ComInterface for ID3D12Resource with fn com_from_ptr(ptr) {
  { com: ptr, }
}

///|
pub extend ID3D12Resource with @Win32Runtime.ComInterface::{
  com_iid,
  com_from_ptr,
}

///|
pub fn ID3D12Resource::set_name(
  self : ID3D12Resource,
  name : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let wide = @Win32Runtime.to_wide_cstr(name)
  let hr = self.com.call1(6, @Win32Runtime.bytes_ptr(wide))
  @Win32Runtime.keep_alive(wide)
  @Win32Runtime.check_hresult(hr)
}

///|
pub fn ID3D12Resource::map(
  self : ID3D12Resource,
  subresource~ : UInt32 = 0U,
  read_begin~ : UInt64 = 0UL,
  read_end~ : UInt64 = 0UL,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  let range = FixedArray::make(16, b'\x00')
  @Win32Runtime.write_u64_le(range, 0, read_begin)
  @Win32Runtime.write_u64_le(range, 8, read_end)
  let out = u64_out_buf()
  let hr = self.com.call3(
    8,
    subresource.to_uint64(),
    fixed_ptr(range),
    fixed_ptr(out),
  )
  @Win32Runtime.keep_alive_fixed(range)
  @Win32Runtime.check_hresult(hr)
  let ptr = @Win32Runtime.read_u64_le_fixed(out, 0)
  @Win32Runtime.keep_alive_fixed(out)
  ptr
}

///|
pub fn ID3D12Resource::unmap(
  self : ID3D12Resource,
  subresource~ : UInt32 = 0U,
  written_begin~ : UInt64 = 0UL,
  written_end~ : UInt64 = 0UL,
) -> Unit {
  if written_begin == 0UL && written_end == 0UL {
    ignore(self.com.call2(9, subresource.to_uint64(), 0UL))
    return
  }
  let range = FixedArray::make(16, b'\x00')
  @Win32Runtime.write_u64_le(range, 0, written_begin)
  @Win32Runtime.write_u64_le(range, 8, written_end)
  ignore(self.com.call2(9, subresource.to_uint64(), fixed_ptr(range)))
  @Win32Runtime.keep_alive_fixed(range)
}

///|
pub fn ID3D12Resource::write_bytes(
  self : ID3D12Resource,
  data : Bytes,
  subresource~ : UInt32 = 0U,
) -> Unit raise @Win32Runtime.Win32Failure {
  let ptr = self.map(subresource~)
  win32_d3d12_memcpy_to_mapped_ffi(ptr, data, data.length())
  self.unmap(
    subresource~,
    written_begin=0UL,
    written_end=data.length().to_uint64(),
  )
}

///|
pub fn ID3D12Resource::read_bytes(
  self : ID3D12Resource,
  len : Int32,
  subresource~ : UInt32 = 0U,
) -> Bytes raise @Win32Runtime.Win32Failure {
  if len <= 0 {
    return Bytes::make(0, b'\x00')
  }
  let ptr = self.map(subresource~, read_begin=0UL, read_end=len.to_uint64())
  let dst = FixedArray::make(len, b'\x00')
  win32_d3d12_memcpy_from_mapped_ffi(ptr, dst, len)
  self.unmap(subresource~)
  let out = Bytes::from_array(dst)
  @Win32Runtime.keep_alive_fixed(dst)
  out
}

///|
pub fn ID3D12Resource::get_desc(
  self : ID3D12Resource,
) -> D3d12ResourceDesc raise @Win32Runtime.Win32Failure {
  let buf = FixedArray::make(SIZEOF_D3D12_RESOURCE_DESC, b'\x00')
  let hr = win32_d3d12_resource_get_desc_ffi(self.com.raw(), buf)
  @Win32Runtime.keep_alive_com(self.com)
  @Win32Runtime.check_hresult(hr)
  let bytes = Bytes::from_array(buf)
  @Win32Runtime.keep_alive_fixed(buf)
  D3d12ResourceDesc::from_bytes(bytes)
}

///|
pub fn ID3D12Resource::get_gpu_virtual_address(self : ID3D12Resource) -> UInt64 {
  let va = win32_d3d12_resource_get_gpu_va_ffi(self.com.raw())
  @Win32Runtime.keep_alive_com(self.com)
  va
}

///|
pub struct ID3D12CommandAllocator {
  com : @Win32Runtime.ComPtr
}

///|
pub fn ID3D12CommandAllocator::from_com_ptr(
  com : @Win32Runtime.ComPtr,
) -> ID3D12CommandAllocator {
  { com, }
}

///|
pub fn ID3D12CommandAllocator::from_raw(
  raw : UInt64,
) -> ID3D12CommandAllocator? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn ID3D12CommandAllocator::raw_ptr(self : ID3D12CommandAllocator) -> UInt64 {
  self.com.raw()
}

///|
pub fn ID3D12CommandAllocator::add_ref(self : ID3D12CommandAllocator) -> UInt32 {
  self.com.call0(1).reinterpret_as_uint()
}

///|
pub fn ID3D12CommandAllocator::release(self : ID3D12CommandAllocator) -> UInt32 {
  self.com.release()
}

///|
pub fn ID3D12CommandAllocator::iid() -> @Win32Runtime.Guid {
  iid_id3d12_command_allocator()
}

///|
pub fn ID3D12CommandAllocator::query(
  ptr : @Win32Runtime.ComPtr,
) -> ID3D12CommandAllocator raise @Win32Runtime.Win32Failure {
  { com: ptr.query_interface(iid_id3d12_command_allocator()), }
}

///|
pub fn[T : @Win32Runtime.ComInterface] ID3D12CommandAllocator::cast(
  self : ID3D12CommandAllocator,
) -> T raise @Win32Runtime.Win32Failure {
  self.com.query_as()
}

///|
pub impl @Win32Runtime.AsComPtr for ID3D12CommandAllocator with fn as_com_ptr(
  self,
) {
  self.com
}

///|
pub extend ID3D12CommandAllocator with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for ID3D12CommandAllocator with fn com_iid(
  _,
) {
  iid_id3d12_command_allocator()
}

///|
pub impl @Win32Runtime.ComInterface for ID3D12CommandAllocator with fn com_from_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub extend ID3D12CommandAllocator with @Win32Runtime.ComInterface::{
  com_iid,
  com_from_ptr,
}

///|
pub fn ID3D12CommandAllocator::reset(
  self : ID3D12CommandAllocator,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(self.com.call0(8))
}

///|
pub struct ID3D12GraphicsCommandList {
  com : @Win32Runtime.ComPtr
}

///|
pub fn ID3D12GraphicsCommandList::from_com_ptr(
  com : @Win32Runtime.ComPtr,
) -> ID3D12GraphicsCommandList {
  { com, }
}

///|
pub fn ID3D12GraphicsCommandList::from_raw(
  raw : UInt64,
) -> ID3D12GraphicsCommandList? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn ID3D12GraphicsCommandList::raw_ptr(
  self : ID3D12GraphicsCommandList,
) -> UInt64 {
  self.com.raw()
}

///|
pub fn ID3D12GraphicsCommandList::add_ref(
  self : ID3D12GraphicsCommandList,
) -> UInt32 {
  self.com.call0(1).reinterpret_as_uint()
}

///|
pub fn ID3D12GraphicsCommandList::release(
  self : ID3D12GraphicsCommandList,
) -> UInt32 {
  self.com.release()
}

///|
pub fn ID3D12GraphicsCommandList::iid() -> @Win32Runtime.Guid {
  iid_id3d12_graphics_command_list()
}

///|
pub fn ID3D12GraphicsCommandList::query(
  ptr : @Win32Runtime.ComPtr,
) -> ID3D12GraphicsCommandList raise @Win32Runtime.Win32Failure {
  { com: ptr.query_interface(iid_id3d12_graphics_command_list()), }
}

///|
pub fn[T : @Win32Runtime.ComInterface] ID3D12GraphicsCommandList::cast(
  self : ID3D12GraphicsCommandList,
) -> T raise @Win32Runtime.Win32Failure {
  self.com.query_as()
}

///|
pub impl @Win32Runtime.AsComPtr for ID3D12GraphicsCommandList with fn as_com_ptr(
  self,
) {
  self.com
}

///|
pub extend ID3D12GraphicsCommandList with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for ID3D12GraphicsCommandList with fn com_iid(
  _,
) {
  iid_id3d12_graphics_command_list()
}

///|
pub impl @Win32Runtime.ComInterface for ID3D12GraphicsCommandList with fn com_from_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub extend ID3D12GraphicsCommandList with @Win32Runtime.ComInterface::{
  com_iid,
  com_from_ptr,
}

///|
pub fn ID3D12GraphicsCommandList::get_type(
  self : ID3D12GraphicsCommandList,
) -> Int32 {
  let ty = win32_d3d12_cmdlist_get_type_ffi(self.com.raw())
  @Win32Runtime.keep_alive_com(self.com)
  ty
}

///|
pub fn ID3D12GraphicsCommandList::close(
  self : ID3D12GraphicsCommandList,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(self.com.call0(9))
}

///|
pub fn ID3D12GraphicsCommandList::reset(
  self : ID3D12GraphicsCommandList,
  allocator : ID3D12CommandAllocator,
  initial_state~ : ID3D12PipelineState? = None,
) -> Unit raise @Win32Runtime.Win32Failure {
  let pso_raw = match initial_state {
    Some(p) => p.raw_ptr()
    None => 0UL
  }
  let hr = self.com.call2(10, allocator.raw_ptr(), pso_raw)
  @Win32Runtime.keep_alive_com(allocator.as_com_ptr())
  match initial_state {
    Some(p) => @Win32Runtime.keep_alive_com(p.as_com_ptr())
    None => ()
  }
  @Win32Runtime.check_hresult(hr)
}

///|
pub fn ID3D12GraphicsCommandList::set_pipeline_state(
  self : ID3D12GraphicsCommandList,
  pso : ID3D12PipelineState,
) -> Unit {
  ignore(self.com.call1(25, pso.raw_ptr()))
  @Win32Runtime.keep_alive_com(pso.as_com_ptr())
}

///|
pub fn ID3D12GraphicsCommandList::set_graphics_root_signature(
  self : ID3D12GraphicsCommandList,
  root_sig : ID3D12RootSignature,
) -> Unit {
  ignore(self.com.call1(30, root_sig.raw_ptr()))
  @Win32Runtime.keep_alive_com(root_sig.as_com_ptr())
}

///|
pub fn ID3D12GraphicsCommandList::set_compute_root_signature(
  self : ID3D12GraphicsCommandList,
  root_sig : ID3D12RootSignature,
) -> Unit {
  ignore(self.com.call1(29, root_sig.raw_ptr()))
  @Win32Runtime.keep_alive_com(root_sig.as_com_ptr())
}

///|
pub fn ID3D12GraphicsCommandList::copy_buffer_region(
  self : ID3D12GraphicsCommandList,
  dst : ID3D12Resource,
  dst_offset : UInt64,
  src : ID3D12Resource,
  src_offset : UInt64,
  num_bytes : UInt64,
) -> Unit {
  win32_d3d12_cmdlist_copy_buffer_region_ffi(
    self.com.raw(),
    dst.raw_ptr(),
    dst_offset,
    src.raw_ptr(),
    src_offset,
    num_bytes,
  )
  @Win32Runtime.keep_alive_com(self.com)
  @Win32Runtime.keep_alive_com(dst.as_com_ptr())
  @Win32Runtime.keep_alive_com(src.as_com_ptr())
}

///|
pub fn ID3D12GraphicsCommandList::resource_barrier_transition(
  self : ID3D12GraphicsCommandList,
  resource : ID3D12Resource,
  state_before : UInt32,
  state_after : UInt32,
  subresource~ : UInt32 = D3D12_RESOURCE_BARRIER_ALL_SUBRESOURCES,
  flags~ : UInt32 = D3D12_RESOURCE_BARRIER_FLAG_NONE,
) -> Unit {
  win32_d3d12_cmdlist_resource_barrier_transition_ffi(
    self.com.raw(),
    resource.raw_ptr(),
    subresource,
    state_before,
    state_after,
    flags,
  )
  @Win32Runtime.keep_alive_com(self.com)
  @Win32Runtime.keep_alive_com(resource.as_com_ptr())
}

///|
pub fn ID3D12GraphicsCommandList::clear_render_target_view(
  self : ID3D12GraphicsCommandList,
  rtv_cpu_handle : UInt64,
  r : Float,
  g : Float,
  b : Float,
  a : Float,
) -> Unit {
  win32_d3d12_cmdlist_clear_rtv_ffi(self.com.raw(), rtv_cpu_handle, r, g, b, a)
  @Win32Runtime.keep_alive_com(self.com)
}

///|
pub fn ID3D12GraphicsCommandList::dispatch(
  self : ID3D12GraphicsCommandList,
  group_count_x : UInt32,
  group_count_y : UInt32,
  group_count_z : UInt32,
) -> Unit {
  ignore(
    self.com.call3(
      14,
      group_count_x.to_uint64(),
      group_count_y.to_uint64(),
      group_count_z.to_uint64(),
    ),
  )
}

///|
pub fn ID3D12GraphicsCommandList::draw_instanced(
  self : ID3D12GraphicsCommandList,
  vertex_count_per_instance : UInt32,
  instance_count : UInt32,
  start_vertex_location : UInt32,
  start_instance_location : UInt32,
) -> Unit {
  ignore(
    self.com.call4(
      12,
      vertex_count_per_instance.to_uint64(),
      instance_count.to_uint64(),
      start_vertex_location.to_uint64(),
      start_instance_location.to_uint64(),
    ),
  )
}

///|
pub struct ID3D12CommandQueue {
  com : @Win32Runtime.ComPtr
}

///|
pub fn ID3D12CommandQueue::from_com_ptr(
  com : @Win32Runtime.ComPtr,
) -> ID3D12CommandQueue {
  { com, }
}

///|
pub fn ID3D12CommandQueue::from_raw(raw : UInt64) -> ID3D12CommandQueue? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn ID3D12CommandQueue::raw_ptr(self : ID3D12CommandQueue) -> UInt64 {
  self.com.raw()
}

///|
pub fn ID3D12CommandQueue::add_ref(self : ID3D12CommandQueue) -> UInt32 {
  self.com.call0(1).reinterpret_as_uint()
}

///|
pub fn ID3D12CommandQueue::release(self : ID3D12CommandQueue) -> UInt32 {
  self.com.release()
}

///|
pub fn ID3D12CommandQueue::iid() -> @Win32Runtime.Guid {
  iid_id3d12_command_queue()
}

///|
pub fn ID3D12CommandQueue::query(
  ptr : @Win32Runtime.ComPtr,
) -> ID3D12CommandQueue raise @Win32Runtime.Win32Failure {
  { com: ptr.query_interface(iid_id3d12_command_queue()), }
}

///|
pub fn[T : @Win32Runtime.ComInterface] ID3D12CommandQueue::cast(
  self : ID3D12CommandQueue,
) -> T raise @Win32Runtime.Win32Failure {
  self.com.query_as()
}

///|
pub impl @Win32Runtime.AsComPtr for ID3D12CommandQueue with fn as_com_ptr(self) {
  self.com
}

///|
pub extend ID3D12CommandQueue with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for ID3D12CommandQueue with fn com_iid(_) {
  iid_id3d12_command_queue()
}

///|
pub impl @Win32Runtime.ComInterface for ID3D12CommandQueue with fn com_from_ptr(
  ptr,
) {
  { com: ptr, }
}

///|
pub extend ID3D12CommandQueue with @Win32Runtime.ComInterface::{
  com_iid,
  com_from_ptr,
}

///|
pub fn ID3D12CommandQueue::execute_command_lists(
  self : ID3D12CommandQueue,
  lists : ArrayView[ID3D12GraphicsCommandList],
) -> Unit {
  if lists.length() == 0 {
    return
  }
  let buf = FixedArray::make(lists.length() * 8, b'\x00')
  for i in 0..<lists.length() {
    @Win32Runtime.write_u64_le(buf, i * 8, lists[i].raw_ptr())
  }
  let bytes = Bytes::from_array(buf)
  win32_d3d12_command_queue_execute_ffi(
    self.com.raw(),
    bytes,
    lists.length().reinterpret_as_uint(),
  )
  @Win32Runtime.keep_alive(bytes)
  @Win32Runtime.keep_alive_com(self.com)
  for list in lists {
    @Win32Runtime.keep_alive_com(list.as_com_ptr())
  }
}

///|
pub fn ID3D12CommandQueue::signal(
  self : ID3D12CommandQueue,
  fence : ID3D12Fence,
  value : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = self.com.call2(14, fence.raw_ptr(), value)
  @Win32Runtime.keep_alive_com(fence.as_com_ptr())
  @Win32Runtime.check_hresult(hr)
}

///|
pub fn ID3D12CommandQueue::wait(
  self : ID3D12CommandQueue,
  fence : ID3D12Fence,
  value : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = self.com.call2(15, fence.raw_ptr(), value)
  @Win32Runtime.keep_alive_com(fence.as_com_ptr())
  @Win32Runtime.check_hresult(hr)
}

///|
pub fn ID3D12CommandQueue::get_desc(
  self : ID3D12CommandQueue,
) -> D3d12CommandQueueDesc raise @Win32Runtime.Win32Failure {
  let buf = FixedArray::make(SIZEOF_D3D12_COMMAND_QUEUE_DESC, b'\x00')
  let hr = win32_d3d12_command_queue_get_desc_ffi(self.com.raw(), buf)
  @Win32Runtime.keep_alive_com(self.com)
  @Win32Runtime.check_hresult(hr)
  let bytes = Bytes::from_array(buf)
  @Win32Runtime.keep_alive_fixed(buf)
  D3d12CommandQueueDesc::from_bytes(bytes)
}

///|
pub struct ID3D12Device {
  com : @Win32Runtime.ComPtr
}

///|
pub fn ID3D12Device::from_com_ptr(com : @Win32Runtime.ComPtr) -> ID3D12Device {
  { com, }
}

///|
pub fn ID3D12Device::from_raw(raw : UInt64) -> ID3D12Device? {
  @Win32Runtime.ComPtr::from_raw(raw).map(c => { com: c, })
}

///|
pub fn ID3D12Device::raw_ptr(self : ID3D12Device) -> UInt64 {
  self.com.raw()
}

///|
pub fn ID3D12Device::add_ref(self : ID3D12Device) -> UInt32 {
  self.com.call0(1).reinterpret_as_uint()
}

///|
pub fn ID3D12Device::release(self : ID3D12Device) -> UInt32 {
  self.com.release()
}

///|
pub fn ID3D12Device::iid() -> @Win32Runtime.Guid {
  iid_id3d12_device()
}

///|
pub fn ID3D12Device::query(
  ptr : @Win32Runtime.ComPtr,
) -> ID3D12Device raise @Win32Runtime.Win32Failure {
  { com: ptr.query_interface(iid_id3d12_device()), }
}

///|
pub fn[T : @Win32Runtime.ComInterface] ID3D12Device::cast(
  self : ID3D12Device,
) -> T raise @Win32Runtime.Win32Failure {
  self.com.query_as()
}

///|
pub impl @Win32Runtime.AsComPtr for ID3D12Device with fn as_com_ptr(self) {
  self.com
}

///|
pub extend ID3D12Device with @Win32Runtime.AsComPtr::{as_com_ptr}

///|
pub impl @Win32Runtime.ComInterface for ID3D12Device with fn com_iid(_) {
  iid_id3d12_device()
}

///|
pub impl @Win32Runtime.ComInterface for ID3D12Device with fn com_from_ptr(ptr) {
  { com: ptr, }
}

///|
pub extend ID3D12Device with @Win32Runtime.ComInterface::{com_iid, com_from_ptr}

///|
pub fn ID3D12Device::set_name(
  self : ID3D12Device,
  name : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let wide = @Win32Runtime.to_wide_cstr(name)
  let hr = self.com.call1(6, @Win32Runtime.bytes_ptr(wide))
  @Win32Runtime.keep_alive(wide)
  @Win32Runtime.check_hresult(hr)
}

///|
pub fn ID3D12Device::get_node_count(self : ID3D12Device) -> UInt32 {
  let n = win32_d3d12_device_get_node_count_ffi(self.com.raw())
  @Win32Runtime.keep_alive_com(self.com)
  n
}

///|
pub fn ID3D12Device::create_command_queue(
  self : ID3D12Device,
  desc : D3d12CommandQueueDesc,
) -> ID3D12CommandQueue raise @Win32Runtime.Win32Failure {
  let desc_bytes = desc.to_bytes()
  let iid_bytes = iid_id3d12_command_queue().to_bytes()
  let out = u64_out_buf()
  let hr = self.com.call3(
    8,
    @Win32Runtime.bytes_ptr(desc_bytes),
    @Win32Runtime.bytes_ptr(iid_bytes),
    fixed_ptr(out),
  )
  @Win32Runtime.keep_alive(desc_bytes)
  @Win32Runtime.keep_alive(iid_bytes)
  @Win32Runtime.check_hresult(hr)
  ID3D12CommandQueue::from_com_ptr(adopt_com_out(out))
}

///|
pub fn ID3D12Device::create_command_allocator(
  self : ID3D12Device,
  list_type : Int32,
) -> ID3D12CommandAllocator raise @Win32Runtime.Win32Failure {
  let iid_bytes = iid_id3d12_command_allocator().to_bytes()
  let out = u64_out_buf()
  let hr = self.com.call3(
    9,
    list_type.reinterpret_as_uint().to_uint64(),
    @Win32Runtime.bytes_ptr(iid_bytes),
    fixed_ptr(out),
  )
  @Win32Runtime.keep_alive(iid_bytes)
  @Win32Runtime.check_hresult(hr)
  ID3D12CommandAllocator::from_com_ptr(adopt_com_out(out))
}

///|
pub fn ID3D12Device::create_command_list(
  self : ID3D12Device,
  node_mask : UInt32,
  list_type : Int32,
  allocator : ID3D12CommandAllocator,
  initial_state~ : ID3D12PipelineState? = None,
) -> ID3D12GraphicsCommandList raise @Win32Runtime.Win32Failure {
  let iid_bytes = iid_id3d12_graphics_command_list().to_bytes()
  let pso_raw = match initial_state {
    Some(p) => p.raw_ptr()
    None => 0UL
  }
  let out = u64_out_buf()
  let hr = self.com.call6(
    12,
    node_mask.to_uint64(),
    list_type.reinterpret_as_uint().to_uint64(),
    allocator.raw_ptr(),
    pso_raw,
    @Win32Runtime.bytes_ptr(iid_bytes),
    fixed_ptr(out),
  )
  @Win32Runtime.keep_alive(iid_bytes)
  @Win32Runtime.keep_alive_com(allocator.as_com_ptr())
  match initial_state {
    Some(p) => @Win32Runtime.keep_alive_com(p.as_com_ptr())
    None => ()
  }
  @Win32Runtime.check_hresult(hr)
  ID3D12GraphicsCommandList::from_com_ptr(adopt_com_out(out))
}

///|
pub fn ID3D12Device::create_descriptor_heap(
  self : ID3D12Device,
  desc : D3d12DescriptorHeapDesc,
) -> ID3D12DescriptorHeap raise @Win32Runtime.Win32Failure {
  let desc_bytes = desc.to_bytes()
  let iid_bytes = iid_id3d12_descriptor_heap().to_bytes()
  let out = u64_out_buf()
  let hr = self.com.call3(
    14,
    @Win32Runtime.bytes_ptr(desc_bytes),
    @Win32Runtime.bytes_ptr(iid_bytes),
    fixed_ptr(out),
  )
  @Win32Runtime.keep_alive(desc_bytes)
  @Win32Runtime.keep_alive(iid_bytes)
  @Win32Runtime.check_hresult(hr)
  ID3D12DescriptorHeap::from_com_ptr(adopt_com_out(out))
}

///|
pub fn ID3D12Device::get_descriptor_handle_increment_size(
  self : ID3D12Device,
  heap_type : Int32,
) -> UInt32 {
  let sz = win32_d3d12_device_get_desc_increment_ffi(self.com.raw(), heap_type)
  @Win32Runtime.keep_alive_com(self.com)
  sz
}

///|
pub fn ID3D12Device::create_root_signature(
  self : ID3D12Device,
  node_mask : UInt32,
  bytecode : Bytes,
) -> ID3D12RootSignature raise @Win32Runtime.Win32Failure {
  let iid_bytes = iid_id3d12_root_signature().to_bytes()
  let out = u64_out_buf()
  let hr = self.com.call5(
    16,
    node_mask.to_uint64(),
    @Win32Runtime.bytes_ptr(bytecode),
    bytecode.length().to_uint64(),
    @Win32Runtime.bytes_ptr(iid_bytes),
    fixed_ptr(out),
  )
  @Win32Runtime.keep_alive(bytecode)
  @Win32Runtime.keep_alive(iid_bytes)
  @Win32Runtime.check_hresult(hr)
  ID3D12RootSignature::from_com_ptr(adopt_com_out(out))
}

///|
pub fn ID3D12Device::create_committed_resource(
  self : ID3D12Device,
  heap_props : D3d12HeapProperties,
  heap_flags : UInt32,
  desc : D3d12ResourceDesc,
  initial_state : UInt32,
  optimized_clear_value_ptr~ : UInt64 = 0UL,
) -> ID3D12Resource raise @Win32Runtime.Win32Failure {
  let hp_bytes = heap_props.to_bytes()
  let rd_bytes = desc.to_bytes()
  let iid_bytes = iid_id3d12_resource().to_bytes()
  let out = u64_out_buf()
  let hr = win32_d3d12_device_create_committed_resource_ffi(
    self.com.raw(),
    hp_bytes,
    heap_flags,
    rd_bytes,
    initial_state,
    optimized_clear_value_ptr,
    iid_bytes,
    out,
  )
  @Win32Runtime.keep_alive(hp_bytes)
  @Win32Runtime.keep_alive(rd_bytes)
  @Win32Runtime.keep_alive(iid_bytes)
  @Win32Runtime.keep_alive_com(self.com)
  @Win32Runtime.check_hresult(hr)
  ID3D12Resource::from_com_ptr(adopt_com_out(out))
}

///|
pub fn ID3D12Device::create_fence(
  self : ID3D12Device,
  initial_value : UInt64,
  flags~ : UInt32 = D3D12_FENCE_FLAG_NONE,
) -> ID3D12Fence raise @Win32Runtime.Win32Failure {
  let iid_bytes = iid_id3d12_fence().to_bytes()
  let out = u64_out_buf()
  let hr = self.com.call4(
    36,
    initial_value,
    flags.to_uint64(),
    @Win32Runtime.bytes_ptr(iid_bytes),
    fixed_ptr(out),
  )
  @Win32Runtime.keep_alive(iid_bytes)
  @Win32Runtime.check_hresult(hr)
  ID3D12Fence::from_com_ptr(adopt_com_out(out))
}

///|
pub fn ID3D12Device::get_device_removed_reason(self : ID3D12Device) -> Int32 {
  self.com.call0(37)
}

///|
pub fn ID3D12Device::get_adapter_luid(
  self : ID3D12Device,
) -> (UInt32, Int32) raise @Win32Runtime.Win32Failure {
  let buf = FixedArray::make(8, b'\x00')
  let hr = win32_d3d12_device_get_adapter_luid_ffi(self.com.raw(), buf)
  @Win32Runtime.keep_alive_com(self.com)
  @Win32Runtime.check_hresult(hr)
  let low = @Win32Runtime.read_u32_le_fixed(buf, 0)
  let high = @Win32Runtime.read_i32_le_fixed(buf, 4)
  @Win32Runtime.keep_alive_fixed(buf)
  (low, high)
}

// ---------------------------------------------------------------------------
// Top-level lazy entry points (`d3d12.dll`)
// ---------------------------------------------------------------------------

///|
/// Return `true` when `d3d12.dll` is loaded from System32 and exposes
/// `D3D12CreateDevice`, `D3D12GetDebugInterface`, `D3D12SerializeRootSignature`.
pub fn d3d12_available() -> Bool {
  win32_d3d12_available_ffi() != 0
}

///|
/// Create a Direct3D 12 device lazily from `d3d12.dll` (zero static `d3d12.lib`).
/// `adapter_raw = 0UL` chooses the default DXGI adapter.
pub fn create_device(
  adapter_raw~ : UInt64 = 0UL,
  min_feature_level~ : Int32 = D3D_FEATURE_LEVEL_11_0,
) -> ID3D12Device raise @Win32Runtime.Win32Failure {
  let iid_bytes = iid_id3d12_device().to_bytes()
  let out = u64_out_buf()
  let hr = win32_d3d12_create_device_ffi(
    adapter_raw, min_feature_level, iid_bytes, out,
  )
  @Win32Runtime.keep_alive(iid_bytes)
  @Win32Runtime.check_hresult(hr)
  ID3D12Device::from_com_ptr(adopt_com_out(out))
}

///|
/// Obtain `ID3D12Debug` lazily via `D3D12GetDebugInterface`.
pub fn get_debug_interface() -> ID3D12Debug raise @Win32Runtime.Win32Failure {
  let iid_bytes = iid_id3d12_debug().to_bytes()
  let out = u64_out_buf()
  let hr = win32_d3d12_get_debug_interface_ffi(iid_bytes, out)
  @Win32Runtime.keep_alive(iid_bytes)
  @Win32Runtime.check_hresult(hr)
  ID3D12Debug::from_com_ptr(adopt_com_out(out))
}

///|
/// Serialize a root signature descriptor to DXBC bytecode (`Bytes`) via
/// `D3D12SerializeRootSignature`, releasing both native `ID3DBlob` objects.
pub fn serialize_root_signature(
  desc : D3d12RootSignatureDesc,
  version~ : Int32 = D3D_ROOT_SIGNATURE_VERSION_1_0,
) -> Bytes raise @Win32Runtime.Win32Failure {
  let desc_bytes = desc.to_bytes()
  let blob_out = u64_out_buf()
  let err_out = u64_out_buf()
  let hr = win32_d3d12_serialize_root_signature_ffi(
    desc_bytes, version, blob_out, err_out,
  )
  @Win32Runtime.keep_alive(desc_bytes)
  let err_raw = @Win32Runtime.read_u64_le_fixed(err_out, 0)
  @Win32Runtime.keep_alive_fixed(err_out)
  match ID3DBlob::from_raw(err_raw) {
    Some(eb) => ignore(eb.release())
    None => ()
  }
  let blob_raw = @Win32Runtime.read_u64_le_fixed(blob_out, 0)
  @Win32Runtime.keep_alive_fixed(blob_out)
  let blob_opt = ID3DBlob::from_raw(blob_raw)
  defer (match blob_opt {
    Some(b) => ignore(b.release())
    None => ()
  })
  @Win32Runtime.check_hresult(hr)
  match blob_opt {
    Some(b) => b.to_bytes()
    None => @Win32Runtime.raise_hresult(0x80004003U.reinterpret_as_int())
  }
}
