///|
/// Deprecated compatibility forwarding to `@Win32Runtime.wait_async`.
#deprecated("use `@Win32Runtime.wait_async`")
pub async fn[T] wait_async(op : @Win32Runtime.AsyncOperation[T]) -> T {
  @Win32Runtime.wait_async(op)
}

///|
/// Deprecated compatibility forwarding to `@Win32Runtime.wait_async_with_progress`.
#deprecated("use `@Win32Runtime.wait_async_with_progress`")
pub async fn[T, P] wait_async_with_progress(
  op : @Win32Runtime.AsyncOperationWithProgress[T, P],
  on_progress : (P) -> Unit,
) -> T {
  @Win32Runtime.wait_async_with_progress(op, on_progress)
}
