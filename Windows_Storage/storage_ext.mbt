///|
/// - **Overlay**: raii-async
///
/// Ergonomic RAII, async, and settings helpers over `Windows.Storage`
/// (`ApplicationData`, `ApplicationDataContainer`, `StorageFolder`,
/// `StorageFile`, `FileIO`, `PathIO`).

///|
/// Runtime class name of `Windows.Storage.ApplicationData`.
pub const APPLICATION_DATA_CLASS : String = "Windows.Storage.ApplicationData"

///|
const E_BOUNDS_STORAGE : Int32 = 0x8000000B

///|
const E_POINTER_STORAGE : Int32 = 0x80004003

///|
const E_HANDLE_STORAGE : Int32 = 0x80070006

///|
#cfg(not(platform="windows"))
const E_NOTIMPL_STORAGE : Int32 = 0x80004001

///|
#cfg(not(platform="windows"))
fn[T] unsupported_storage_platform() -> T raise @Win32Runtime.Win32Failure {
  @Win32Runtime.raise_hresult(E_NOTIMPL_STORAGE)
}

///|
fn adopt_storage_com(
  raw : UInt64,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  match @Win32Runtime.ComPtr::from_raw(raw) {
    Some(p) => p
    None => @Win32Runtime.raise_hresult(E_POINTER_STORAGE)
  }
}

///|
fn take_storage_hstring(raw : UInt64) -> String {
  let h = @Win32Runtime.HString::from_raw(raw)
  defer h.delete()
  h.to_string()
}

///|
/// `IApplicationDataStatics` `{5612147b-e443-45e3-94d8-06169e3c8e17}`.
fn iid_iapplication_data_statics() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0x5612147BU, 0xE443, 0x45E3, b'\x94', b'\xD8', b'\x06', b'\x16', b'\x9E', b'\x3C',
    b'\x8E', b'\x17',
  )
}

///|
/// `IBufferByteAccess` `{905a0fef-bc53-11df-8c49-001e4fc686da}`.
fn iid_storage_buffer_byte_access() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0x905A0FEFU, 0xBC53, 0x11DF, b'\x8C', b'\x49', b'\x00', b'\x1E', b'\x4F', b'\xC6',
    b'\x86', b'\xDA',
  )
}

///|
/// Owned wrapper over `Windows.Storage.ApplicationData` (`IApplicationData`).
/// Call `release()` when done, or use `with_application_data`.
pub struct ApplicationData {
  priv com : @Win32Runtime.ComPtr
}

///|
/// IID of `Windows.Storage.IApplicationData` `{c3da6fb7-b744-4b45-b0b8-223a0938d0dc}`.
pub fn ApplicationData::iid() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0xC3DA6FB7U, 0xB744, 0x4B45, b'\xB0', b'\xB8', b'\x22', b'\x3A', b'\x09', b'\x38',
    b'\xD0', b'\xDC',
  )
}

///|
fn ApplicationData::from_com_priv(com : @Win32Runtime.ComPtr) -> ApplicationData {
  { com, }
}

///|
fn ApplicationData::current_from_statics(
  statics : @Win32Runtime.ComPtr,
) -> ApplicationData raise @Win32Runtime.Win32Failure {
  let out8 = FixedArray::make(8, b'\x00')
  let hr = statics.call1(6, @Win32Runtime.fixed_bytes_ptr(out8))
  @Win32Runtime.check_hresult(hr)
  ApplicationData::from_com_priv(
    adopt_storage_com(@Win32Runtime.read_u64_le_fixed(out8, 0)),
  )
}

///|
/// Acquire `ApplicationData.Current` for the calling packaged app.
/// Raises `Win32Failure` outside Windows or when the process has no package identity.
pub fn ApplicationData::current() -> ApplicationData raise @Win32Runtime.Win32Failure {
  let factory = @Roapi.ro_get_activation_factory(
    APPLICATION_DATA_CLASS,
    iid_iapplication_data_statics(),
  )
  defer ignore(factory.release())
  ApplicationData::current_from_statics(factory)
}

///|
/// Release the underlying `IApplicationData` COM reference (idempotent).
pub fn ApplicationData::release(self : ApplicationData) -> Unit {
  ignore(self.com.release())
}

///|
/// Return the app data schema version (`IApplicationData::get_Version`).
pub fn ApplicationData::version(
  self : ApplicationData,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  if self.com.is_null() {
    @Win32Runtime.raise_hresult(E_HANDLE_STORAGE)
  }
  let out8 = FixedArray::make(8, b'\x00')
  let hr = self.com.call1(6, @Win32Runtime.fixed_bytes_ptr(out8))
  @Win32Runtime.check_hresult(hr)
  @Win32Runtime.read_u32_le_fixed(out8, 0)
}

///|
fn ApplicationData::get_folder_slot(
  self : ApplicationData,
  slot : Int32,
) -> IStorageFolder raise @Win32Runtime.Win32Failure {
  if self.com.is_null() {
    @Win32Runtime.raise_hresult(E_HANDLE_STORAGE)
  }
  let out8 = FixedArray::make(8, b'\x00')
  let hr = self.com.call1(slot, @Win32Runtime.fixed_bytes_ptr(out8))
  @Win32Runtime.check_hresult(hr)
  IStorageFolder::from_com(
    adopt_storage_com(@Win32Runtime.read_u64_le_fixed(out8, 0)),
  )
}

///|
fn ApplicationData::get_container_slot(
  self : ApplicationData,
  slot : Int32,
) -> ApplicationDataContainer raise @Win32Runtime.Win32Failure {
  if self.com.is_null() {
    @Win32Runtime.raise_hresult(E_HANDLE_STORAGE)
  }
  let out8 = FixedArray::make(8, b'\x00')
  let hr = self.com.call1(slot, @Win32Runtime.fixed_bytes_ptr(out8))
  @Win32Runtime.check_hresult(hr)
  ApplicationDataContainer::from_com_priv(
    adopt_storage_com(@Win32Runtime.read_u64_le_fixed(out8, 0)),
  )
}

///|
/// Return the root `IStorageFolder` in the local app data store (`LocalFolder`).
pub fn ApplicationData::local_folder(
  self : ApplicationData,
) -> IStorageFolder raise @Win32Runtime.Win32Failure {
  self.get_folder_slot(12)
}

///|
/// Return the root `IStorageFolder` in the roaming app data store (`RoamingFolder`).
pub fn ApplicationData::roaming_folder(
  self : ApplicationData,
) -> IStorageFolder raise @Win32Runtime.Win32Failure {
  self.get_folder_slot(13)
}

///|
/// Return the root `IStorageFolder` in the temporary app data store (`TemporaryFolder`).
pub fn ApplicationData::temporary_folder(
  self : ApplicationData,
) -> IStorageFolder raise @Win32Runtime.Win32Failure {
  self.get_folder_slot(14)
}

///|
/// Return the root `ApplicationDataContainer` in the local settings store (`LocalSettings`).
pub fn ApplicationData::local_settings(
  self : ApplicationData,
) -> ApplicationDataContainer raise @Win32Runtime.Win32Failure {
  self.get_container_slot(10)
}

///|
/// Return the root `ApplicationDataContainer` in the roaming settings store (`RoamingSettings`).
pub fn ApplicationData::roaming_settings(
  self : ApplicationData,
) -> ApplicationDataContainer raise @Win32Runtime.Win32Failure {
  self.get_container_slot(11)
}

///|
/// Run `f` with `ApplicationData.Current`, releasing it via `defer` on return or error.
#cfg(platform="windows")
pub fn[T] with_application_data(
  f : (ApplicationData) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  let app = ApplicationData::current()
  defer app.release()
  f(app)
}

///|
/// Run `f` with `ApplicationData.Current`, releasing it via `defer` on return or error.
#cfg(not(platform="windows"))
pub fn[T] with_application_data(
  f : (ApplicationData) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  ignore(f)
  unsupported_storage_platform()
}

///|
/// Run `f` with `ApplicationData.Current.LocalFolder`, releasing both COM objects via `defer`.
#cfg(platform="windows")
pub fn[T] with_local_folder(
  f : (IStorageFolder) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  with_application_data(fn(app) raise @Win32Runtime.Win32Failure {
    let folder = app.local_folder()
    defer folder.release()
    f(folder)
  })
}

///|
/// Run `f` with `ApplicationData.Current.LocalFolder`, releasing both COM objects via `defer`.
#cfg(not(platform="windows"))
pub fn[T] with_local_folder(
  f : (IStorageFolder) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  ignore(f)
  unsupported_storage_platform()
}

///|
/// Run `f` with `ApplicationData.Current.RoamingFolder`, releasing both COM objects via `defer`.
#cfg(platform="windows")
pub fn[T] with_roaming_folder(
  f : (IStorageFolder) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  with_application_data(fn(app) raise @Win32Runtime.Win32Failure {
    let folder = app.roaming_folder()
    defer folder.release()
    f(folder)
  })
}

///|
/// Run `f` with `ApplicationData.Current.RoamingFolder`, releasing both COM objects via `defer`.
#cfg(not(platform="windows"))
pub fn[T] with_roaming_folder(
  f : (IStorageFolder) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  ignore(f)
  unsupported_storage_platform()
}

///|
/// Run `f` with `ApplicationData.Current.TemporaryFolder`, releasing both COM objects via `defer`.
#cfg(platform="windows")
pub fn[T] with_temporary_folder(
  f : (IStorageFolder) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  with_application_data(fn(app) raise @Win32Runtime.Win32Failure {
    let folder = app.temporary_folder()
    defer folder.release()
    f(folder)
  })
}

///|
/// Run `f` with `ApplicationData.Current.TemporaryFolder`, releasing both COM objects via `defer`.
#cfg(not(platform="windows"))
pub fn[T] with_temporary_folder(
  f : (IStorageFolder) -> T raise @Win32Runtime.Win32Failure,
) -> T raise @Win32Runtime.Win32Failure {
  ignore(f)
  unsupported_storage_platform()
}

///|
/// Return the filesystem path of `ApplicationData.Current.LocalFolder`.
#cfg(platform="windows")
pub fn local_folder_path() -> String raise @Win32Runtime.Win32Failure {
  with_local_folder(fn(folder) raise @Win32Runtime.Win32Failure {
    folder.item_path()
  })
}

///|
/// Return the filesystem path of `ApplicationData.Current.LocalFolder`.
#cfg(not(platform="windows"))
pub fn local_folder_path() -> String raise @Win32Runtime.Win32Failure {
  unsupported_storage_platform()
}

///|
/// Return the filesystem path of `ApplicationData.Current.RoamingFolder`.
#cfg(platform="windows")
pub fn roaming_folder_path() -> String raise @Win32Runtime.Win32Failure {
  with_roaming_folder(fn(folder) raise @Win32Runtime.Win32Failure {
    folder.item_path()
  })
}

///|
/// Return the filesystem path of `ApplicationData.Current.RoamingFolder`.
#cfg(not(platform="windows"))
pub fn roaming_folder_path() -> String raise @Win32Runtime.Win32Failure {
  unsupported_storage_platform()
}

///|
/// Return the filesystem path of `ApplicationData.Current.TemporaryFolder`.
#cfg(platform="windows")
pub fn temporary_folder_path() -> String raise @Win32Runtime.Win32Failure {
  with_temporary_folder(fn(folder) raise @Win32Runtime.Win32Failure {
    folder.item_path()
  })
}

///|
/// Return the filesystem path of `ApplicationData.Current.TemporaryFolder`.
#cfg(not(platform="windows"))
pub fn temporary_folder_path() -> String raise @Win32Runtime.Win32Failure {
  unsupported_storage_platform()
}

///|
/// Owned wrapper over `Windows.Storage.ApplicationDataContainer`.
/// Call `release()` when done.
pub struct ApplicationDataContainer {
  priv com : @Win32Runtime.ComPtr
}

///|
/// IID of `Windows.Storage.IApplicationDataContainer` `{c5aefd1e-f467-40ba-8566-ab640a441e1d}`.
pub fn ApplicationDataContainer::iid() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0xC5AEFD1EU, 0xF467, 0x40BA, b'\x85', b'\x66', b'\xAB', b'\x64', b'\x0A', b'\x44',
    b'\x1E', b'\x1D',
  )
}

///|
fn ApplicationDataContainer::from_com_priv(
  com : @Win32Runtime.ComPtr,
) -> ApplicationDataContainer {
  { com, }
}

///|
/// Release the underlying `IApplicationDataContainer` COM reference (idempotent).
pub fn ApplicationDataContainer::release(
  self : ApplicationDataContainer,
) -> Unit {
  ignore(self.com.release())
}

///|
/// Return the name of this settings container (`IApplicationDataContainer::get_Name`).
pub fn ApplicationDataContainer::name(
  self : ApplicationDataContainer,
) -> String raise @Win32Runtime.Win32Failure {
  if self.com.is_null() {
    @Win32Runtime.raise_hresult(E_HANDLE_STORAGE)
  }
  let out8 = FixedArray::make(8, b'\x00')
  let hr = self.com.call1(6, @Win32Runtime.fixed_bytes_ptr(out8))
  @Win32Runtime.check_hresult(hr)
  take_storage_hstring(@Win32Runtime.read_u64_le_fixed(out8, 0))
}

///|
/// Create or open a child settings container (`IApplicationDataContainer::CreateContainer`).
/// When `create_always` is `true` (default), creates the container if absent; otherwise opens existing.
pub fn ApplicationDataContainer::create_container(
  self : ApplicationDataContainer,
  name : String,
  create_always? : Bool = true,
) -> ApplicationDataContainer raise @Win32Runtime.Win32Failure {
  if self.com.is_null() {
    @Win32Runtime.raise_hresult(E_HANDLE_STORAGE)
  }
  let h = @Win32Runtime.HString::from_string(name)
  defer h.delete()
  let disposition = if create_always { 0UL } else { 1UL }
  let out8 = FixedArray::make(8, b'\x00')
  let hr = self.com.call3(
    10,
    h.raw_ptr(),
    disposition,
    @Win32Runtime.fixed_bytes_ptr(out8),
  )
  @Win32Runtime.check_hresult(hr)
  ApplicationDataContainer::from_com_priv(
    adopt_storage_com(@Win32Runtime.read_u64_le_fixed(out8, 0)),
  )
}

///|
/// Delete a child settings container by `name` (`IApplicationDataContainer::DeleteContainer`).
pub fn ApplicationDataContainer::delete_container(
  self : ApplicationDataContainer,
  name : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.com.is_null() {
    @Win32Runtime.raise_hresult(E_HANDLE_STORAGE)
  }
  let h = @Win32Runtime.HString::from_string(name)
  defer h.delete()
  let hr = self.com.call1(11, h.raw_ptr())
  @Win32Runtime.check_hresult(hr)
}

///|
fn ApplicationDataContainer::values_map(
  self : ApplicationDataContainer,
) -> @Windows_Foundation_Collections.IMap_String_Object raise @Win32Runtime.Win32Failure {
  if self.com.is_null() {
    @Win32Runtime.raise_hresult(E_HANDLE_STORAGE)
  }
  let out8 = FixedArray::make(8, b'\x00')
  let hr = self.com.call1(8, @Win32Runtime.fixed_bytes_ptr(out8))
  @Win32Runtime.check_hresult(hr)
  let pset = adopt_storage_com(@Win32Runtime.read_u64_le_fixed(out8, 0))
  defer ignore(pset.release())
  @Windows_Foundation_Collections.IMap_String_Object::query(pset)
}

///|
fn ApplicationDataContainer::lookup_raw(
  self : ApplicationDataContainer,
  key : String,
) -> @Win32Runtime.ComPtr? raise @Win32Runtime.Win32Failure {
  let values = self.values_map()
  defer values.release()
  Some(values.lookup(key)) catch {
    HResultError(hr) if hr == E_BOUNDS_STORAGE || hr == E_POINTER_STORAGE =>
      None
    e => raise e
  }
}

///|
fn ApplicationDataContainer::insert_boxed(
  self : ApplicationDataContainer,
  key : String,
  boxed : @Win32Runtime.ComPtr,
) -> Bool raise @Win32Runtime.Win32Failure {
  let values = self.values_map()
  defer values.release()
  values.insert(key, boxed)
}

///|
/// Return whether `key` exists in this container's `Values` map.
pub fn ApplicationDataContainer::has_key(
  self : ApplicationDataContainer,
  key : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  let values = self.values_map()
  defer values.release()
  values.has_key(key)
}

///|
/// Remove `key` from this container's `Values` map, returning `false` when absent.
pub fn ApplicationDataContainer::remove(
  self : ApplicationDataContainer,
  key : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  let values = self.values_map()
  defer values.release()
  try {
    values.remove(key)
    true
  } catch {
    HResultError(hr) if hr == E_BOUNDS_STORAGE => false
    e => raise e
  }
}

///|
/// Remove all entries from this container's `Values` map.
pub fn ApplicationDataContainer::clear(
  self : ApplicationDataContainer,
) -> Unit raise @Win32Runtime.Win32Failure {
  let values = self.values_map()
  defer values.release()
  values.clear()
}

///|
/// Look up a `String` setting by `key`, returning `None` when absent.
pub fn ApplicationDataContainer::get_string(
  self : ApplicationDataContainer,
  key : String,
) -> String? raise @Win32Runtime.Win32Failure {
  match self.lookup_raw(key) {
    Some(obj) => {
      defer ignore(obj.release())
      let pv = @Windows_Foundation.IPropertyValue::query(obj)
      defer pv.release()
      Some(pv.get_string())
    }
    None => None
  }
}

///|
/// Look up an `Int32` setting by `key`, returning `None` when absent.
pub fn ApplicationDataContainer::get_int32(
  self : ApplicationDataContainer,
  key : String,
) -> Int32? raise @Win32Runtime.Win32Failure {
  match self.lookup_raw(key) {
    Some(obj) => {
      defer ignore(obj.release())
      let pv = @Windows_Foundation.IPropertyValue::query(obj)
      defer pv.release()
      Some(pv.get_int32())
    }
    None => None
  }
}

///|
/// Look up a `Bool` setting by `key`, returning `None` when absent.
pub fn ApplicationDataContainer::get_bool(
  self : ApplicationDataContainer,
  key : String,
) -> Bool? raise @Win32Runtime.Win32Failure {
  match self.lookup_raw(key) {
    Some(obj) => {
      defer ignore(obj.release())
      let pv = @Windows_Foundation.IPropertyValue::query(obj)
      defer pv.release()
      Some(pv.get_boolean())
    }
    None => None
  }
}

///|
/// Look up a `Double` setting by `key`, returning `None` when absent.
pub fn ApplicationDataContainer::get_double(
  self : ApplicationDataContainer,
  key : String,
) -> Double? raise @Win32Runtime.Win32Failure {
  match self.lookup_raw(key) {
    Some(obj) => {
      defer ignore(obj.release())
      let pv = @Windows_Foundation.IPropertyValue::query(obj)
      defer pv.release()
      Some(pv.get_double())
    }
    None => None
  }
}

///|
/// Box and store a `String` setting under `key`, returning `true` if an existing entry was replaced.
pub fn ApplicationDataContainer::set_string(
  self : ApplicationDataContainer,
  key : String,
  value : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  let statics = @Windows_Foundation.property_value_statics()
  defer statics.release()
  let boxed = statics.create_string(value)
  defer ignore(boxed.release())
  self.insert_boxed(key, boxed)
}

///|
/// Box and store an `Int32` setting under `key`, returning `true` if an existing entry was replaced.
pub fn ApplicationDataContainer::set_int32(
  self : ApplicationDataContainer,
  key : String,
  value : Int32,
) -> Bool raise @Win32Runtime.Win32Failure {
  let statics = @Windows_Foundation.property_value_statics()
  defer statics.release()
  let boxed = statics.create_int32(value)
  defer ignore(boxed.release())
  self.insert_boxed(key, boxed)
}

///|
/// Box and store a `Bool` setting under `key`, returning `true` if an existing entry was replaced.
pub fn ApplicationDataContainer::set_bool(
  self : ApplicationDataContainer,
  key : String,
  value : Bool,
) -> Bool raise @Win32Runtime.Win32Failure {
  let statics = @Windows_Foundation.property_value_statics()
  defer statics.release()
  let boxed = statics.create_boolean(value)
  defer ignore(boxed.release())
  self.insert_boxed(key, boxed)
}

///|
/// Box and store a `Double` setting under `key`, returning `true` if an existing entry was replaced.
pub fn ApplicationDataContainer::set_double(
  self : ApplicationDataContainer,
  key : String,
  value : Double,
) -> Bool raise @Win32Runtime.Win32Failure {
  let statics = @Windows_Foundation.property_value_statics()
  defer statics.release()
  let boxed = statics.create_double(value)
  defer ignore(boxed.release())
  self.insert_boxed(key, boxed)
}

///|
/// Return the item name (`IStorageItem::get_Name`) for this `IStorageFolder`.
pub fn IStorageFolder::item_name(
  self : IStorageFolder,
) -> String raise @Win32Runtime.Win32Failure {
  let item = IStorageItem::query(self.as_com())
  defer item.release()
  item.name()
}

///|
/// Return the full filesystem path (`IStorageItem::get_Path`) for this `IStorageFolder`.
pub fn IStorageFolder::item_path(
  self : IStorageFolder,
) -> String raise @Win32Runtime.Win32Failure {
  let item = IStorageItem::query(self.as_com())
  defer item.release()
  item.path()
}

///|
/// Return the item name (`IStorageItem::get_Name`) for this `IStorageFile`.
pub fn IStorageFile::item_name(
  self : IStorageFile,
) -> String raise @Win32Runtime.Win32Failure {
  let item = IStorageItem::query(self.as_com())
  defer item.release()
  item.name()
}

///|
/// Return the full filesystem path (`IStorageItem::get_Path`) for this `IStorageFile`.
pub fn IStorageFile::item_path(
  self : IStorageFile,
) -> String raise @Win32Runtime.Win32Failure {
  let item = IStorageItem::query(self.as_com())
  defer item.release()
  item.path()
}

///|
/// Read all valid bytes out of a WinRT `IBuffer` via `IBufferByteAccess`.
pub fn buffer_read_bytes(
  buf : @Windows_Storage_Streams.IBuffer,
) -> Bytes raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_com(buf.as_com())
  let n = buf.length().reinterpret_as_int()
  if n <= 0 {
    return b""
  }
  let access = buf.as_com().query_interface(iid_storage_buffer_byte_access())
  defer ignore(access.release())
  let out8 = FixedArray::make(8, b'\x00')
  let hr = access.call1(3, @Win32Runtime.fixed_bytes_ptr(out8))
  @Win32Runtime.check_hresult(hr)
  let ptr = @Win32Runtime.read_u64_le_fixed(out8, 0)
  if ptr == 0UL {
    @Win32Runtime.raise_hresult(E_POINTER_STORAGE)
  }
  @Win32Runtime.ptr_read_bytes(ptr, n)
}

///|
/// Open a `StorageFolder` at `path` asynchronously (`StorageFolder.GetFolderFromPathAsync`).
pub async fn open_folder_from_path_async(path : String) -> IStorageFolder {
  let statics = storage_folder_statics()
  defer statics.release()
  statics.get_folder_from_path_async(path)
}

///|
/// Open a `StorageFile` at `path` asynchronously (`StorageFile.GetFileFromPathAsync`).
pub async fn open_file_from_path_async(path : String) -> IStorageFile {
  let statics = storage_file_statics()
  defer statics.release()
  statics.get_file_from_path_async(path)
}

///|
async fn file_read_text_with(
  statics : IFileIOStatics,
  file : IStorageFile,
) -> String {
  statics.read_text_async(
    file,
    encoding=@Windows_Storage_Streams.UnicodeEncoding::Utf8,
  )
}

///|
async fn file_write_text_with(
  statics : IFileIOStatics,
  file : IStorageFile,
  contents : String,
) -> Unit {
  statics.write_text_async(
    file,
    contents,
    encoding=@Windows_Storage_Streams.UnicodeEncoding::Utf8,
  )
}

///|
async fn file_read_bytes_with(
  statics : IFileIOStatics,
  file : IStorageFile,
) -> Bytes {
  let buf = statics.read_buffer_async(file)
  defer buf.release()
  buffer_read_bytes(buf)
}

///|
async fn file_write_bytes_with(
  statics : IFileIOStatics,
  file : IStorageFile,
  data : BytesView,
) -> Unit {
  statics.write_bytes_async(file, data.to_owned())
}

///|
/// Read UTF-8 text from `file` asynchronously via `FileIO.ReadTextAsync`.
pub async fn file_read_text_async(file : IStorageFile) -> String {
  let statics = file_io_statics()
  defer statics.release()
  file_read_text_with(statics, file)
}

///|
/// Write UTF-8 text to `file` asynchronously via `FileIO.WriteTextAsync`.
pub async fn file_write_text_async(
  file : IStorageFile,
  contents : String,
) -> Unit {
  let statics = file_io_statics()
  defer statics.release()
  file_write_text_with(statics, file, contents)
}

///|
/// Read raw bytes from `file` asynchronously via `FileIO.ReadBufferAsync`.
pub async fn file_read_bytes_async(file : IStorageFile) -> Bytes {
  let statics = file_io_statics()
  defer statics.release()
  file_read_bytes_with(statics, file)
}

///|
/// Write raw `BytesView` data to `file` asynchronously via `FileIO.WriteBytesAsync`.
pub async fn file_write_bytes_async(
  file : IStorageFile,
  data : BytesView,
) -> Unit {
  let statics = file_io_statics()
  defer statics.release()
  file_write_bytes_with(statics, file, data)
}

///|
async fn path_read_text_with(statics : IPathIOStatics, path : String) -> String {
  statics.read_text_async(
    path,
    encoding=@Windows_Storage_Streams.UnicodeEncoding::Utf8,
  )
}

///|
async fn path_write_text_with(
  statics : IPathIOStatics,
  path : String,
  contents : String,
) -> Unit {
  statics.write_text_async(
    path,
    contents,
    encoding=@Windows_Storage_Streams.UnicodeEncoding::Utf8,
  )
}

///|
async fn path_read_bytes_with(statics : IPathIOStatics, path : String) -> Bytes {
  let buf = statics.read_buffer_async(path)
  defer buf.release()
  buffer_read_bytes(buf)
}

///|
async fn path_write_bytes_with(
  statics : IPathIOStatics,
  path : String,
  data : BytesView,
) -> Unit {
  statics.write_bytes_async(path, data.to_owned())
}

///|
/// Read UTF-8 text from an absolute filesystem `path` asynchronously via `PathIO.ReadTextAsync`.
pub async fn path_read_text_async(path : String) -> String {
  let statics = path_io_statics()
  defer statics.release()
  path_read_text_with(statics, path)
}

///|
/// Write UTF-8 text to an existing file at `path` asynchronously via `PathIO.WriteTextAsync`.
pub async fn path_write_text_async(
  path : String,
  contents : String,
) -> Unit {
  let statics = path_io_statics()
  defer statics.release()
  path_write_text_with(statics, path, contents)
}

///|
/// Read raw bytes from an absolute filesystem `path` asynchronously via `PathIO.ReadBufferAsync`.
pub async fn path_read_bytes_async(path : String) -> Bytes {
  let statics = path_io_statics()
  defer statics.release()
  path_read_bytes_with(statics, path)
}

///|
/// Write raw `BytesView` data to an existing file at `path` asynchronously via `PathIO.WriteBytesAsync`.
pub async fn path_write_bytes_async(
  path : String,
  data : BytesView,
) -> Unit {
  let statics = path_io_statics()
  defer statics.release()
  path_write_bytes_with(statics, path, data)
}

///|
async fn folder_write_text_file_with(
  folder : IStorageFolder,
  statics : IFileIOStatics,
  name : String,
  contents : String,
  options : CreationCollisionOption,
) -> IStorageFile {
  let file = folder.create_file_async(name, options~)
  errdefer file.release()
  file_write_text_with(statics, file, contents)
  file
}

///|
async fn folder_read_text_file_with(
  folder : IStorageFolder,
  statics : IFileIOStatics,
  name : String,
) -> String {
  let file = folder.get_file_async(name)
  defer file.release()
  file_read_text_with(statics, file)
}

///|
async fn folder_write_bytes_file_with(
  folder : IStorageFolder,
  statics : IFileIOStatics,
  name : String,
  data : BytesView,
  options : CreationCollisionOption,
) -> IStorageFile {
  let file = folder.create_file_async(name, options~)
  errdefer file.release()
  file_write_bytes_with(statics, file, data)
  file
}

///|
async fn folder_read_bytes_file_with(
  folder : IStorageFolder,
  statics : IFileIOStatics,
  name : String,
) -> Bytes {
  let file = folder.get_file_async(name)
  defer file.release()
  file_read_bytes_with(statics, file)
}

///|
/// Create (or replace) a file named `name` inside `self` and write UTF-8 `contents`,
/// returning the owned `IStorageFile` (release with `.release()`).
pub async fn IStorageFolder::write_text_file_async(
  self : IStorageFolder,
  name : String,
  contents : String,
  options? : CreationCollisionOption = ReplaceExisting,
) -> IStorageFile {
  let statics = file_io_statics()
  defer statics.release()
  folder_write_text_file_with(self, statics, name, contents, options)
}

///|
/// Open a file named `name` inside `self` and read its UTF-8 text asynchronously.
pub async fn IStorageFolder::read_text_file_async(
  self : IStorageFolder,
  name : String,
) -> String {
  let statics = file_io_statics()
  defer statics.release()
  folder_read_text_file_with(self, statics, name)
}

///|
/// Create (or replace) a file named `name` inside `self` and write `data`,
/// returning the owned `IStorageFile` (release with `.release()`).
pub async fn IStorageFolder::write_bytes_file_async(
  self : IStorageFolder,
  name : String,
  data : BytesView,
  options? : CreationCollisionOption = ReplaceExisting,
) -> IStorageFile {
  let statics = file_io_statics()
  defer statics.release()
  folder_write_bytes_file_with(self, statics, name, data, options)
}

///|
/// Open a file named `name` inside `self` and read its raw bytes asynchronously.
pub async fn IStorageFolder::read_bytes_file_async(
  self : IStorageFolder,
  name : String,
) -> Bytes {
  let statics = file_io_statics()
  defer statics.release()
  folder_read_bytes_file_with(self, statics, name)
}
