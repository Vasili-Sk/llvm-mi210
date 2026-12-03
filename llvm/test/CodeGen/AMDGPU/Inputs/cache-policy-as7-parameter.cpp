// Retained inherited strict-GlobalISel parameter/ABI failure.
// This is a reproducer, not a passing lit test or a GPU test.
// See llvm/docs/AMDGPUCachePolicyValidation.md.
typedef void __attribute__((address_space(3))) *L;
typedef void __attribute__((address_space(7))) *B;
template <class T> void f(T p, L q) {
  __builtin_amdgcn_load_to_lds(p, q, 4, 0, 8);
}
void g(B p, L q) { f(p, q); }
