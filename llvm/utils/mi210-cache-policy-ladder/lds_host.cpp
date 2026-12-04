// MI210 LDS probe host driver (lds2.hip). Run only under ~/mi210_lock.
// CSV: kernel,wf_per_cu,source,passes_or_hops,us,ns_per_round,ns_per_16B,GBps_per_CU,GBps_chip
#include <hip/hip_runtime_api.h>
#include <cstdio>
#include <cstdlib>
#include <vector>
#include <algorithm>

static void ck(hipError_t E, const char *W) {
  if (E != hipSuccess) { std::fprintf(stderr, "HIP %s: %d %s\n", W, int(E), hipGetErrorString(E)); std::exit(1); }
}
enum { A3 = 0, A4 = 1, A2 = 2 };  // kernel argument layouts

int main(int Argc, char **Argv) {
  if (Argc != 2) return 2;
  ck(hipInit(0), "init");
  hipDeviceProp_t Prop; ck(hipGetDeviceProperties(&Prop, 0), "prop");
  std::fprintf(stderr, "%s CU=%d LDS_per_block=%zu\n", Prop.gcnArchName,
               Prop.multiProcessorCount, Prop.sharedMemPerBlock);
  hipModule_t M; ck(hipModuleLoad(&M, Argv[1]), "load");

  const unsigned CU = 104, LENCH = 1024, LENB = 4096;
  void *Out; ck(hipMalloc(&Out, CU * 8), "out");

  // Chase table, one LENCH-dword cycle per block.
  unsigned *Table; ck(hipMalloc(&Table, 1ull * CU * 8 * LENCH * 4), "table");
  {
    std::vector<unsigned> H(1ull * CU * 8 * LENCH);
    for (size_t i = 0; i < H.size(); ++i) H[i] = (unsigned)((i % LENCH) + 3u) % LENCH;
    ck(hipMemcpy(Table, H.data(), H.size() * 4, hipMemcpyHostToDevice), "copy table");
  }
  // Source: the largest need is blocks x (mask+1) x LENB bytes.
  unsigned long long SrcBytes = 1ull * CU * 8 * 64ull * LENB;
  unsigned char *Src; ck(hipMalloc(&Src, SrcBytes), "src");
  {
    std::vector<unsigned char> H(1u << 20);
    for (size_t i = 0; i < H.size(); ++i) H[i] = (unsigned char)(i * 7u + 3u);
    for (unsigned long long off = 0; off < SrcBytes; off += H.size())
      ck(hipMemcpy(Src + off, H.data(), H.size(), hipMemcpyHostToDevice), "copy src");
  }
  hipEvent_t T0, T1; ck(hipEventCreate(&T0), "e0"); ck(hipEventCreate(&T1), "e1");

  // --- correctness: does the hardware space lanes by the access size? ---
  unsigned char *Dst; ck(hipMalloc(&Dst, 1ull * CU * LENB), "dst");
  for (const char *K : {"verify_direct16", "verify_direct8", "verify_direct4", "verify_reg"}) {
    hipFunction_t F;
    if (hipModuleGetFunction(&F, M, K) != hipSuccess) { std::fprintf(stderr, "no %s\n", K); continue; }
    ck(hipMemset(Dst, 0xEE, 1ull * CU * LENB), "memset dst");
    void *V[] = {&Src, &Dst};
    ck(hipModuleLaunchKernel(F, CU, 1, 1, 64, 1, 1, 0, nullptr, V, nullptr), "vlaunch");
    ck(hipDeviceSynchronize(), "vsync");
    std::vector<unsigned char> Back(1ull * CU * LENB), Want(1ull * CU * LENB);
    ck(hipMemcpy(Back.data(), Dst, Back.size(), hipMemcpyDeviceToHost), "copy back");
    ck(hipMemcpy(Want.data(), Src, Back.size(), hipMemcpyDeviceToHost), "copy want");
    size_t Bad = 0;
    for (size_t i = 0; i < Back.size(); ++i)
      if (Back[i] != Want[i]) ++Bad;
    std::fprintf(stderr, "  roundtrip %-16s: %zu of %zu bytes wrong\n", K, Bad, Back.size());
  }

  for (const char *K : {"layout16", "layout4"}) {
    hipFunction_t F;
    if (hipModuleGetFunction(&F, M, K) != hipSuccess) continue;
    ck(hipMemset(Dst, 0, 1ull * CU * LENB), "memset layout");
    void *V[] = {&Src, &Dst};
    ck(hipModuleLaunchKernel(F, CU, 1, 1, 64, 1, 1, 0, nullptr, V, nullptr), "llaunch");
    ck(hipDeviceSynchronize(), "lsync");
    std::vector<unsigned char> Tag(1ull * CU * LENB);
    for (size_t i = 0; i < Tag.size(); ++i) Tag[i] = (unsigned char)((i / 16u) % 64u);
    ck(hipMemcpy(Src, Tag.data(), Tag.size(), hipMemcpyHostToDevice), "tag src");
    ck(hipMemset(Dst, 0, 1ull * CU * LENB), "memset dst2");
    ck(hipModuleLaunchKernel(F, 1, 1, 1, 64, 1, 1, 0, nullptr, V, nullptr), "llaunch2");
    ck(hipDeviceSynchronize(), "lsync2");
    std::vector<unsigned char> Back(1ull * CU * LENB);
    ck(hipMemcpy(Back.data(), Dst, Back.size(), hipMemcpyDeviceToHost), "l back");
    std::fprintf(stderr, "  %s LDS run-length (tag x length) for the first 512 bytes:\n    ", K);
    size_t n = 0;
    while (n < 512) {
      size_t m = n;
      while (m < 512 && Back[m] == Back[n]) ++m;
      std::fprintf(stderr, "%u x %zu  ", Back[n], m - n);
      n = m;
    }
    std::fprintf(stderr, "\n");
    std::vector<unsigned char> Want = Tag;
    // Each source CHUNK-byte chunk identifies its lane. Report the LDS offset of the
    // first few chunks and how many LDS bytes stayed zero.
    std::fprintf(stderr, "  %s: first chunk offsets:", K);
    for (int lane = 0; lane < 4; ++lane) {
      long at = -1;
      for (size_t o = 0; o + 8 <= Back.size() && at < 0; ++o)
        if (std::equal(Want.begin() + lane * 8, Want.begin() + lane * 8 + 8, Back.begin() + o))
          at = (long)o;
      std::fprintf(stderr, " lane%d->LDS %ld;", lane, at);
    }
    size_t Zero = 0;
    for (size_t o = 0; o < 1024; ++o) if (!Back[o]) ++Zero;
    std::fprintf(stderr, " zero bytes in first 1 KB = %zu\n", Zero);
  }

  std::printf("kernel,wf_per_cu,source,rounds,us,ns_per_round,ns_per_16B,GBps_per_CU,"
              "GBps_chip\n");
  std::fflush(stdout);
  struct Job {
    const char *K; unsigned WF, Mask, N, Layout, BytesPerPass; int IsLatency;
  };
  // source: mask 0 = one 4 KB slice per block (L2-resident), mask 63 = 256 KB stream
  const Job Jobs[] = {
      {"lat_lds_read", 1, 0, 20000, A3, 0, 1},
      {"lat_lds_store_read", 1, 0, 20000, A3, 0, 1},
      {"lat_fill_read", 1, 0, 2000, A4, LENB, 1},
      {"lat_fill_read", 1, 63, 2000, A4, LENB, 1},
      {"bw_lds_write", 1, 0, 4000, A2, LENB, 0},
      {"bw_lds_copy", 1, 0, 4000, A2, LENB, 0},
      {"bw_lds_copy", 4, 0, 4000, A2, LENB, 0},
      {"bw_lds_copy", 8, 0, 4000, A2, LENB, 0},
      {"bw_direct", 1, 0, 2000, A4, LENB, 0},
      {"bw_reg", 1, 0, 2000, A4, LENB, 0},
      {"bw_direct", 1, 63, 500, A4, LENB, 0},
      {"bw_reg", 1, 63, 500, A4, LENB, 0},
      {"bw_direct_glc", 1, 63, 500, A4, LENB, 0},
      {"bw_direct_slc", 1, 63, 500, A4, LENB, 0},
      {"bw_direct_both", 1, 63, 500, A4, LENB, 0},
      {"bw_direct", 4, 63, 500, A4, LENB, 0},
      {"bw_reg", 4, 63, 500, A4, LENB, 0},
      {"bw_direct", 8, 63, 500, A4, LENB, 0},
      {"bw_reg", 8, 63, 500, A4, LENB, 0},
  };
  for (const Job &J : Jobs) {
    hipFunction_t F;
    if (hipModuleGetFunction(&F, M, J.K) != hipSuccess) { std::fprintf(stderr, "no %s\n", J.K); continue; }
    unsigned Grid = CU * J.WF;
    void *P = (J.Layout == A2) ? nullptr : (J.Layout == A3 ? (void *)Table : (void *)Src);
    unsigned N = J.N, Mask = J.Mask;
    void *A3v[] = {&P, &N, &Out};
    void *A4v[] = {&P, &N, &Mask, &Out};
    void *A2v[] = {&N, &Out};
    void **A = J.Layout == A3 ? A3v : (J.Layout == A4 ? A4v : A2v);
    ck(hipModuleLaunchKernel(F, Grid, 1, 1, 64, 1, 1, 0, nullptr, A, nullptr), "warm");
    ck(hipDeviceSynchronize(), "wsync");
    float Best = 1e30f;
    for (int R = 0; R < 3; ++R) {
      ck(hipEventRecord(T0), "r0");
      ck(hipModuleLaunchKernel(F, Grid, 1, 1, 64, 1, 1, 0, nullptr, A, nullptr), "launch");
      ck(hipEventRecord(T1), "r1");
      ck(hipEventSynchronize(T1), "sync");
      float Ms = 0.f; ck(hipEventElapsedTime(&Ms, T0, T1), "el");
      if (Ms < Best) Best = Ms;
    }
    double Us = Best * 1000.0;
    double NsRound = Us * 1e3 / N;
    double Ns16 = J.BytesPerPass ? Us * 1e3 / (1.0 * N * (J.BytesPerPass / 16.0)) : 0.0;
    double GBpsCU = J.BytesPerPass ? (1.0 * N * J.BytesPerPass) / (Us * 1e3) : 0.0;
    std::printf("%s,%u,%s,%u,%.1f,%.2f,%.3f,%.1f,%.1f\n", J.K, J.WF,
                J.Mask ? "hbm" : "l2", N, Us, J.IsLatency ? NsRound : 0.0, Ns16, GBpsCU,
                GBpsCU * CU);
    std::fflush(stdout);
  }
  return 0;
}
