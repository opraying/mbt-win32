///|
extern "C" fn spike_make_rect(
  x : Int32,
  y : Int32,
  z : Int32,
  w : Int32,
) -> Int64 = "spike_make_rect"

///|
extern "C" fn spike_rect_field(which : Int32) -> Int32 = "spike_rect_field"

///|
fn main {
  let packed = spike_make_rect(1, 2, 3, 4)
  println("rect as i64=\{packed}")
  println(
    "fields via C: \{spike_rect_field(0)}, \{spike_rect_field(1)}, \{spike_rect_field(2)}, \{spike_rect_field(3)}",
  )
}
