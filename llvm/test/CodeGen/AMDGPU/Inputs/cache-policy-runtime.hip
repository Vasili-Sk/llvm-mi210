// Built by llvm/utils/amdgpu-cache-policy-runtime-test.py.
// The host keeps Input immutable throughout each kernel.
#define KERNEL extern "C" __attribute__((global))
#define GLOBAL __attribute__((address_space(1)))
#define LOCAL __attribute__((address_space(3)))
#define CONSTANT __attribute__((address_space(4)))
__attribute__((device, always_inline)) static unsigned read_lds(LOCAL unsigned *q) {
#ifdef CACHE_POLICY_C_LDS_READBACK
  return *(volatile LOCAL unsigned *)q;
#else
  unsigned value;
  unsigned address = (unsigned)(unsigned long)q;
  asm volatile("ds_read_b32 %0, %1\n\ts_waitcnt lgkmcnt(0)"
               : "=v"(value) : "v"(address) : "memory");
  return value;
#endif
}
#define TEST(P) \
KERNEL void raw_##P(unsigned *out, const unsigned *in) { \
  unsigned i = __builtin_amdgcn_workitem_id_x(); \
  auto src = __builtin_amdgcn_make_buffer_rsrc((void *)(in + 1), 0, 256, 0x20000); \
  auto dst = __builtin_amdgcn_make_buffer_rsrc(out + 1, 0, 256, 0x20000); \
  unsigned v = __builtin_amdgcn_raw_buffer_load_b32(src, i * 4, 0, P); \
  __builtin_amdgcn_raw_buffer_store_b32(v, dst, i * 4, 0, P); \
} \
KERNEL void typed_##P(unsigned *out, const unsigned *in) { \
  unsigned i = __builtin_amdgcn_workitem_id_x(); \
  auto src = __builtin_amdgcn_make_buffer_rsrc((void *)(in + 1), 0, 256, 0x20000); \
  auto dst = __builtin_amdgcn_make_buffer_rsrc(out + 1, 0, 256, 0x20000); \
  unsigned v = __builtin_amdgcn_raw_buffer_load_b32(src, i * 4, 0, P); \
  __builtin_amdgcn_raw_buffer_store_b32(v, dst, i * 4, 0, P); \
} \
KERNEL void lds_##P(unsigned *out, const unsigned *in) { \
  __attribute__((shared)) unsigned data[66]; \
  unsigned i = __builtin_amdgcn_workitem_id_x(); \
  if (i == 0) { data[0] = 0x55555555; data[65] = 0x55555555; } \
  __builtin_amdgcn_s_barrier(); \
  LOCAL unsigned *q = (LOCAL unsigned *)data; \
  __builtin_amdgcn_global_load_lds((GLOBAL unsigned *)(in + 1 + i), q + 1, 4, 0, P); \
  __builtin_amdgcn_s_waitcnt(0); \
  __builtin_amdgcn_s_barrier(); \
  out[1 + i] = read_lds(q + 1 + i); \
  if (i == 0) { out[0] = read_lds(q); out[65] = read_lds(q + 65); } \
} \
KERNEL void buffer_lds_##P(unsigned *out, const unsigned *in) { \
  __attribute__((shared)) unsigned data[66]; \
  unsigned i = __builtin_amdgcn_workitem_id_x(); \
  LOCAL unsigned *q = (LOCAL unsigned *)data; \
  if (i == 0) { data[0] = 0x55555555; data[65] = 0x55555555; } \
  __builtin_amdgcn_s_barrier(); \
  auto src = __builtin_amdgcn_make_buffer_rsrc((void *)(in + 1), 0, 256, 0x20000); \
  __builtin_amdgcn_raw_ptr_buffer_load_lds(src, q + 1, 4, i * 4, 0, 0, P); \
  __builtin_amdgcn_s_waitcnt(0); \
  __builtin_amdgcn_s_barrier(); \
  out[1 + i] = read_lds(q + 1 + i); \
  if (i == 0) { out[0] = read_lds(q); out[65] = read_lds(q + 65); } \
} \
KERNEL void image_##P(unsigned *out, const unsigned *unused, unsigned long src, unsigned long dst) { \
  unsigned i = __builtin_amdgcn_workitem_id_x(); \
  float v = __builtin_amdgcn_image_load_2d_f32_i32(1, i + 1, 1, *(__amdgpu_texture_t CONSTANT *)src, 0, P); \
  __builtin_amdgcn_image_store_2d_f32_i32(v, 1, i + 1, 1, *(__amdgpu_texture_t CONSTANT *)dst, 0, P); \
  out[1 + i] = __builtin_bit_cast(unsigned, v); \
}
TEST(0)
TEST(1)
TEST(2)
TEST(3)
#define SCALAR(P) \
KERNEL void scalar_##P(unsigned *out, const unsigned *in) { \
  auto src = __builtin_amdgcn_make_buffer_rsrc((void *)in, 0, 264, 0x20000); \
  unsigned i = __builtin_amdgcn_workitem_id_x(); \
  unsigned v = __builtin_amdgcn_s_buffer_load_i32(src, 4, P); \
  out[1 + i] = v; \
}
SCALAR(0)
SCALAR(1)
#define ATOMIC(P) \
KERNEL void atomic_used_##P(unsigned *out, const unsigned *in) { \
  unsigned i = __builtin_amdgcn_workitem_id_x(); \
  auto dst = __builtin_amdgcn_make_buffer_rsrc(out + 1, 0, 256, 0x20000); \
  unsigned old = __builtin_amdgcn_raw_ptr_buffer_atomic_add_i32(1, dst, i * 4, 0, P); \
  out[67 + i] = old; \
} \
KERNEL void atomic_unused_##P(unsigned *out, const unsigned *in) { \
  unsigned i = __builtin_amdgcn_workitem_id_x(); \
  auto dst = __builtin_amdgcn_make_buffer_rsrc(out + 1, 0, 256, 0x20000); \
  __builtin_amdgcn_raw_ptr_buffer_atomic_add_i32(1, dst, i * 4, 0, P); \
}
ATOMIC(0)
ATOMIC(2)
