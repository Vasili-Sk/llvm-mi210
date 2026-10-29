; Generated from asm/ck_lab/direct_lds_v2/cfg_v2_b128_mfma.cu.
; Source SHA-256: f58cf3515149e3b51cb770d23f6c94a7ae8a1037b4908ba54de10c2b8d5eae25
; Only module origin and generated HIP CUID were normalized.
source_filename = "cfg_v2_b128_mfma.cu"
target datalayout = "e-m:e-p:64:64-p1:64:64-p2:32:32-p3:32:32-p4:64:64-p5:32:32-p6:32:32-p7:160:256:256:32-p8:128:128:128:48-p9:192:256:256:32-p10:32:32-p11:32:32-p12:32:32-p13:32:32-p14:32:32-p15:32:32-i64:64-v16:16-v24:32-v32:32-v48:64-v96:128-v192:256-v256:256-v512:512-v1024:1024-v2048:2048-n32:64-S32-A5-G1-ni:7:8:9"
target triple = "amdgpu9.0a-amd-amdhsa"

@_ZZ16cfg_v2_b128_mfmaE4tile = internal unnamed_addr addrspace(3) global [6144 x i32] undef, align 1024
@__hip_cuid_b128_fixture = addrspace(1) global i8 0
@llvm.compiler.used = appending addrspace(1) global [1 x ptr] [ptr addrspacecast (ptr addrspace(1) @__hip_cuid_b128_fixture to ptr)], section "llvm.metadata"

; Function Attrs: convergent mustprogress norecurse nounwind willreturn uwtable
define protected amdgpu_kernel void @cfg_v2_b128_mfma(ptr addrspace(1) noalias nofree noundef readonly captures(none) %a.coerce, ptr addrspace(1) noalias nofree noundef readonly captures(none) %b.coerce, ptr addrspace(1) noalias nofree noundef writeonly captures(none) %operands.coerce, ptr addrspace(1) noalias nofree noundef writeonly %numeric.coerce) local_unnamed_addr #0 {
entry:
  %0 = tail call noundef i32 @llvm.amdgcn.workgroup.id.x()
  %conv = zext i32 %0 to i64
  %add.ptr.idx = shl nuw nsw i64 %conv, 16
  %add.ptr = getelementptr inbounds nuw i8, ptr addrspace(1) %a.coerce, i64 %add.ptr.idx
  %add.ptr6.idx = shl nuw nsw i64 %conv, 15
  %add.ptr6 = getelementptr inbounds nuw i8, ptr addrspace(1) %b.coerce, i64 %add.ptr6.idx
  %add.ptr10.idx = mul nuw nsw i64 %conv, 196608
  %1 = tail call noundef range(i32 0, 1024) i32 @llvm.amdgcn.workitem.id.x()
  %shr15 = lshr i32 %1, 6
  %shr21 = and i32 %1, 1020
  %and26 = and i32 %1, 3
  %2 = lshr i32 %1, 1
  %mul38 = shl nuw nsw i32 %2, 4
  %mul40 = and i32 %mul38, 8160
  %mul23 = shl nuw nsw i32 %shr21, 4
  %add27.reass = or disjoint i32 %mul23, %and26
  %idxprom = zext nneg i32 %add27.reass to i64
  %arrayidx = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom
  %3 = load <4 x i32>, ptr addrspace(1) %arrayidx, align 16, !tbaa !13
  %add.1 = shl nuw nsw i32 %shr21, 4
  %mul23.1 = or disjoint i32 %add.1, 16
  %add27.reass.1 = or disjoint i32 %mul23.1, %and26
  %idxprom.1 = zext nneg i32 %add27.reass.1 to i64
  %arrayidx.1 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom.1
  %4 = load <4 x i32>, ptr addrspace(1) %arrayidx.1, align 16, !tbaa !13
  %add.2 = shl nuw nsw i32 %shr21, 4
  %mul23.2 = or disjoint i32 %add.2, 32
  %add27.reass.2 = or disjoint i32 %mul23.2, %and26
  %idxprom.2 = zext nneg i32 %add27.reass.2 to i64
  %arrayidx.2 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom.2
  %5 = load <4 x i32>, ptr addrspace(1) %arrayidx.2, align 16, !tbaa !13
  %add.3 = shl nuw nsw i32 %1, 4
  %mul23.3 = or i32 %add.3, 48
  %add27.reass.3 = or disjoint i32 %mul23.3, %and26
  %idxprom.3 = zext nneg i32 %add27.reass.3 to i64
  %arrayidx.3 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom.3
  %6 = load <4 x i32>, ptr addrspace(1) %arrayidx.3, align 16, !tbaa !13
  %add44.reass = or disjoint i32 %mul40, %and26
  %idxprom45 = zext nneg i32 %add44.reass to i64
  %arrayidx46 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr6, i64 %idxprom45
  %7 = load <4 x i32>, ptr addrspace(1) %arrayidx46, align 16, !tbaa !13
  %add39.1 = shl nuw nsw i32 %2, 4
  %mul40.1 = or i32 %add39.1, 16
  %add44.reass.1 = or disjoint i32 %mul40.1, %and26
  %idxprom45.1 = zext nneg i32 %add44.reass.1 to i64
  %arrayidx46.1 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr6, i64 %idxprom45.1
  %8 = load <4 x i32>, ptr addrspace(1) %arrayidx46.1, align 16, !tbaa !13
  %invariant.op.1 = or disjoint i32 %and26, 4
  %add27.reass.1522 = or disjoint i32 %mul23, %invariant.op.1
  %idxprom.1523 = zext nneg i32 %add27.reass.1522 to i64
  %arrayidx.1524 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom.1523
  %9 = load <4 x i32>, ptr addrspace(1) %arrayidx.1524, align 16, !tbaa !13
  %add27.reass.1.1 = or disjoint i32 %mul23.1, %invariant.op.1
  %idxprom.1.1 = zext nneg i32 %add27.reass.1.1 to i64
  %arrayidx.1.1 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom.1.1
  %10 = load <4 x i32>, ptr addrspace(1) %arrayidx.1.1, align 16, !tbaa !13
  %add27.reass.2.1 = or disjoint i32 %mul23.2, %invariant.op.1
  %idxprom.2.1 = zext nneg i32 %add27.reass.2.1 to i64
  %arrayidx.2.1 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom.2.1
  %11 = load <4 x i32>, ptr addrspace(1) %arrayidx.2.1, align 16, !tbaa !13
  %add27.reass.3.1 = or disjoint i32 %mul23.3, %invariant.op.1
  %idxprom.3.1 = zext nneg i32 %add27.reass.3.1 to i64
  %arrayidx.3.1 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom.3.1
  %12 = load <4 x i32>, ptr addrspace(1) %arrayidx.3.1, align 16, !tbaa !13
  %add44.reass.1525 = or disjoint i32 %mul40, %invariant.op.1
  %idxprom45.1526 = zext nneg i32 %add44.reass.1525 to i64
  %arrayidx46.1527 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr6, i64 %idxprom45.1526
  %13 = load <4 x i32>, ptr addrspace(1) %arrayidx46.1527, align 16, !tbaa !13
  %add44.reass.1.1 = or disjoint i32 %mul40.1, %invariant.op.1
  %idxprom45.1.1 = zext nneg i32 %add44.reass.1.1 to i64
  %arrayidx46.1.1 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr6, i64 %idxprom45.1.1
  %14 = load <4 x i32>, ptr addrspace(1) %arrayidx46.1.1, align 16, !tbaa !13
  %add.ptr10 = getelementptr inbounds nuw i8, ptr addrspace(1) %operands.coerce, i64 %add.ptr10.idx
  %shr = lshr i32 %1, 7
  %and16 = and i32 %shr15, 1
  %and75 = shl nuw nsw i32 %1, 1
  %mul1.i = and i32 %and75, 6
  %shr.i450 = lshr i32 %1, 2
  %and3.i455 = and i32 %shr.i450, 7
  %add.ptr98.idx = shl nuw nsw i32 %shr.i450, 7
  %invariant.gep = getelementptr inbounds nuw i8, ptr addrspace(3) getelementptr inbounds nuw (i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_mfmaE4tile, i32 16384), i32 %add.ptr98.idx
  %15 = lshr i32 %1, 4
  %mul165 = and i32 %15, 2
  %and.i462 = and i32 %1, 1
  %and3.i464 = and i32 %2, 7
  %and162 = shl nuw nsw i32 %1, 6
  %16 = and i32 %and162, 1920
  %invariant.gep495 = getelementptr inbounds nuw i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_mfmaE4tile, i32 %16
  %invariant.gep503 = getelementptr inbounds nuw i8, ptr addrspace(3) getelementptr inbounds nuw (i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_mfmaE4tile, i32 16384), i32 %16
  %shr.i = lshr i32 %1, 1
  %and3.i1097 = xor i32 %shr.i, %and75
  %xor.i = shl nuw nsw i32 %and3.i1097, 4
  %.idx479 = and i32 %xor.i, 96
  %17 = getelementptr inbounds nuw i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_mfmaE4tile, i32 %.idx479
  %add.ptr77.idx = shl nuw nsw i32 %shr21, 6
  %add.ptr77 = getelementptr inbounds nuw i8, ptr addrspace(3) %17, i32 %add.ptr77.idx
  store <4 x i32> %3, ptr addrspace(3) %add.ptr77, align 32, !tbaa !13
  %shr.i.1 = lshr i32 %1, 1
  %add.i.1 = or disjoint i32 %mul1.i, 1
  %and3.i.1 = and i32 %shr.i.1, 6
  %xor.i.1 = xor i32 %and3.i.1, %add.i.1
  %.idx479.1 = shl nuw nsw i32 %xor.i.1, 4
  %18 = getelementptr inbounds nuw i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_mfmaE4tile, i32 %.idx479.1
  %add.ptr77.idx.1 = shl nuw nsw i32 %shr21, 6
  %add.ptr77.1 = getelementptr inbounds nuw i8, ptr addrspace(3) %18, i32 %add.ptr77.idx.1
  store <4 x i32> %4, ptr addrspace(3) %add.ptr77.1, align 16, !tbaa !13
  %add74.2 = lshr i32 %1, 1
  %shr.i.2 = or i32 %add74.2, 1
  %and3.i.2 = and i32 %shr.i.2, 7
  %xor.i.2 = xor i32 %and3.i.2, %mul1.i
  %.idx479.2 = shl nuw nsw i32 %xor.i.2, 4
  %19 = getelementptr inbounds nuw i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_mfmaE4tile, i32 %.idx479.2
  %add.ptr77.idx.2 = shl nuw nsw i32 %shr.i.2, 7
  %add.ptr77.2 = getelementptr inbounds nuw i8, ptr addrspace(3) %19, i32 %add.ptr77.idx.2
  store <4 x i32> %5, ptr addrspace(3) %add.ptr77.2, align 16, !tbaa !13
  %add74.3 = lshr i32 %1, 1
  %shr.i.3 = or i32 %add74.3, 1
  %and3.i.3 = and i32 %shr.i.3, 7
  %xor.i.3 = xor i32 %and3.i.3, %add.i.1
  %.idx479.3 = shl nuw nsw i32 %xor.i.3, 4
  %20 = getelementptr inbounds nuw i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_mfmaE4tile, i32 %.idx479.3
  %add.ptr77.idx.3 = shl nuw nsw i32 %shr.i.3, 7
  %add.ptr77.3 = getelementptr inbounds nuw i8, ptr addrspace(3) %20, i32 %add.ptr77.idx.3
  store <4 x i32> %6, ptr addrspace(3) %add.ptr77.3, align 32, !tbaa !13
  %xor.i456 = xor i32 %mul1.i, %and3.i455
  %.idx478 = shl nuw nsw i32 %xor.i456, 4
  %gep = getelementptr inbounds nuw i8, ptr addrspace(3) %invariant.gep, i32 %.idx478
  store <4 x i32> %7, ptr addrspace(3) %gep, align 16, !tbaa !13
  %xor.i456.1 = xor i32 %add.i.1, %and3.i455
  %.idx478.1 = shl nuw nsw i32 %xor.i456.1, 4
  %gep.1 = getelementptr inbounds nuw i8, ptr addrspace(3) %invariant.gep, i32 %.idx478.1
  store <4 x i32> %8, ptr addrspace(3) %gep.1, align 16, !tbaa !13
  %invariant.op514 = or disjoint i32 %and26, 8
  %add116.reass = or disjoint i32 %mul23, %invariant.op514
  %idxprom117 = zext nneg i32 %add116.reass to i64
  %arrayidx118 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom117
  %21 = load <4 x i32>, ptr addrspace(1) %arrayidx118, align 16, !tbaa !13
  %add116.reass.1 = or disjoint i32 %mul23.1, %invariant.op514
  %idxprom117.1 = zext nneg i32 %add116.reass.1 to i64
  %arrayidx118.1 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom117.1
  %22 = load <4 x i32>, ptr addrspace(1) %arrayidx118.1, align 16, !tbaa !13
  %add116.reass.2 = or disjoint i32 %mul23.2, %invariant.op514
  %idxprom117.2 = zext nneg i32 %add116.reass.2 to i64
  %arrayidx118.2 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom117.2
  %23 = load <4 x i32>, ptr addrspace(1) %arrayidx118.2, align 16, !tbaa !13
  %add116.reass.3 = or disjoint i32 %mul23.3, %invariant.op514
  %idxprom117.3 = zext nneg i32 %add116.reass.3 to i64
  %arrayidx118.3 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom117.3
  %24 = load <4 x i32>, ptr addrspace(1) %arrayidx118.3, align 16, !tbaa !13
  %add140.reass = or disjoint i32 %mul40, %invariant.op514
  %idxprom141 = zext nneg i32 %add140.reass to i64
  %arrayidx142 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr6, i64 %idxprom141
  %25 = load <4 x i32>, ptr addrspace(1) %arrayidx142, align 16, !tbaa !13
  %add140.reass.1 = or disjoint i32 %mul40.1, %invariant.op514
  %idxprom141.1 = zext nneg i32 %add140.reass.1 to i64
  %arrayidx142.1 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr6, i64 %idxprom141.1
  %26 = load <4 x i32>, ptr addrspace(1) %arrayidx142.1, align 16, !tbaa !13
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %mul181 = mul nuw nsw i32 %1, 12
  %mul1.i461 = shl nuw nsw i32 %mul165, 1
  %add.i463 = or disjoint i32 %mul1.i461, %and.i462
  %xor.i465 = xor i32 %add.i463, %and3.i464
  %.idx477 = shl nuw nsw i32 %xor.i465, 4
  %27 = shl nuw nsw i32 %shr, 11
  %gep496 = getelementptr inbounds nuw i8, ptr addrspace(3) %invariant.gep495, i32 %27
  %gep493 = getelementptr inbounds nuw i8, ptr addrspace(3) %gep496, i32 %.idx477
  %28 = load <4 x i32>, ptr addrspace(3) %gep493, align 16, !tbaa !13
  %idxprom185 = zext nneg i32 %mul181 to i64
  %arrayidx186 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %idxprom185
  store <4 x i32> %28, ptr addrspace(1) %arrayidx186, align 16, !tbaa !13
  %add166.1 = shl nuw nsw i32 %mul165, 1
  %mul1.i461.1 = or disjoint i32 %add166.1, %and.i462
  %add.i463.1 = or disjoint i32 %mul1.i461.1, 2
  %xor.i465.1 = xor i32 %add.i463.1, %and3.i464
  %.idx477.1 = shl nuw nsw i32 %xor.i465.1, 4
  %gep493.1 = getelementptr inbounds nuw i8, ptr addrspace(3) %gep496, i32 %.idx477.1
  %29 = load <4 x i32>, ptr addrspace(3) %gep493.1, align 16, !tbaa !13
  %30 = zext nneg i32 %mul181 to i64
  %31 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %30
  %arrayidx186.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %31, i64 16
  store <4 x i32> %29, ptr addrspace(1) %arrayidx186.1, align 16, !tbaa !13
  %add160.1 = shl nuw nsw i32 %shr, 11
  %32 = getelementptr inbounds nuw i8, ptr addrspace(3) %invariant.gep495, i32 %add160.1
  %gep496.1 = getelementptr inbounds nuw i8, ptr addrspace(3) %32, i32 4096
  %gep493.1528 = getelementptr inbounds nuw i8, ptr addrspace(3) %gep496.1, i32 %.idx477
  %33 = load <4 x i32>, ptr addrspace(3) %gep493.1528, align 16, !tbaa !13
  %34 = zext nneg i32 %mul181 to i64
  %35 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %34
  %arrayidx186.1530 = getelementptr inbounds nuw i8, ptr addrspace(1) %35, i64 32
  store <4 x i32> %33, ptr addrspace(1) %arrayidx186.1530, align 16, !tbaa !13
  %gep493.1.1 = getelementptr inbounds nuw i8, ptr addrspace(3) %gep496.1, i32 %.idx477.1
  %36 = load <4 x i32>, ptr addrspace(3) %gep493.1.1, align 16, !tbaa !13
  %37 = zext nneg i32 %mul181 to i64
  %38 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %37
  %arrayidx186.1.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %38, i64 48
  store <4 x i32> %36, ptr addrspace(1) %arrayidx186.1.1, align 16, !tbaa !13
  %add160.2 = shl nuw nsw i32 %shr, 11
  %39 = getelementptr inbounds nuw i8, ptr addrspace(3) %invariant.gep495, i32 %add160.2
  %gep496.2 = getelementptr inbounds nuw i8, ptr addrspace(3) %39, i32 8192
  %gep493.2 = getelementptr inbounds nuw i8, ptr addrspace(3) %gep496.2, i32 %.idx477
  %40 = load <4 x i32>, ptr addrspace(3) %gep493.2, align 16, !tbaa !13
  %41 = zext nneg i32 %mul181 to i64
  %42 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %41
  %arrayidx186.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %42, i64 64
  store <4 x i32> %40, ptr addrspace(1) %arrayidx186.2, align 16, !tbaa !13
  %gep493.1.2 = getelementptr inbounds nuw i8, ptr addrspace(3) %gep496.2, i32 %.idx477.1
  %43 = load <4 x i32>, ptr addrspace(3) %gep493.1.2, align 16, !tbaa !13
  %44 = zext nneg i32 %mul181 to i64
  %45 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %44
  %arrayidx186.1.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %45, i64 80
  store <4 x i32> %43, ptr addrspace(1) %arrayidx186.1.2, align 16, !tbaa !13
  %add160.3 = shl nuw nsw i32 %shr, 11
  %46 = getelementptr inbounds nuw i8, ptr addrspace(3) %invariant.gep495, i32 %add160.3
  %gep496.3 = getelementptr inbounds nuw i8, ptr addrspace(3) %46, i32 12288
  %gep493.3 = getelementptr inbounds nuw i8, ptr addrspace(3) %gep496.3, i32 %.idx477
  %47 = load <4 x i32>, ptr addrspace(3) %gep493.3, align 16, !tbaa !13
  %48 = zext nneg i32 %mul181 to i64
  %49 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %48
  %arrayidx186.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %49, i64 96
  store <4 x i32> %47, ptr addrspace(1) %arrayidx186.3, align 16, !tbaa !13
  %gep493.1.3 = getelementptr inbounds nuw i8, ptr addrspace(3) %gep496.3, i32 %.idx477.1
  %50 = load <4 x i32>, ptr addrspace(3) %gep493.1.3, align 16, !tbaa !13
  %51 = zext nneg i32 %mul181 to i64
  %52 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %51
  %arrayidx186.1.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %52, i64 112
  store <4 x i32> %50, ptr addrspace(1) %arrayidx186.1.3, align 16, !tbaa !13
  %53 = shl nuw nsw i32 %and16, 11
  %gep504 = getelementptr inbounds nuw i8, ptr addrspace(3) %invariant.gep503, i32 %53
  %gep501 = getelementptr inbounds nuw i8, ptr addrspace(3) %gep504, i32 %.idx477
  %54 = load <4 x i32>, ptr addrspace(3) %gep501, align 16, !tbaa !13
  %55 = zext nneg i32 %mul181 to i64
  %56 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %55
  %arrayidx230 = getelementptr inbounds nuw i8, ptr addrspace(1) %56, i64 128
  store <4 x i32> %54, ptr addrspace(1) %arrayidx230, align 16, !tbaa !13
  %gep501.1 = getelementptr inbounds nuw i8, ptr addrspace(3) %gep504, i32 %.idx477.1
  %57 = load <4 x i32>, ptr addrspace(3) %gep501.1, align 16, !tbaa !13
  %58 = zext nneg i32 %mul181 to i64
  %59 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %58
  %arrayidx230.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %59, i64 144
  store <4 x i32> %57, ptr addrspace(1) %arrayidx230.1, align 16, !tbaa !13
  %add203.1 = shl nuw nsw i32 %and16, 11
  %60 = getelementptr inbounds nuw i8, ptr addrspace(3) %invariant.gep503, i32 %add203.1
  %gep504.1 = getelementptr inbounds nuw i8, ptr addrspace(3) %60, i32 4096
  %gep501.1531 = getelementptr inbounds nuw i8, ptr addrspace(3) %gep504.1, i32 %.idx477
  %61 = load <4 x i32>, ptr addrspace(3) %gep501.1531, align 16, !tbaa !13
  %62 = zext nneg i32 %mul181 to i64
  %63 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %62
  %arrayidx230.1533 = getelementptr inbounds nuw i8, ptr addrspace(1) %63, i64 160
  store <4 x i32> %61, ptr addrspace(1) %arrayidx230.1533, align 16, !tbaa !13
  %gep501.1.1 = getelementptr inbounds nuw i8, ptr addrspace(3) %gep504.1, i32 %.idx477.1
  %64 = load <4 x i32>, ptr addrspace(3) %gep501.1.1, align 16, !tbaa !13
  %65 = zext nneg i32 %mul181 to i64
  %66 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %65
  %arrayidx230.1.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %66, i64 176
  store <4 x i32> %64, ptr addrspace(1) %arrayidx230.1.1, align 16, !tbaa !13
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %vecext = extractelement <4 x i32> %28, i64 0
  %vecext264 = extractelement <4 x i32> %54, i64 0
  %67 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext, i32 %vecext264, <16 x i32> zeroinitializer, i32 0, i32 0, i32 0)
  %vecext.1 = extractelement <4 x i32> %28, i64 1
  %vecext264.1 = extractelement <4 x i32> %54, i64 1
  %68 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1, i32 %vecext264.1, <16 x i32> %67, i32 0, i32 0, i32 0)
  %vecext.2 = extractelement <4 x i32> %28, i64 2
  %vecext264.2 = extractelement <4 x i32> %54, i64 2
  %69 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2, i32 %vecext264.2, <16 x i32> %68, i32 0, i32 0, i32 0)
  %vecext.3 = extractelement <4 x i32> %28, i64 3
  %vecext264.3 = extractelement <4 x i32> %54, i64 3
  %70 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3, i32 %vecext264.3, <16 x i32> %69, i32 0, i32 0, i32 0)
  %vecext.1534 = extractelement <4 x i32> %29, i64 0
  %vecext264.1535 = extractelement <4 x i32> %57, i64 0
  %71 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534, i32 %vecext264.1535, <16 x i32> %70, i32 0, i32 0, i32 0)
  %vecext.1.1 = extractelement <4 x i32> %29, i64 1
  %vecext264.1.1 = extractelement <4 x i32> %57, i64 1
  %72 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1, i32 %vecext264.1.1, <16 x i32> %71, i32 0, i32 0, i32 0)
  %vecext.2.1 = extractelement <4 x i32> %29, i64 2
  %vecext264.2.1 = extractelement <4 x i32> %57, i64 2
  %73 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1, i32 %vecext264.2.1, <16 x i32> %72, i32 0, i32 0, i32 0)
  %vecext.3.1 = extractelement <4 x i32> %29, i64 3
  %vecext264.3.1 = extractelement <4 x i32> %57, i64 3
  %74 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1, i32 %vecext264.3.1, <16 x i32> %73, i32 0, i32 0, i32 0)
  %vecext264.1537 = extractelement <4 x i32> %61, i64 0
  %75 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext, i32 %vecext264.1537, <16 x i32> zeroinitializer, i32 0, i32 0, i32 0)
  %vecext264.1.1539 = extractelement <4 x i32> %61, i64 1
  %76 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1, i32 %vecext264.1.1539, <16 x i32> %75, i32 0, i32 0, i32 0)
  %vecext264.2.1541 = extractelement <4 x i32> %61, i64 2
  %77 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2, i32 %vecext264.2.1541, <16 x i32> %76, i32 0, i32 0, i32 0)
  %vecext264.3.1543 = extractelement <4 x i32> %61, i64 3
  %78 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3, i32 %vecext264.3.1543, <16 x i32> %77, i32 0, i32 0, i32 0)
  %vecext264.1535.1 = extractelement <4 x i32> %64, i64 0
  %79 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534, i32 %vecext264.1535.1, <16 x i32> %78, i32 0, i32 0, i32 0)
  %vecext264.1.1.1 = extractelement <4 x i32> %64, i64 1
  %80 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1, i32 %vecext264.1.1.1, <16 x i32> %79, i32 0, i32 0, i32 0)
  %vecext264.2.1.1 = extractelement <4 x i32> %64, i64 2
  %81 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1, i32 %vecext264.2.1.1, <16 x i32> %80, i32 0, i32 0, i32 0)
  %vecext264.3.1.1 = extractelement <4 x i32> %64, i64 3
  %82 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1, i32 %vecext264.3.1.1, <16 x i32> %81, i32 0, i32 0, i32 0)
  %vecext.1547 = extractelement <4 x i32> %33, i64 0
  %83 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1547, i32 %vecext264, <16 x i32> zeroinitializer, i32 0, i32 0, i32 0)
  %vecext.1.1549 = extractelement <4 x i32> %33, i64 1
  %84 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1549, i32 %vecext264.1, <16 x i32> %83, i32 0, i32 0, i32 0)
  %vecext.2.1551 = extractelement <4 x i32> %33, i64 2
  %85 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1551, i32 %vecext264.2, <16 x i32> %84, i32 0, i32 0, i32 0)
  %vecext.3.1553 = extractelement <4 x i32> %33, i64 3
  %86 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1553, i32 %vecext264.3, <16 x i32> %85, i32 0, i32 0, i32 0)
  %vecext.1534.1558 = extractelement <4 x i32> %36, i64 0
  %87 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.1558, i32 %vecext264.1535, <16 x i32> %86, i32 0, i32 0, i32 0)
  %vecext.1.1.1560 = extractelement <4 x i32> %36, i64 1
  %88 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1560, i32 %vecext264.1.1, <16 x i32> %87, i32 0, i32 0, i32 0)
  %vecext.2.1.1562 = extractelement <4 x i32> %36, i64 2
  %89 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1562, i32 %vecext264.2.1, <16 x i32> %88, i32 0, i32 0, i32 0)
  %vecext.3.1.1564 = extractelement <4 x i32> %36, i64 3
  %90 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1564, i32 %vecext264.3.1, <16 x i32> %89, i32 0, i32 0, i32 0)
  %91 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1547, i32 %vecext264.1537, <16 x i32> zeroinitializer, i32 0, i32 0, i32 0)
  %92 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1549, i32 %vecext264.1.1539, <16 x i32> %91, i32 0, i32 0, i32 0)
  %93 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1551, i32 %vecext264.2.1541, <16 x i32> %92, i32 0, i32 0, i32 0)
  %94 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1553, i32 %vecext264.3.1543, <16 x i32> %93, i32 0, i32 0, i32 0)
  %95 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.1558, i32 %vecext264.1535.1, <16 x i32> %94, i32 0, i32 0, i32 0)
  %96 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1560, i32 %vecext264.1.1.1, <16 x i32> %95, i32 0, i32 0, i32 0)
  %97 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1562, i32 %vecext264.2.1.1, <16 x i32> %96, i32 0, i32 0, i32 0)
  %98 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1564, i32 %vecext264.3.1.1, <16 x i32> %97, i32 0, i32 0, i32 0)
  %vecext.2567 = extractelement <4 x i32> %40, i64 0
  %99 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2567, i32 %vecext264, <16 x i32> zeroinitializer, i32 0, i32 0, i32 0)
  %vecext.1.2 = extractelement <4 x i32> %40, i64 1
  %100 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2, i32 %vecext264.1, <16 x i32> %99, i32 0, i32 0, i32 0)
  %vecext.2.2 = extractelement <4 x i32> %40, i64 2
  %101 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2, i32 %vecext264.2, <16 x i32> %100, i32 0, i32 0, i32 0)
  %vecext.3.2 = extractelement <4 x i32> %40, i64 3
  %102 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2, i32 %vecext264.3, <16 x i32> %101, i32 0, i32 0, i32 0)
  %vecext.1534.2 = extractelement <4 x i32> %43, i64 0
  %103 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.2, i32 %vecext264.1535, <16 x i32> %102, i32 0, i32 0, i32 0)
  %vecext.1.1.2 = extractelement <4 x i32> %43, i64 1
  %104 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2, i32 %vecext264.1.1, <16 x i32> %103, i32 0, i32 0, i32 0)
  %vecext.2.1.2 = extractelement <4 x i32> %43, i64 2
  %105 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2, i32 %vecext264.2.1, <16 x i32> %104, i32 0, i32 0, i32 0)
  %vecext.3.1.2 = extractelement <4 x i32> %43, i64 3
  %106 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2, i32 %vecext264.3.1, <16 x i32> %105, i32 0, i32 0, i32 0)
  %107 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2567, i32 %vecext264.1537, <16 x i32> zeroinitializer, i32 0, i32 0, i32 0)
  %108 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2, i32 %vecext264.1.1539, <16 x i32> %107, i32 0, i32 0, i32 0)
  %109 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2, i32 %vecext264.2.1541, <16 x i32> %108, i32 0, i32 0, i32 0)
  %110 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2, i32 %vecext264.3.1543, <16 x i32> %109, i32 0, i32 0, i32 0)
  %111 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.2, i32 %vecext264.1535.1, <16 x i32> %110, i32 0, i32 0, i32 0)
  %112 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2, i32 %vecext264.1.1.1, <16 x i32> %111, i32 0, i32 0, i32 0)
  %113 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2, i32 %vecext264.2.1.1, <16 x i32> %112, i32 0, i32 0, i32 0)
  %114 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2, i32 %vecext264.3.1.1, <16 x i32> %113, i32 0, i32 0, i32 0)
  %vecext.3569 = extractelement <4 x i32> %47, i64 0
  %115 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3569, i32 %vecext264, <16 x i32> zeroinitializer, i32 0, i32 0, i32 0)
  %vecext.1.3 = extractelement <4 x i32> %47, i64 1
  %116 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3, i32 %vecext264.1, <16 x i32> %115, i32 0, i32 0, i32 0)
  %vecext.2.3 = extractelement <4 x i32> %47, i64 2
  %117 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3, i32 %vecext264.2, <16 x i32> %116, i32 0, i32 0, i32 0)
  %vecext.3.3 = extractelement <4 x i32> %47, i64 3
  %118 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3, i32 %vecext264.3, <16 x i32> %117, i32 0, i32 0, i32 0)
  %vecext.1534.3 = extractelement <4 x i32> %50, i64 0
  %119 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.3, i32 %vecext264.1535, <16 x i32> %118, i32 0, i32 0, i32 0)
  %vecext.1.1.3 = extractelement <4 x i32> %50, i64 1
  %120 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3, i32 %vecext264.1.1, <16 x i32> %119, i32 0, i32 0, i32 0)
  %vecext.2.1.3 = extractelement <4 x i32> %50, i64 2
  %121 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3, i32 %vecext264.2.1, <16 x i32> %120, i32 0, i32 0, i32 0)
  %vecext.3.1.3 = extractelement <4 x i32> %50, i64 3
  %122 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3, i32 %vecext264.3.1, <16 x i32> %121, i32 0, i32 0, i32 0)
  %123 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3569, i32 %vecext264.1537, <16 x i32> zeroinitializer, i32 0, i32 0, i32 0)
  %124 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3, i32 %vecext264.1.1539, <16 x i32> %123, i32 0, i32 0, i32 0)
  %125 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3, i32 %vecext264.2.1541, <16 x i32> %124, i32 0, i32 0, i32 0)
  %126 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3, i32 %vecext264.3.1543, <16 x i32> %125, i32 0, i32 0, i32 0)
  %127 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.3, i32 %vecext264.1535.1, <16 x i32> %126, i32 0, i32 0, i32 0)
  %128 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3, i32 %vecext264.1.1.1, <16 x i32> %127, i32 0, i32 0, i32 0)
  %129 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3, i32 %vecext264.2.1.1, <16 x i32> %128, i32 0, i32 0, i32 0)
  %130 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3, i32 %vecext264.3.1.1, <16 x i32> %129, i32 0, i32 0, i32 0)
  store <4 x i32> %9, ptr addrspace(3) %add.ptr77, align 32, !tbaa !13
  store <4 x i32> %10, ptr addrspace(3) %add.ptr77.1, align 16, !tbaa !13
  store <4 x i32> %11, ptr addrspace(3) %add.ptr77.2, align 16, !tbaa !13
  store <4 x i32> %12, ptr addrspace(3) %add.ptr77.3, align 32, !tbaa !13
  store <4 x i32> %13, ptr addrspace(3) %gep, align 16, !tbaa !13
  store <4 x i32> %14, ptr addrspace(3) %gep.1, align 16, !tbaa !13
  %invariant.op486.reass.1 = or disjoint i32 %and26, 12
  %add116.reass.1581 = or disjoint i32 %mul23, %invariant.op486.reass.1
  %idxprom117.1582 = zext nneg i32 %add116.reass.1581 to i64
  %arrayidx118.1583 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom117.1582
  %131 = load <4 x i32>, ptr addrspace(1) %arrayidx118.1583, align 16, !tbaa !13
  %add116.reass.1.1 = or disjoint i32 %mul23.1, %invariant.op486.reass.1
  %idxprom117.1.1 = zext nneg i32 %add116.reass.1.1 to i64
  %arrayidx118.1.1 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom117.1.1
  %132 = load <4 x i32>, ptr addrspace(1) %arrayidx118.1.1, align 16, !tbaa !13
  %add116.reass.2.1 = or disjoint i32 %mul23.2, %invariant.op486.reass.1
  %idxprom117.2.1 = zext nneg i32 %add116.reass.2.1 to i64
  %arrayidx118.2.1 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom117.2.1
  %133 = load <4 x i32>, ptr addrspace(1) %arrayidx118.2.1, align 16, !tbaa !13
  %add116.reass.3.1 = or disjoint i32 %mul23.3, %invariant.op486.reass.1
  %idxprom117.3.1 = zext nneg i32 %add116.reass.3.1 to i64
  %arrayidx118.3.1 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom117.3.1
  %134 = load <4 x i32>, ptr addrspace(1) %arrayidx118.3.1, align 16, !tbaa !13
  %add140.reass.1585 = or disjoint i32 %mul40, %invariant.op486.reass.1
  %idxprom141.1586 = zext nneg i32 %add140.reass.1585 to i64
  %arrayidx142.1587 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr6, i64 %idxprom141.1586
  %135 = load <4 x i32>, ptr addrspace(1) %arrayidx142.1587, align 16, !tbaa !13
  %add140.reass.1.1 = or disjoint i32 %mul40.1, %invariant.op486.reass.1
  %idxprom141.1.1 = zext nneg i32 %add140.reass.1.1 to i64
  %arrayidx142.1.1 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr6, i64 %idxprom141.1.1
  %136 = load <4 x i32>, ptr addrspace(1) %arrayidx142.1.1, align 16, !tbaa !13
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %137 = mul nuw nsw i32 %1, 12
  %138 = load <4 x i32>, ptr addrspace(3) %gep493, align 16, !tbaa !13
  %139 = zext nneg i32 %137 to i64
  %140 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %139
  %arrayidx186.1595 = getelementptr inbounds nuw i8, ptr addrspace(1) %140, i64 49152
  store <4 x i32> %138, ptr addrspace(1) %arrayidx186.1595, align 16, !tbaa !13
  %141 = load <4 x i32>, ptr addrspace(3) %gep493.1, align 16, !tbaa !13
  %142 = zext nneg i32 %137 to i64
  %143 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %142
  %arrayidx186.1.1605 = getelementptr inbounds nuw i8, ptr addrspace(1) %143, i64 49168
  store <4 x i32> %141, ptr addrspace(1) %arrayidx186.1.1605, align 16, !tbaa !13
  %144 = load <4 x i32>, ptr addrspace(3) %gep493.1528, align 16, !tbaa !13
  %145 = zext nneg i32 %137 to i64
  %146 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %145
  %arrayidx186.1530.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %146, i64 49184
  store <4 x i32> %144, ptr addrspace(1) %arrayidx186.1530.1, align 16, !tbaa !13
  %147 = load <4 x i32>, ptr addrspace(3) %gep493.1.1, align 16, !tbaa !13
  %148 = zext nneg i32 %137 to i64
  %149 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %148
  %arrayidx186.1.1.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %149, i64 49200
  store <4 x i32> %147, ptr addrspace(1) %arrayidx186.1.1.1, align 16, !tbaa !13
  %150 = load <4 x i32>, ptr addrspace(3) %gep493.2, align 16, !tbaa !13
  %151 = zext nneg i32 %137 to i64
  %152 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %151
  %arrayidx186.2.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %152, i64 49216
  store <4 x i32> %150, ptr addrspace(1) %arrayidx186.2.1, align 16, !tbaa !13
  %153 = load <4 x i32>, ptr addrspace(3) %gep493.1.2, align 16, !tbaa !13
  %154 = zext nneg i32 %137 to i64
  %155 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %154
  %arrayidx186.1.2.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %155, i64 49232
  store <4 x i32> %153, ptr addrspace(1) %arrayidx186.1.2.1, align 16, !tbaa !13
  %156 = load <4 x i32>, ptr addrspace(3) %gep493.3, align 16, !tbaa !13
  %157 = zext nneg i32 %137 to i64
  %158 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %157
  %arrayidx186.3.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %158, i64 49248
  store <4 x i32> %156, ptr addrspace(1) %arrayidx186.3.1, align 16, !tbaa !13
  %159 = load <4 x i32>, ptr addrspace(3) %gep493.1.3, align 16, !tbaa !13
  %160 = zext nneg i32 %137 to i64
  %161 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %160
  %arrayidx186.1.3.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %161, i64 49264
  store <4 x i32> %159, ptr addrspace(1) %arrayidx186.1.3.1, align 16, !tbaa !13
  %162 = load <4 x i32>, ptr addrspace(3) %gep501, align 16, !tbaa !13
  %163 = zext nneg i32 %137 to i64
  %164 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %163
  %arrayidx230.1614 = getelementptr inbounds nuw i8, ptr addrspace(1) %164, i64 49280
  store <4 x i32> %162, ptr addrspace(1) %arrayidx230.1614, align 16, !tbaa !13
  %165 = load <4 x i32>, ptr addrspace(3) %gep501.1, align 16, !tbaa !13
  %166 = zext nneg i32 %137 to i64
  %167 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %166
  %arrayidx230.1.1624 = getelementptr inbounds nuw i8, ptr addrspace(1) %167, i64 49296
  store <4 x i32> %165, ptr addrspace(1) %arrayidx230.1.1624, align 16, !tbaa !13
  %168 = load <4 x i32>, ptr addrspace(3) %gep501.1531, align 16, !tbaa !13
  %169 = zext nneg i32 %137 to i64
  %170 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %169
  %arrayidx230.1533.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %170, i64 49312
  store <4 x i32> %168, ptr addrspace(1) %arrayidx230.1533.1, align 16, !tbaa !13
  %171 = load <4 x i32>, ptr addrspace(3) %gep501.1.1, align 16, !tbaa !13
  %172 = zext nneg i32 %137 to i64
  %173 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %172
  %arrayidx230.1.1.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %173, i64 49328
  store <4 x i32> %171, ptr addrspace(1) %arrayidx230.1.1.1, align 16, !tbaa !13
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %vecext.1629 = extractelement <4 x i32> %138, i64 0
  %vecext264.1630 = extractelement <4 x i32> %162, i64 0
  %174 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1629, i32 %vecext264.1630, <16 x i32> %74, i32 0, i32 0, i32 0)
  %vecext.1.1631 = extractelement <4 x i32> %138, i64 1
  %vecext264.1.1632 = extractelement <4 x i32> %162, i64 1
  %175 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1631, i32 %vecext264.1.1632, <16 x i32> %174, i32 0, i32 0, i32 0)
  %vecext.2.1633 = extractelement <4 x i32> %138, i64 2
  %vecext264.2.1634 = extractelement <4 x i32> %162, i64 2
  %176 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1633, i32 %vecext264.2.1634, <16 x i32> %175, i32 0, i32 0, i32 0)
  %vecext.3.1635 = extractelement <4 x i32> %138, i64 3
  %vecext264.3.1636 = extractelement <4 x i32> %162, i64 3
  %177 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1635, i32 %vecext264.3.1636, <16 x i32> %176, i32 0, i32 0, i32 0)
  %vecext.1534.1640 = extractelement <4 x i32> %141, i64 0
  %vecext264.1535.1641 = extractelement <4 x i32> %165, i64 0
  %178 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.1640, i32 %vecext264.1535.1641, <16 x i32> %177, i32 0, i32 0, i32 0)
  %vecext.1.1.1642 = extractelement <4 x i32> %141, i64 1
  %vecext264.1.1.1643 = extractelement <4 x i32> %165, i64 1
  %179 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1642, i32 %vecext264.1.1.1643, <16 x i32> %178, i32 0, i32 0, i32 0)
  %vecext.2.1.1644 = extractelement <4 x i32> %141, i64 2
  %vecext264.2.1.1645 = extractelement <4 x i32> %165, i64 2
  %180 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1644, i32 %vecext264.2.1.1645, <16 x i32> %179, i32 0, i32 0, i32 0)
  %vecext.3.1.1646 = extractelement <4 x i32> %141, i64 3
  %vecext264.3.1.1647 = extractelement <4 x i32> %165, i64 3
  %181 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1646, i32 %vecext264.3.1.1647, <16 x i32> %180, i32 0, i32 0, i32 0)
  %vecext264.1537.1654 = extractelement <4 x i32> %168, i64 0
  %182 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1629, i32 %vecext264.1537.1654, <16 x i32> %82, i32 0, i32 0, i32 0)
  %vecext264.1.1539.1656 = extractelement <4 x i32> %168, i64 1
  %183 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1631, i32 %vecext264.1.1539.1656, <16 x i32> %182, i32 0, i32 0, i32 0)
  %vecext264.2.1541.1658 = extractelement <4 x i32> %168, i64 2
  %184 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1633, i32 %vecext264.2.1541.1658, <16 x i32> %183, i32 0, i32 0, i32 0)
  %vecext264.3.1543.1660 = extractelement <4 x i32> %168, i64 3
  %185 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1635, i32 %vecext264.3.1543.1660, <16 x i32> %184, i32 0, i32 0, i32 0)
  %vecext264.1535.1.1665 = extractelement <4 x i32> %171, i64 0
  %186 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.1640, i32 %vecext264.1535.1.1665, <16 x i32> %185, i32 0, i32 0, i32 0)
  %vecext264.1.1.1.1667 = extractelement <4 x i32> %171, i64 1
  %187 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1642, i32 %vecext264.1.1.1.1667, <16 x i32> %186, i32 0, i32 0, i32 0)
  %vecext264.2.1.1.1669 = extractelement <4 x i32> %171, i64 2
  %188 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1644, i32 %vecext264.2.1.1.1669, <16 x i32> %187, i32 0, i32 0, i32 0)
  %vecext264.3.1.1.1671 = extractelement <4 x i32> %171, i64 3
  %189 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1646, i32 %vecext264.3.1.1.1671, <16 x i32> %188, i32 0, i32 0, i32 0)
  %vecext.1547.1 = extractelement <4 x i32> %144, i64 0
  %190 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1547.1, i32 %vecext264.1630, <16 x i32> %90, i32 0, i32 0, i32 0)
  %vecext.1.1549.1 = extractelement <4 x i32> %144, i64 1
  %191 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1549.1, i32 %vecext264.1.1632, <16 x i32> %190, i32 0, i32 0, i32 0)
  %vecext.2.1551.1 = extractelement <4 x i32> %144, i64 2
  %192 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1551.1, i32 %vecext264.2.1634, <16 x i32> %191, i32 0, i32 0, i32 0)
  %vecext.3.1553.1 = extractelement <4 x i32> %144, i64 3
  %193 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1553.1, i32 %vecext264.3.1636, <16 x i32> %192, i32 0, i32 0, i32 0)
  %vecext.1534.1558.1 = extractelement <4 x i32> %147, i64 0
  %194 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.1558.1, i32 %vecext264.1535.1641, <16 x i32> %193, i32 0, i32 0, i32 0)
  %vecext.1.1.1560.1 = extractelement <4 x i32> %147, i64 1
  %195 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1560.1, i32 %vecext264.1.1.1643, <16 x i32> %194, i32 0, i32 0, i32 0)
  %vecext.2.1.1562.1 = extractelement <4 x i32> %147, i64 2
  %196 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1562.1, i32 %vecext264.2.1.1645, <16 x i32> %195, i32 0, i32 0, i32 0)
  %vecext.3.1.1564.1 = extractelement <4 x i32> %147, i64 3
  %197 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1564.1, i32 %vecext264.3.1.1647, <16 x i32> %196, i32 0, i32 0, i32 0)
  %198 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1547.1, i32 %vecext264.1537.1654, <16 x i32> %98, i32 0, i32 0, i32 0)
  %199 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1549.1, i32 %vecext264.1.1539.1656, <16 x i32> %198, i32 0, i32 0, i32 0)
  %200 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1551.1, i32 %vecext264.2.1541.1658, <16 x i32> %199, i32 0, i32 0, i32 0)
  %201 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1553.1, i32 %vecext264.3.1543.1660, <16 x i32> %200, i32 0, i32 0, i32 0)
  %202 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.1558.1, i32 %vecext264.1535.1.1665, <16 x i32> %201, i32 0, i32 0, i32 0)
  %203 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1560.1, i32 %vecext264.1.1.1.1667, <16 x i32> %202, i32 0, i32 0, i32 0)
  %204 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1562.1, i32 %vecext264.2.1.1.1669, <16 x i32> %203, i32 0, i32 0, i32 0)
  %205 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1564.1, i32 %vecext264.3.1.1.1671, <16 x i32> %204, i32 0, i32 0, i32 0)
  %vecext.2567.1 = extractelement <4 x i32> %150, i64 0
  %206 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2567.1, i32 %vecext264.1630, <16 x i32> %106, i32 0, i32 0, i32 0)
  %vecext.1.2.1 = extractelement <4 x i32> %150, i64 1
  %207 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2.1, i32 %vecext264.1.1632, <16 x i32> %206, i32 0, i32 0, i32 0)
  %vecext.2.2.1 = extractelement <4 x i32> %150, i64 2
  %208 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2.1, i32 %vecext264.2.1634, <16 x i32> %207, i32 0, i32 0, i32 0)
  %vecext.3.2.1 = extractelement <4 x i32> %150, i64 3
  %209 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2.1, i32 %vecext264.3.1636, <16 x i32> %208, i32 0, i32 0, i32 0)
  %vecext.1534.2.1 = extractelement <4 x i32> %153, i64 0
  %210 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.2.1, i32 %vecext264.1535.1641, <16 x i32> %209, i32 0, i32 0, i32 0)
  %vecext.1.1.2.1 = extractelement <4 x i32> %153, i64 1
  %211 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2.1, i32 %vecext264.1.1.1643, <16 x i32> %210, i32 0, i32 0, i32 0)
  %vecext.2.1.2.1 = extractelement <4 x i32> %153, i64 2
  %212 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2.1, i32 %vecext264.2.1.1645, <16 x i32> %211, i32 0, i32 0, i32 0)
  %vecext.3.1.2.1 = extractelement <4 x i32> %153, i64 3
  %213 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2.1, i32 %vecext264.3.1.1647, <16 x i32> %212, i32 0, i32 0, i32 0)
  %214 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2567.1, i32 %vecext264.1537.1654, <16 x i32> %114, i32 0, i32 0, i32 0)
  %215 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2.1, i32 %vecext264.1.1539.1656, <16 x i32> %214, i32 0, i32 0, i32 0)
  %216 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2.1, i32 %vecext264.2.1541.1658, <16 x i32> %215, i32 0, i32 0, i32 0)
  %217 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2.1, i32 %vecext264.3.1543.1660, <16 x i32> %216, i32 0, i32 0, i32 0)
  %218 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.2.1, i32 %vecext264.1535.1.1665, <16 x i32> %217, i32 0, i32 0, i32 0)
  %219 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2.1, i32 %vecext264.1.1.1.1667, <16 x i32> %218, i32 0, i32 0, i32 0)
  %220 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2.1, i32 %vecext264.2.1.1.1669, <16 x i32> %219, i32 0, i32 0, i32 0)
  %221 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2.1, i32 %vecext264.3.1.1.1671, <16 x i32> %220, i32 0, i32 0, i32 0)
  %vecext.3569.1 = extractelement <4 x i32> %156, i64 0
  %222 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3569.1, i32 %vecext264.1630, <16 x i32> %122, i32 0, i32 0, i32 0)
  %vecext.1.3.1 = extractelement <4 x i32> %156, i64 1
  %223 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3.1, i32 %vecext264.1.1632, <16 x i32> %222, i32 0, i32 0, i32 0)
  %vecext.2.3.1 = extractelement <4 x i32> %156, i64 2
  %224 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3.1, i32 %vecext264.2.1634, <16 x i32> %223, i32 0, i32 0, i32 0)
  %vecext.3.3.1 = extractelement <4 x i32> %156, i64 3
  %225 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3.1, i32 %vecext264.3.1636, <16 x i32> %224, i32 0, i32 0, i32 0)
  %vecext.1534.3.1 = extractelement <4 x i32> %159, i64 0
  %226 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.3.1, i32 %vecext264.1535.1641, <16 x i32> %225, i32 0, i32 0, i32 0)
  %vecext.1.1.3.1 = extractelement <4 x i32> %159, i64 1
  %227 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3.1, i32 %vecext264.1.1.1643, <16 x i32> %226, i32 0, i32 0, i32 0)
  %vecext.2.1.3.1 = extractelement <4 x i32> %159, i64 2
  %228 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3.1, i32 %vecext264.2.1.1645, <16 x i32> %227, i32 0, i32 0, i32 0)
  %vecext.3.1.3.1 = extractelement <4 x i32> %159, i64 3
  %229 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3.1, i32 %vecext264.3.1.1647, <16 x i32> %228, i32 0, i32 0, i32 0)
  %230 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3569.1, i32 %vecext264.1537.1654, <16 x i32> %130, i32 0, i32 0, i32 0)
  %231 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3.1, i32 %vecext264.1.1539.1656, <16 x i32> %230, i32 0, i32 0, i32 0)
  %232 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3.1, i32 %vecext264.2.1541.1658, <16 x i32> %231, i32 0, i32 0, i32 0)
  %233 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3.1, i32 %vecext264.3.1543.1660, <16 x i32> %232, i32 0, i32 0, i32 0)
  %234 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.3.1, i32 %vecext264.1535.1.1665, <16 x i32> %233, i32 0, i32 0, i32 0)
  %235 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3.1, i32 %vecext264.1.1.1.1667, <16 x i32> %234, i32 0, i32 0, i32 0)
  %236 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3.1, i32 %vecext264.2.1.1.1669, <16 x i32> %235, i32 0, i32 0, i32 0)
  %237 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3.1, i32 %vecext264.3.1.1.1671, <16 x i32> %236, i32 0, i32 0, i32 0)
  store <4 x i32> %21, ptr addrspace(3) %add.ptr77, align 32, !tbaa !13
  store <4 x i32> %22, ptr addrspace(3) %add.ptr77.1, align 16, !tbaa !13
  store <4 x i32> %23, ptr addrspace(3) %add.ptr77.2, align 16, !tbaa !13
  store <4 x i32> %24, ptr addrspace(3) %add.ptr77.3, align 32, !tbaa !13
  store <4 x i32> %25, ptr addrspace(3) %gep, align 16, !tbaa !13
  store <4 x i32> %26, ptr addrspace(3) %gep.1, align 16, !tbaa !13
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %238 = mul nuw nsw i32 %1, 12
  %239 = load <4 x i32>, ptr addrspace(3) %gep493, align 16, !tbaa !13
  %240 = zext nneg i32 %238 to i64
  %241 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %240
  %arrayidx186.2686 = getelementptr inbounds nuw i8, ptr addrspace(1) %241, i64 98304
  store <4 x i32> %239, ptr addrspace(1) %arrayidx186.2686, align 16, !tbaa !13
  %242 = load <4 x i32>, ptr addrspace(3) %gep493.1, align 16, !tbaa !13
  %243 = zext nneg i32 %238 to i64
  %244 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %243
  %arrayidx186.1.2696 = getelementptr inbounds nuw i8, ptr addrspace(1) %244, i64 98320
  store <4 x i32> %242, ptr addrspace(1) %arrayidx186.1.2696, align 16, !tbaa !13
  %245 = load <4 x i32>, ptr addrspace(3) %gep493.1528, align 16, !tbaa !13
  %246 = zext nneg i32 %238 to i64
  %247 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %246
  %arrayidx186.1530.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %247, i64 98336
  store <4 x i32> %245, ptr addrspace(1) %arrayidx186.1530.2, align 16, !tbaa !13
  %248 = load <4 x i32>, ptr addrspace(3) %gep493.1.1, align 16, !tbaa !13
  %249 = zext nneg i32 %238 to i64
  %250 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %249
  %arrayidx186.1.1.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %250, i64 98352
  store <4 x i32> %248, ptr addrspace(1) %arrayidx186.1.1.2, align 16, !tbaa !13
  %251 = load <4 x i32>, ptr addrspace(3) %gep493.2, align 16, !tbaa !13
  %252 = zext nneg i32 %238 to i64
  %253 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %252
  %arrayidx186.2.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %253, i64 98368
  store <4 x i32> %251, ptr addrspace(1) %arrayidx186.2.2, align 16, !tbaa !13
  %254 = load <4 x i32>, ptr addrspace(3) %gep493.1.2, align 16, !tbaa !13
  %255 = zext nneg i32 %238 to i64
  %256 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %255
  %arrayidx186.1.2.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %256, i64 98384
  store <4 x i32> %254, ptr addrspace(1) %arrayidx186.1.2.2, align 16, !tbaa !13
  %257 = load <4 x i32>, ptr addrspace(3) %gep493.3, align 16, !tbaa !13
  %258 = zext nneg i32 %238 to i64
  %259 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %258
  %arrayidx186.3.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %259, i64 98400
  store <4 x i32> %257, ptr addrspace(1) %arrayidx186.3.2, align 16, !tbaa !13
  %260 = load <4 x i32>, ptr addrspace(3) %gep493.1.3, align 16, !tbaa !13
  %261 = zext nneg i32 %238 to i64
  %262 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %261
  %arrayidx186.1.3.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %262, i64 98416
  store <4 x i32> %260, ptr addrspace(1) %arrayidx186.1.3.2, align 16, !tbaa !13
  %263 = load <4 x i32>, ptr addrspace(3) %gep501, align 16, !tbaa !13
  %264 = zext nneg i32 %238 to i64
  %265 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %264
  %arrayidx230.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %265, i64 98432
  store <4 x i32> %263, ptr addrspace(1) %arrayidx230.2, align 16, !tbaa !13
  %266 = load <4 x i32>, ptr addrspace(3) %gep501.1, align 16, !tbaa !13
  %267 = zext nneg i32 %238 to i64
  %268 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %267
  %arrayidx230.1.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %268, i64 98448
  store <4 x i32> %266, ptr addrspace(1) %arrayidx230.1.2, align 16, !tbaa !13
  %269 = load <4 x i32>, ptr addrspace(3) %gep501.1531, align 16, !tbaa !13
  %270 = zext nneg i32 %238 to i64
  %271 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %270
  %arrayidx230.1533.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %271, i64 98464
  store <4 x i32> %269, ptr addrspace(1) %arrayidx230.1533.2, align 16, !tbaa !13
  %272 = load <4 x i32>, ptr addrspace(3) %gep501.1.1, align 16, !tbaa !13
  %273 = zext nneg i32 %238 to i64
  %274 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %273
  %arrayidx230.1.1.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %274, i64 98480
  store <4 x i32> %272, ptr addrspace(1) %arrayidx230.1.1.2, align 16, !tbaa !13
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %vecext.2701 = extractelement <4 x i32> %239, i64 0
  %vecext264.2702 = extractelement <4 x i32> %263, i64 0
  %275 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2701, i32 %vecext264.2702, <16 x i32> %181, i32 0, i32 0, i32 0)
  %vecext.1.2703 = extractelement <4 x i32> %239, i64 1
  %vecext264.1.2704 = extractelement <4 x i32> %263, i64 1
  %276 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2703, i32 %vecext264.1.2704, <16 x i32> %275, i32 0, i32 0, i32 0)
  %vecext.2.2705 = extractelement <4 x i32> %239, i64 2
  %vecext264.2.2706 = extractelement <4 x i32> %263, i64 2
  %277 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2705, i32 %vecext264.2.2706, <16 x i32> %276, i32 0, i32 0, i32 0)
  %vecext.3.2707 = extractelement <4 x i32> %239, i64 3
  %vecext264.3.2708 = extractelement <4 x i32> %263, i64 3
  %278 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2707, i32 %vecext264.3.2708, <16 x i32> %277, i32 0, i32 0, i32 0)
  %vecext.1534.2712 = extractelement <4 x i32> %242, i64 0
  %vecext264.1535.2713 = extractelement <4 x i32> %266, i64 0
  %279 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.2712, i32 %vecext264.1535.2713, <16 x i32> %278, i32 0, i32 0, i32 0)
  %vecext.1.1.2714 = extractelement <4 x i32> %242, i64 1
  %vecext264.1.1.2715 = extractelement <4 x i32> %266, i64 1
  %280 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2714, i32 %vecext264.1.1.2715, <16 x i32> %279, i32 0, i32 0, i32 0)
  %vecext.2.1.2716 = extractelement <4 x i32> %242, i64 2
  %vecext264.2.1.2717 = extractelement <4 x i32> %266, i64 2
  %281 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2716, i32 %vecext264.2.1.2717, <16 x i32> %280, i32 0, i32 0, i32 0)
  %vecext.3.1.2718 = extractelement <4 x i32> %242, i64 3
  %vecext264.3.1.2719 = extractelement <4 x i32> %266, i64 3
  %282 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2718, i32 %vecext264.3.1.2719, <16 x i32> %281, i32 0, i32 0, i32 0)
  %vecext264.1537.2726 = extractelement <4 x i32> %269, i64 0
  %283 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2701, i32 %vecext264.1537.2726, <16 x i32> %189, i32 0, i32 0, i32 0)
  %vecext264.1.1539.2728 = extractelement <4 x i32> %269, i64 1
  %284 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2703, i32 %vecext264.1.1539.2728, <16 x i32> %283, i32 0, i32 0, i32 0)
  %vecext264.2.1541.2730 = extractelement <4 x i32> %269, i64 2
  %285 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2705, i32 %vecext264.2.1541.2730, <16 x i32> %284, i32 0, i32 0, i32 0)
  %vecext264.3.1543.2732 = extractelement <4 x i32> %269, i64 3
  %286 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2707, i32 %vecext264.3.1543.2732, <16 x i32> %285, i32 0, i32 0, i32 0)
  %vecext264.1535.1.2737 = extractelement <4 x i32> %272, i64 0
  %287 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.2712, i32 %vecext264.1535.1.2737, <16 x i32> %286, i32 0, i32 0, i32 0)
  %vecext264.1.1.1.2739 = extractelement <4 x i32> %272, i64 1
  %288 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2714, i32 %vecext264.1.1.1.2739, <16 x i32> %287, i32 0, i32 0, i32 0)
  %vecext264.2.1.1.2741 = extractelement <4 x i32> %272, i64 2
  %289 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2716, i32 %vecext264.2.1.1.2741, <16 x i32> %288, i32 0, i32 0, i32 0)
  %vecext264.3.1.1.2743 = extractelement <4 x i32> %272, i64 3
  %290 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2718, i32 %vecext264.3.1.1.2743, <16 x i32> %289, i32 0, i32 0, i32 0)
  %vecext.1547.2 = extractelement <4 x i32> %245, i64 0
  %291 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1547.2, i32 %vecext264.2702, <16 x i32> %197, i32 0, i32 0, i32 0)
  %vecext.1.1549.2 = extractelement <4 x i32> %245, i64 1
  %292 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1549.2, i32 %vecext264.1.2704, <16 x i32> %291, i32 0, i32 0, i32 0)
  %vecext.2.1551.2 = extractelement <4 x i32> %245, i64 2
  %293 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1551.2, i32 %vecext264.2.2706, <16 x i32> %292, i32 0, i32 0, i32 0)
  %vecext.3.1553.2 = extractelement <4 x i32> %245, i64 3
  %294 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1553.2, i32 %vecext264.3.2708, <16 x i32> %293, i32 0, i32 0, i32 0)
  %vecext.1534.1558.2 = extractelement <4 x i32> %248, i64 0
  %295 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.1558.2, i32 %vecext264.1535.2713, <16 x i32> %294, i32 0, i32 0, i32 0)
  %vecext.1.1.1560.2 = extractelement <4 x i32> %248, i64 1
  %296 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1560.2, i32 %vecext264.1.1.2715, <16 x i32> %295, i32 0, i32 0, i32 0)
  %vecext.2.1.1562.2 = extractelement <4 x i32> %248, i64 2
  %297 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1562.2, i32 %vecext264.2.1.2717, <16 x i32> %296, i32 0, i32 0, i32 0)
  %vecext.3.1.1564.2 = extractelement <4 x i32> %248, i64 3
  %298 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1564.2, i32 %vecext264.3.1.2719, <16 x i32> %297, i32 0, i32 0, i32 0)
  %299 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1547.2, i32 %vecext264.1537.2726, <16 x i32> %205, i32 0, i32 0, i32 0)
  %300 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1549.2, i32 %vecext264.1.1539.2728, <16 x i32> %299, i32 0, i32 0, i32 0)
  %301 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1551.2, i32 %vecext264.2.1541.2730, <16 x i32> %300, i32 0, i32 0, i32 0)
  %302 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1553.2, i32 %vecext264.3.1543.2732, <16 x i32> %301, i32 0, i32 0, i32 0)
  %303 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.1558.2, i32 %vecext264.1535.1.2737, <16 x i32> %302, i32 0, i32 0, i32 0)
  %304 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1560.2, i32 %vecext264.1.1.1.2739, <16 x i32> %303, i32 0, i32 0, i32 0)
  %305 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1562.2, i32 %vecext264.2.1.1.2741, <16 x i32> %304, i32 0, i32 0, i32 0)
  %306 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1564.2, i32 %vecext264.3.1.1.2743, <16 x i32> %305, i32 0, i32 0, i32 0)
  %vecext.2567.2 = extractelement <4 x i32> %251, i64 0
  %307 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2567.2, i32 %vecext264.2702, <16 x i32> %213, i32 0, i32 0, i32 0)
  %vecext.1.2.2 = extractelement <4 x i32> %251, i64 1
  %308 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2.2, i32 %vecext264.1.2704, <16 x i32> %307, i32 0, i32 0, i32 0)
  %vecext.2.2.2 = extractelement <4 x i32> %251, i64 2
  %309 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2.2, i32 %vecext264.2.2706, <16 x i32> %308, i32 0, i32 0, i32 0)
  %vecext.3.2.2 = extractelement <4 x i32> %251, i64 3
  %310 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2.2, i32 %vecext264.3.2708, <16 x i32> %309, i32 0, i32 0, i32 0)
  %vecext.1534.2.2 = extractelement <4 x i32> %254, i64 0
  %311 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.2.2, i32 %vecext264.1535.2713, <16 x i32> %310, i32 0, i32 0, i32 0)
  %vecext.1.1.2.2 = extractelement <4 x i32> %254, i64 1
  %312 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2.2, i32 %vecext264.1.1.2715, <16 x i32> %311, i32 0, i32 0, i32 0)
  %vecext.2.1.2.2 = extractelement <4 x i32> %254, i64 2
  %313 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2.2, i32 %vecext264.2.1.2717, <16 x i32> %312, i32 0, i32 0, i32 0)
  %vecext.3.1.2.2 = extractelement <4 x i32> %254, i64 3
  %314 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2.2, i32 %vecext264.3.1.2719, <16 x i32> %313, i32 0, i32 0, i32 0)
  %315 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2567.2, i32 %vecext264.1537.2726, <16 x i32> %221, i32 0, i32 0, i32 0)
  %316 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2.2, i32 %vecext264.1.1539.2728, <16 x i32> %315, i32 0, i32 0, i32 0)
  %317 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2.2, i32 %vecext264.2.1541.2730, <16 x i32> %316, i32 0, i32 0, i32 0)
  %318 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2.2, i32 %vecext264.3.1543.2732, <16 x i32> %317, i32 0, i32 0, i32 0)
  %319 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.2.2, i32 %vecext264.1535.1.2737, <16 x i32> %318, i32 0, i32 0, i32 0)
  %320 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2.2, i32 %vecext264.1.1.1.2739, <16 x i32> %319, i32 0, i32 0, i32 0)
  %321 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2.2, i32 %vecext264.2.1.1.2741, <16 x i32> %320, i32 0, i32 0, i32 0)
  %322 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2.2, i32 %vecext264.3.1.1.2743, <16 x i32> %321, i32 0, i32 0, i32 0)
  %vecext.3569.2 = extractelement <4 x i32> %257, i64 0
  %323 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3569.2, i32 %vecext264.2702, <16 x i32> %229, i32 0, i32 0, i32 0)
  %vecext.1.3.2 = extractelement <4 x i32> %257, i64 1
  %324 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3.2, i32 %vecext264.1.2704, <16 x i32> %323, i32 0, i32 0, i32 0)
  %vecext.2.3.2 = extractelement <4 x i32> %257, i64 2
  %325 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3.2, i32 %vecext264.2.2706, <16 x i32> %324, i32 0, i32 0, i32 0)
  %vecext.3.3.2 = extractelement <4 x i32> %257, i64 3
  %326 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3.2, i32 %vecext264.3.2708, <16 x i32> %325, i32 0, i32 0, i32 0)
  %vecext.1534.3.2 = extractelement <4 x i32> %260, i64 0
  %327 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.3.2, i32 %vecext264.1535.2713, <16 x i32> %326, i32 0, i32 0, i32 0)
  %vecext.1.1.3.2 = extractelement <4 x i32> %260, i64 1
  %328 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3.2, i32 %vecext264.1.1.2715, <16 x i32> %327, i32 0, i32 0, i32 0)
  %vecext.2.1.3.2 = extractelement <4 x i32> %260, i64 2
  %329 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3.2, i32 %vecext264.2.1.2717, <16 x i32> %328, i32 0, i32 0, i32 0)
  %vecext.3.1.3.2 = extractelement <4 x i32> %260, i64 3
  %330 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3.2, i32 %vecext264.3.1.2719, <16 x i32> %329, i32 0, i32 0, i32 0)
  %331 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3569.2, i32 %vecext264.1537.2726, <16 x i32> %237, i32 0, i32 0, i32 0)
  %332 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3.2, i32 %vecext264.1.1539.2728, <16 x i32> %331, i32 0, i32 0, i32 0)
  %333 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3.2, i32 %vecext264.2.1541.2730, <16 x i32> %332, i32 0, i32 0, i32 0)
  %334 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3.2, i32 %vecext264.3.1543.2732, <16 x i32> %333, i32 0, i32 0, i32 0)
  %335 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.3.2, i32 %vecext264.1535.1.2737, <16 x i32> %334, i32 0, i32 0, i32 0)
  %336 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3.2, i32 %vecext264.1.1.1.2739, <16 x i32> %335, i32 0, i32 0, i32 0)
  %337 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3.2, i32 %vecext264.2.1.1.2741, <16 x i32> %336, i32 0, i32 0, i32 0)
  %338 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3.2, i32 %vecext264.3.1.1.2743, <16 x i32> %337, i32 0, i32 0, i32 0)
  store <4 x i32> %131, ptr addrspace(3) %add.ptr77, align 32, !tbaa !13
  store <4 x i32> %132, ptr addrspace(3) %add.ptr77.1, align 16, !tbaa !13
  store <4 x i32> %133, ptr addrspace(3) %add.ptr77.2, align 16, !tbaa !13
  store <4 x i32> %134, ptr addrspace(3) %add.ptr77.3, align 32, !tbaa !13
  store <4 x i32> %135, ptr addrspace(3) %gep, align 16, !tbaa !13
  store <4 x i32> %136, ptr addrspace(3) %gep.1, align 16, !tbaa !13
  %add.ptr13.idx = shl nuw nsw i64 %conv, 17
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %339 = mul nuw nsw i32 %1, 12
  %340 = load <4 x i32>, ptr addrspace(3) %gep493, align 16, !tbaa !13
  %341 = zext nneg i32 %339 to i64
  %342 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %341
  %arrayidx186.3758 = getelementptr inbounds nuw i8, ptr addrspace(1) %342, i64 147456
  store <4 x i32> %340, ptr addrspace(1) %arrayidx186.3758, align 16, !tbaa !13
  %343 = load <4 x i32>, ptr addrspace(3) %gep493.1, align 16, !tbaa !13
  %344 = zext nneg i32 %339 to i64
  %345 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %344
  %arrayidx186.1.3768 = getelementptr inbounds nuw i8, ptr addrspace(1) %345, i64 147472
  store <4 x i32> %343, ptr addrspace(1) %arrayidx186.1.3768, align 16, !tbaa !13
  %346 = load <4 x i32>, ptr addrspace(3) %gep493.1528, align 16, !tbaa !13
  %347 = zext nneg i32 %339 to i64
  %348 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %347
  %arrayidx186.1530.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %348, i64 147488
  store <4 x i32> %346, ptr addrspace(1) %arrayidx186.1530.3, align 16, !tbaa !13
  %349 = load <4 x i32>, ptr addrspace(3) %gep493.1.1, align 16, !tbaa !13
  %350 = zext nneg i32 %339 to i64
  %351 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %350
  %arrayidx186.1.1.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %351, i64 147504
  store <4 x i32> %349, ptr addrspace(1) %arrayidx186.1.1.3, align 16, !tbaa !13
  %352 = load <4 x i32>, ptr addrspace(3) %gep493.2, align 16, !tbaa !13
  %353 = zext nneg i32 %339 to i64
  %354 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %353
  %arrayidx186.2.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %354, i64 147520
  store <4 x i32> %352, ptr addrspace(1) %arrayidx186.2.3, align 16, !tbaa !13
  %355 = load <4 x i32>, ptr addrspace(3) %gep493.1.2, align 16, !tbaa !13
  %356 = zext nneg i32 %339 to i64
  %357 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %356
  %arrayidx186.1.2.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %357, i64 147536
  store <4 x i32> %355, ptr addrspace(1) %arrayidx186.1.2.3, align 16, !tbaa !13
  %358 = load <4 x i32>, ptr addrspace(3) %gep493.3, align 16, !tbaa !13
  %359 = zext nneg i32 %339 to i64
  %360 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %359
  %arrayidx186.3.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %360, i64 147552
  store <4 x i32> %358, ptr addrspace(1) %arrayidx186.3.3, align 16, !tbaa !13
  %361 = load <4 x i32>, ptr addrspace(3) %gep493.1.3, align 16, !tbaa !13
  %362 = zext nneg i32 %339 to i64
  %363 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %362
  %arrayidx186.1.3.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %363, i64 147568
  store <4 x i32> %361, ptr addrspace(1) %arrayidx186.1.3.3, align 16, !tbaa !13
  %364 = load <4 x i32>, ptr addrspace(3) %gep501, align 16, !tbaa !13
  %365 = zext nneg i32 %339 to i64
  %366 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %365
  %arrayidx230.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %366, i64 147584
  store <4 x i32> %364, ptr addrspace(1) %arrayidx230.3, align 16, !tbaa !13
  %367 = load <4 x i32>, ptr addrspace(3) %gep501.1, align 16, !tbaa !13
  %368 = zext nneg i32 %339 to i64
  %369 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %368
  %arrayidx230.1.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %369, i64 147600
  store <4 x i32> %367, ptr addrspace(1) %arrayidx230.1.3, align 16, !tbaa !13
  %370 = load <4 x i32>, ptr addrspace(3) %gep501.1531, align 16, !tbaa !13
  %371 = zext nneg i32 %339 to i64
  %372 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %371
  %arrayidx230.1533.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %372, i64 147616
  store <4 x i32> %370, ptr addrspace(1) %arrayidx230.1533.3, align 16, !tbaa !13
  %373 = load <4 x i32>, ptr addrspace(3) %gep501.1.1, align 16, !tbaa !13
  %374 = zext nneg i32 %339 to i64
  %375 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr10, i64 %374
  %arrayidx230.1.1.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %375, i64 147632
  store <4 x i32> %373, ptr addrspace(1) %arrayidx230.1.1.3, align 16, !tbaa !13
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %vecext.3773 = extractelement <4 x i32> %340, i64 0
  %vecext264.3774 = extractelement <4 x i32> %364, i64 0
  %376 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3773, i32 %vecext264.3774, <16 x i32> %282, i32 0, i32 0, i32 0)
  %vecext.1.3775 = extractelement <4 x i32> %340, i64 1
  %vecext264.1.3776 = extractelement <4 x i32> %364, i64 1
  %377 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3775, i32 %vecext264.1.3776, <16 x i32> %376, i32 0, i32 0, i32 0)
  %vecext.2.3777 = extractelement <4 x i32> %340, i64 2
  %vecext264.2.3778 = extractelement <4 x i32> %364, i64 2
  %378 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3777, i32 %vecext264.2.3778, <16 x i32> %377, i32 0, i32 0, i32 0)
  %vecext.3.3779 = extractelement <4 x i32> %340, i64 3
  %vecext264.3.3780 = extractelement <4 x i32> %364, i64 3
  %379 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3779, i32 %vecext264.3.3780, <16 x i32> %378, i32 0, i32 0, i32 0)
  %vecext.1534.3784 = extractelement <4 x i32> %343, i64 0
  %vecext264.1535.3785 = extractelement <4 x i32> %367, i64 0
  %380 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.3784, i32 %vecext264.1535.3785, <16 x i32> %379, i32 0, i32 0, i32 0)
  %vecext.1.1.3786 = extractelement <4 x i32> %343, i64 1
  %vecext264.1.1.3787 = extractelement <4 x i32> %367, i64 1
  %381 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3786, i32 %vecext264.1.1.3787, <16 x i32> %380, i32 0, i32 0, i32 0)
  %vecext.2.1.3788 = extractelement <4 x i32> %343, i64 2
  %vecext264.2.1.3789 = extractelement <4 x i32> %367, i64 2
  %382 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3788, i32 %vecext264.2.1.3789, <16 x i32> %381, i32 0, i32 0, i32 0)
  %vecext.3.1.3790 = extractelement <4 x i32> %343, i64 3
  %vecext264.3.1.3791 = extractelement <4 x i32> %367, i64 3
  %383 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3790, i32 %vecext264.3.1.3791, <16 x i32> %382, i32 0, i32 0, i32 0)
  %vecext264.1537.3798 = extractelement <4 x i32> %370, i64 0
  %384 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3773, i32 %vecext264.1537.3798, <16 x i32> %290, i32 0, i32 0, i32 0)
  %vecext264.1.1539.3800 = extractelement <4 x i32> %370, i64 1
  %385 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3775, i32 %vecext264.1.1539.3800, <16 x i32> %384, i32 0, i32 0, i32 0)
  %vecext264.2.1541.3802 = extractelement <4 x i32> %370, i64 2
  %386 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3777, i32 %vecext264.2.1541.3802, <16 x i32> %385, i32 0, i32 0, i32 0)
  %vecext264.3.1543.3804 = extractelement <4 x i32> %370, i64 3
  %387 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3779, i32 %vecext264.3.1543.3804, <16 x i32> %386, i32 0, i32 0, i32 0)
  %vecext264.1535.1.3809 = extractelement <4 x i32> %373, i64 0
  %388 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.3784, i32 %vecext264.1535.1.3809, <16 x i32> %387, i32 0, i32 0, i32 0)
  %vecext264.1.1.1.3811 = extractelement <4 x i32> %373, i64 1
  %389 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3786, i32 %vecext264.1.1.1.3811, <16 x i32> %388, i32 0, i32 0, i32 0)
  %vecext264.2.1.1.3813 = extractelement <4 x i32> %373, i64 2
  %390 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3788, i32 %vecext264.2.1.1.3813, <16 x i32> %389, i32 0, i32 0, i32 0)
  %vecext264.3.1.1.3815 = extractelement <4 x i32> %373, i64 3
  %391 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3790, i32 %vecext264.3.1.1.3815, <16 x i32> %390, i32 0, i32 0, i32 0)
  %vecext.1547.3 = extractelement <4 x i32> %346, i64 0
  %392 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1547.3, i32 %vecext264.3774, <16 x i32> %298, i32 0, i32 0, i32 0)
  %vecext.1.1549.3 = extractelement <4 x i32> %346, i64 1
  %393 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1549.3, i32 %vecext264.1.3776, <16 x i32> %392, i32 0, i32 0, i32 0)
  %vecext.2.1551.3 = extractelement <4 x i32> %346, i64 2
  %394 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1551.3, i32 %vecext264.2.3778, <16 x i32> %393, i32 0, i32 0, i32 0)
  %vecext.3.1553.3 = extractelement <4 x i32> %346, i64 3
  %395 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1553.3, i32 %vecext264.3.3780, <16 x i32> %394, i32 0, i32 0, i32 0)
  %vecext.1534.1558.3 = extractelement <4 x i32> %349, i64 0
  %396 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.1558.3, i32 %vecext264.1535.3785, <16 x i32> %395, i32 0, i32 0, i32 0)
  %vecext.1.1.1560.3 = extractelement <4 x i32> %349, i64 1
  %397 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1560.3, i32 %vecext264.1.1.3787, <16 x i32> %396, i32 0, i32 0, i32 0)
  %vecext.2.1.1562.3 = extractelement <4 x i32> %349, i64 2
  %398 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1562.3, i32 %vecext264.2.1.3789, <16 x i32> %397, i32 0, i32 0, i32 0)
  %vecext.3.1.1564.3 = extractelement <4 x i32> %349, i64 3
  %399 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1564.3, i32 %vecext264.3.1.3791, <16 x i32> %398, i32 0, i32 0, i32 0)
  %400 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1547.3, i32 %vecext264.1537.3798, <16 x i32> %306, i32 0, i32 0, i32 0)
  %401 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1549.3, i32 %vecext264.1.1539.3800, <16 x i32> %400, i32 0, i32 0, i32 0)
  %402 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1551.3, i32 %vecext264.2.1541.3802, <16 x i32> %401, i32 0, i32 0, i32 0)
  %403 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1553.3, i32 %vecext264.3.1543.3804, <16 x i32> %402, i32 0, i32 0, i32 0)
  %404 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.1558.3, i32 %vecext264.1535.1.3809, <16 x i32> %403, i32 0, i32 0, i32 0)
  %405 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1560.3, i32 %vecext264.1.1.1.3811, <16 x i32> %404, i32 0, i32 0, i32 0)
  %406 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1562.3, i32 %vecext264.2.1.1.3813, <16 x i32> %405, i32 0, i32 0, i32 0)
  %407 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1564.3, i32 %vecext264.3.1.1.3815, <16 x i32> %406, i32 0, i32 0, i32 0)
  %vecext.2567.3 = extractelement <4 x i32> %352, i64 0
  %408 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2567.3, i32 %vecext264.3774, <16 x i32> %314, i32 0, i32 0, i32 0)
  %vecext.1.2.3 = extractelement <4 x i32> %352, i64 1
  %409 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2.3, i32 %vecext264.1.3776, <16 x i32> %408, i32 0, i32 0, i32 0)
  %vecext.2.2.3 = extractelement <4 x i32> %352, i64 2
  %410 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2.3, i32 %vecext264.2.3778, <16 x i32> %409, i32 0, i32 0, i32 0)
  %vecext.3.2.3 = extractelement <4 x i32> %352, i64 3
  %411 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2.3, i32 %vecext264.3.3780, <16 x i32> %410, i32 0, i32 0, i32 0)
  %vecext.1534.2.3 = extractelement <4 x i32> %355, i64 0
  %412 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.2.3, i32 %vecext264.1535.3785, <16 x i32> %411, i32 0, i32 0, i32 0)
  %vecext.1.1.2.3 = extractelement <4 x i32> %355, i64 1
  %413 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2.3, i32 %vecext264.1.1.3787, <16 x i32> %412, i32 0, i32 0, i32 0)
  %vecext.2.1.2.3 = extractelement <4 x i32> %355, i64 2
  %414 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2.3, i32 %vecext264.2.1.3789, <16 x i32> %413, i32 0, i32 0, i32 0)
  %vecext.3.1.2.3 = extractelement <4 x i32> %355, i64 3
  %415 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2.3, i32 %vecext264.3.1.3791, <16 x i32> %414, i32 0, i32 0, i32 0)
  %416 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2567.3, i32 %vecext264.1537.3798, <16 x i32> %322, i32 0, i32 0, i32 0)
  %417 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2.3, i32 %vecext264.1.1539.3800, <16 x i32> %416, i32 0, i32 0, i32 0)
  %418 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2.3, i32 %vecext264.2.1541.3802, <16 x i32> %417, i32 0, i32 0, i32 0)
  %419 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2.3, i32 %vecext264.3.1543.3804, <16 x i32> %418, i32 0, i32 0, i32 0)
  %420 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.2.3, i32 %vecext264.1535.1.3809, <16 x i32> %419, i32 0, i32 0, i32 0)
  %421 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2.3, i32 %vecext264.1.1.1.3811, <16 x i32> %420, i32 0, i32 0, i32 0)
  %422 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2.3, i32 %vecext264.2.1.1.3813, <16 x i32> %421, i32 0, i32 0, i32 0)
  %423 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2.3, i32 %vecext264.3.1.1.3815, <16 x i32> %422, i32 0, i32 0, i32 0)
  %vecext.3569.3 = extractelement <4 x i32> %358, i64 0
  %424 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3569.3, i32 %vecext264.3774, <16 x i32> %330, i32 0, i32 0, i32 0)
  %vecext.1.3.3 = extractelement <4 x i32> %358, i64 1
  %425 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3.3, i32 %vecext264.1.3776, <16 x i32> %424, i32 0, i32 0, i32 0)
  %vecext.2.3.3 = extractelement <4 x i32> %358, i64 2
  %426 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3.3, i32 %vecext264.2.3778, <16 x i32> %425, i32 0, i32 0, i32 0)
  %vecext.3.3.3 = extractelement <4 x i32> %358, i64 3
  %427 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3.3, i32 %vecext264.3.3780, <16 x i32> %426, i32 0, i32 0, i32 0)
  %vecext.1534.3.3 = extractelement <4 x i32> %361, i64 0
  %428 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.3.3, i32 %vecext264.1535.3785, <16 x i32> %427, i32 0, i32 0, i32 0)
  %vecext.1.1.3.3 = extractelement <4 x i32> %361, i64 1
  %429 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3.3, i32 %vecext264.1.1.3787, <16 x i32> %428, i32 0, i32 0, i32 0)
  %vecext.2.1.3.3 = extractelement <4 x i32> %361, i64 2
  %430 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3.3, i32 %vecext264.2.1.3789, <16 x i32> %429, i32 0, i32 0, i32 0)
  %vecext.3.1.3.3 = extractelement <4 x i32> %361, i64 3
  %431 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3.3, i32 %vecext264.3.1.3791, <16 x i32> %430, i32 0, i32 0, i32 0)
  %432 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3569.3, i32 %vecext264.1537.3798, <16 x i32> %338, i32 0, i32 0, i32 0)
  %433 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3.3, i32 %vecext264.1.1539.3800, <16 x i32> %432, i32 0, i32 0, i32 0)
  %434 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3.3, i32 %vecext264.2.1541.3802, <16 x i32> %433, i32 0, i32 0, i32 0)
  %435 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3.3, i32 %vecext264.3.1543.3804, <16 x i32> %434, i32 0, i32 0, i32 0)
  %436 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1534.3.3, i32 %vecext264.1535.1.3809, <16 x i32> %435, i32 0, i32 0, i32 0)
  %437 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3.3, i32 %vecext264.1.1.1.3811, <16 x i32> %436, i32 0, i32 0, i32 0)
  %438 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3.3, i32 %vecext264.2.1.1.3813, <16 x i32> %437, i32 0, i32 0, i32 0)
  %439 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3.3, i32 %vecext264.3.1.1.3815, <16 x i32> %438, i32 0, i32 0, i32 0)
  %add.ptr13 = getelementptr inbounds nuw i8, ptr addrspace(1) %numeric.coerce, i64 %add.ptr13.idx
  %440 = shl nuw nsw i32 %shr, 5
  %441 = lshr i32 %1, 3
  %mul306 = and i32 %441, 4
  %invariant.op519 = or disjoint i32 %440, %mul306
  %442 = shl nuw nsw i32 %and16, 5
  %and316 = and i32 %1, 31
  %invariant.op517 = or disjoint i32 %442, %and316
  %vecext322 = extractelement <16 x i32> %383, i64 0
  %mul323 = shl nuw nsw i32 %invariant.op519, 7
  %add324 = or disjoint i32 %mul323, %invariant.op517
  %idxprom325 = zext nneg i32 %add324 to i64
  %arrayidx326 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325
  store i32 %vecext322, ptr addrspace(1) %arrayidx326, align 4, !tbaa !14
  %vecext322.1 = extractelement <16 x i32> %383, i64 1
  %add309.1 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.1 = or disjoint i32 %add309.1, 128
  %add324.1 = or disjoint i32 %mul323.1, %invariant.op517
  %idxprom325.1 = zext nneg i32 %add324.1 to i64
  %arrayidx326.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.1
  store i32 %vecext322.1, ptr addrspace(1) %arrayidx326.1, align 4, !tbaa !14
  %vecext322.2 = extractelement <16 x i32> %383, i64 2
  %add309.2 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.2 = or disjoint i32 %add309.2, 256
  %add324.2 = or disjoint i32 %mul323.2, %invariant.op517
  %idxprom325.2 = zext nneg i32 %add324.2 to i64
  %arrayidx326.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.2
  store i32 %vecext322.2, ptr addrspace(1) %arrayidx326.2, align 4, !tbaa !14
  %vecext322.3 = extractelement <16 x i32> %383, i64 3
  %add309.3 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.3 = or disjoint i32 %add309.3, 384
  %add324.3 = or disjoint i32 %mul323.3, %invariant.op517
  %idxprom325.3 = zext nneg i32 %add324.3 to i64
  %arrayidx326.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.3
  store i32 %vecext322.3, ptr addrspace(1) %arrayidx326.3, align 4, !tbaa !14
  %vecext322.4 = extractelement <16 x i32> %383, i64 4
  %add312.4 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.4 = or disjoint i32 %add312.4, 1024
  %add324.4 = or disjoint i32 %mul323.4, %invariant.op517
  %idxprom325.4 = zext nneg i32 %add324.4 to i64
  %arrayidx326.4 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.4
  store i32 %vecext322.4, ptr addrspace(1) %arrayidx326.4, align 4, !tbaa !14
  %vecext322.5 = extractelement <16 x i32> %383, i64 5
  %add312.5 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.5 = or disjoint i32 %add312.5, 1152
  %add324.5 = or disjoint i32 %mul323.5, %invariant.op517
  %idxprom325.5 = zext nneg i32 %add324.5 to i64
  %arrayidx326.5 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.5
  store i32 %vecext322.5, ptr addrspace(1) %arrayidx326.5, align 4, !tbaa !14
  %vecext322.6 = extractelement <16 x i32> %383, i64 6
  %add312.6 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.6 = or disjoint i32 %add312.6, 1280
  %add324.6 = or disjoint i32 %mul323.6, %invariant.op517
  %idxprom325.6 = zext nneg i32 %add324.6 to i64
  %arrayidx326.6 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.6
  store i32 %vecext322.6, ptr addrspace(1) %arrayidx326.6, align 4, !tbaa !14
  %vecext322.7 = extractelement <16 x i32> %383, i64 7
  %add312.7 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.7 = or disjoint i32 %add312.7, 1408
  %add324.7 = or disjoint i32 %mul323.7, %invariant.op517
  %idxprom325.7 = zext nneg i32 %add324.7 to i64
  %arrayidx326.7 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.7
  store i32 %vecext322.7, ptr addrspace(1) %arrayidx326.7, align 4, !tbaa !14
  %vecext322.8 = extractelement <16 x i32> %383, i64 8
  %add312.8 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.8 = or disjoint i32 %add312.8, 2048
  %add324.8 = or disjoint i32 %mul323.8, %invariant.op517
  %idxprom325.8 = zext nneg i32 %add324.8 to i64
  %arrayidx326.8 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.8
  store i32 %vecext322.8, ptr addrspace(1) %arrayidx326.8, align 4, !tbaa !14
  %vecext322.9 = extractelement <16 x i32> %383, i64 9
  %add312.9 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.9 = or disjoint i32 %add312.9, 2176
  %add324.9 = or disjoint i32 %mul323.9, %invariant.op517
  %idxprom325.9 = zext nneg i32 %add324.9 to i64
  %arrayidx326.9 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.9
  store i32 %vecext322.9, ptr addrspace(1) %arrayidx326.9, align 4, !tbaa !14
  %vecext322.10 = extractelement <16 x i32> %383, i64 10
  %add312.10 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.10 = or disjoint i32 %add312.10, 2304
  %add324.10 = or disjoint i32 %mul323.10, %invariant.op517
  %idxprom325.10 = zext nneg i32 %add324.10 to i64
  %arrayidx326.10 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.10
  store i32 %vecext322.10, ptr addrspace(1) %arrayidx326.10, align 4, !tbaa !14
  %vecext322.11 = extractelement <16 x i32> %383, i64 11
  %add312.11 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.11 = or disjoint i32 %add312.11, 2432
  %add324.11 = or disjoint i32 %mul323.11, %invariant.op517
  %idxprom325.11 = zext nneg i32 %add324.11 to i64
  %arrayidx326.11 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.11
  store i32 %vecext322.11, ptr addrspace(1) %arrayidx326.11, align 4, !tbaa !14
  %vecext322.12 = extractelement <16 x i32> %383, i64 12
  %add312.12 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.12 = or disjoint i32 %add312.12, 3072
  %add324.12 = or disjoint i32 %mul323.12, %invariant.op517
  %idxprom325.12 = zext nneg i32 %add324.12 to i64
  %arrayidx326.12 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.12
  store i32 %vecext322.12, ptr addrspace(1) %arrayidx326.12, align 4, !tbaa !14
  %vecext322.13 = extractelement <16 x i32> %383, i64 13
  %add312.13 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.13 = or disjoint i32 %add312.13, 3200
  %add324.13 = or disjoint i32 %mul323.13, %invariant.op517
  %idxprom325.13 = zext nneg i32 %add324.13 to i64
  %arrayidx326.13 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.13
  store i32 %vecext322.13, ptr addrspace(1) %arrayidx326.13, align 4, !tbaa !14
  %vecext322.14 = extractelement <16 x i32> %383, i64 14
  %add312.14 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.14 = or disjoint i32 %add312.14, 3328
  %add324.14 = or disjoint i32 %mul323.14, %invariant.op517
  %idxprom325.14 = zext nneg i32 %add324.14 to i64
  %arrayidx326.14 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.14
  store i32 %vecext322.14, ptr addrspace(1) %arrayidx326.14, align 4, !tbaa !14
  %vecext322.15 = extractelement <16 x i32> %383, i64 15
  %add312.15 = shl nuw nsw i32 %invariant.op519, 7
  %mul323.15 = or disjoint i32 %add312.15, 3456
  %add324.15 = or disjoint i32 %mul323.15, %invariant.op517
  %idxprom325.15 = zext nneg i32 %add324.15 to i64
  %arrayidx326.15 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.15
  store i32 %vecext322.15, ptr addrspace(1) %arrayidx326.15, align 4, !tbaa !14
  %add317.reass.1 = or disjoint i32 %invariant.op517, 64
  %vecext322.1817 = extractelement <16 x i32> %391, i64 0
  %add324.1819 = or disjoint i32 %mul323, %add317.reass.1
  %idxprom325.1820 = zext nneg i32 %add324.1819 to i64
  %arrayidx326.1821 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.1820
  store i32 %vecext322.1817, ptr addrspace(1) %arrayidx326.1821, align 4, !tbaa !14
  %vecext322.1.1 = extractelement <16 x i32> %391, i64 1
  %add324.1.1 = or disjoint i32 %mul323.1, %add317.reass.1
  %idxprom325.1.1 = zext nneg i32 %add324.1.1 to i64
  %arrayidx326.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.1.1
  store i32 %vecext322.1.1, ptr addrspace(1) %arrayidx326.1.1, align 4, !tbaa !14
  %vecext322.2.1 = extractelement <16 x i32> %391, i64 2
  %add324.2.1 = or disjoint i32 %mul323.2, %add317.reass.1
  %idxprom325.2.1 = zext nneg i32 %add324.2.1 to i64
  %arrayidx326.2.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.2.1
  store i32 %vecext322.2.1, ptr addrspace(1) %arrayidx326.2.1, align 4, !tbaa !14
  %vecext322.3.1 = extractelement <16 x i32> %391, i64 3
  %add324.3.1 = or disjoint i32 %mul323.3, %add317.reass.1
  %idxprom325.3.1 = zext nneg i32 %add324.3.1 to i64
  %arrayidx326.3.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.3.1
  store i32 %vecext322.3.1, ptr addrspace(1) %arrayidx326.3.1, align 4, !tbaa !14
  %vecext322.4.1 = extractelement <16 x i32> %391, i64 4
  %add324.4.1 = or disjoint i32 %mul323.4, %add317.reass.1
  %idxprom325.4.1 = zext nneg i32 %add324.4.1 to i64
  %arrayidx326.4.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.4.1
  store i32 %vecext322.4.1, ptr addrspace(1) %arrayidx326.4.1, align 4, !tbaa !14
  %vecext322.5.1 = extractelement <16 x i32> %391, i64 5
  %add324.5.1 = or disjoint i32 %mul323.5, %add317.reass.1
  %idxprom325.5.1 = zext nneg i32 %add324.5.1 to i64
  %arrayidx326.5.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.5.1
  store i32 %vecext322.5.1, ptr addrspace(1) %arrayidx326.5.1, align 4, !tbaa !14
  %vecext322.6.1 = extractelement <16 x i32> %391, i64 6
  %add324.6.1 = or disjoint i32 %mul323.6, %add317.reass.1
  %idxprom325.6.1 = zext nneg i32 %add324.6.1 to i64
  %arrayidx326.6.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.6.1
  store i32 %vecext322.6.1, ptr addrspace(1) %arrayidx326.6.1, align 4, !tbaa !14
  %vecext322.7.1 = extractelement <16 x i32> %391, i64 7
  %add324.7.1 = or disjoint i32 %mul323.7, %add317.reass.1
  %idxprom325.7.1 = zext nneg i32 %add324.7.1 to i64
  %arrayidx326.7.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.7.1
  store i32 %vecext322.7.1, ptr addrspace(1) %arrayidx326.7.1, align 4, !tbaa !14
  %vecext322.8.1 = extractelement <16 x i32> %391, i64 8
  %add324.8.1 = or disjoint i32 %mul323.8, %add317.reass.1
  %idxprom325.8.1 = zext nneg i32 %add324.8.1 to i64
  %arrayidx326.8.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.8.1
  store i32 %vecext322.8.1, ptr addrspace(1) %arrayidx326.8.1, align 4, !tbaa !14
  %vecext322.9.1 = extractelement <16 x i32> %391, i64 9
  %add324.9.1 = or disjoint i32 %mul323.9, %add317.reass.1
  %idxprom325.9.1 = zext nneg i32 %add324.9.1 to i64
  %arrayidx326.9.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.9.1
  store i32 %vecext322.9.1, ptr addrspace(1) %arrayidx326.9.1, align 4, !tbaa !14
  %vecext322.10.1 = extractelement <16 x i32> %391, i64 10
  %add324.10.1 = or disjoint i32 %mul323.10, %add317.reass.1
  %idxprom325.10.1 = zext nneg i32 %add324.10.1 to i64
  %arrayidx326.10.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.10.1
  store i32 %vecext322.10.1, ptr addrspace(1) %arrayidx326.10.1, align 4, !tbaa !14
  %vecext322.11.1 = extractelement <16 x i32> %391, i64 11
  %add324.11.1 = or disjoint i32 %mul323.11, %add317.reass.1
  %idxprom325.11.1 = zext nneg i32 %add324.11.1 to i64
  %arrayidx326.11.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.11.1
  store i32 %vecext322.11.1, ptr addrspace(1) %arrayidx326.11.1, align 4, !tbaa !14
  %vecext322.12.1 = extractelement <16 x i32> %391, i64 12
  %add324.12.1 = or disjoint i32 %mul323.12, %add317.reass.1
  %idxprom325.12.1 = zext nneg i32 %add324.12.1 to i64
  %arrayidx326.12.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.12.1
  store i32 %vecext322.12.1, ptr addrspace(1) %arrayidx326.12.1, align 4, !tbaa !14
  %vecext322.13.1 = extractelement <16 x i32> %391, i64 13
  %add324.13.1 = or disjoint i32 %mul323.13, %add317.reass.1
  %idxprom325.13.1 = zext nneg i32 %add324.13.1 to i64
  %arrayidx326.13.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.13.1
  store i32 %vecext322.13.1, ptr addrspace(1) %arrayidx326.13.1, align 4, !tbaa !14
  %vecext322.14.1 = extractelement <16 x i32> %391, i64 14
  %add324.14.1 = or disjoint i32 %mul323.14, %add317.reass.1
  %idxprom325.14.1 = zext nneg i32 %add324.14.1 to i64
  %arrayidx326.14.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.14.1
  store i32 %vecext322.14.1, ptr addrspace(1) %arrayidx326.14.1, align 4, !tbaa !14
  %vecext322.15.1 = extractelement <16 x i32> %391, i64 15
  %add324.15.1 = or disjoint i32 %mul323.15, %add317.reass.1
  %idxprom325.15.1 = zext nneg i32 %add324.15.1 to i64
  %arrayidx326.15.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.15.1
  store i32 %vecext322.15.1, ptr addrspace(1) %arrayidx326.15.1, align 4, !tbaa !14
  %add307.reass.1 = add nuw nsw i32 %invariant.op519, 64
  %vecext322.1822 = extractelement <16 x i32> %399, i64 0
  %mul323.1823 = shl nuw nsw i32 %add307.reass.1, 7
  %add324.1824 = or disjoint i32 %mul323.1823, %invariant.op517
  %idxprom325.1825 = zext nneg i32 %add324.1824 to i64
  %arrayidx326.1826 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.1825
  store i32 %vecext322.1822, ptr addrspace(1) %arrayidx326.1826, align 4, !tbaa !14
  %vecext322.1.1828 = extractelement <16 x i32> %399, i64 1
  %add309.1.1827 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.1.1829 = or disjoint i32 %add309.1.1827, 128
  %add324.1.1830 = or disjoint i32 %mul323.1.1829, %invariant.op517
  %idxprom325.1.1831 = zext nneg i32 %add324.1.1830 to i64
  %arrayidx326.1.1832 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.1.1831
  store i32 %vecext322.1.1828, ptr addrspace(1) %arrayidx326.1.1832, align 4, !tbaa !14
  %vecext322.2.1834 = extractelement <16 x i32> %399, i64 2
  %add309.2.1833 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.2.1835 = or disjoint i32 %add309.2.1833, 256
  %add324.2.1836 = or disjoint i32 %mul323.2.1835, %invariant.op517
  %idxprom325.2.1837 = zext nneg i32 %add324.2.1836 to i64
  %arrayidx326.2.1838 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.2.1837
  store i32 %vecext322.2.1834, ptr addrspace(1) %arrayidx326.2.1838, align 4, !tbaa !14
  %vecext322.3.1840 = extractelement <16 x i32> %399, i64 3
  %add309.3.1839 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.3.1841 = or disjoint i32 %add309.3.1839, 384
  %add324.3.1842 = or disjoint i32 %mul323.3.1841, %invariant.op517
  %idxprom325.3.1843 = zext nneg i32 %add324.3.1842 to i64
  %arrayidx326.3.1844 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.3.1843
  store i32 %vecext322.3.1840, ptr addrspace(1) %arrayidx326.3.1844, align 4, !tbaa !14
  %vecext322.4.1846 = extractelement <16 x i32> %399, i64 4
  %add312.4.1845 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.4.1847 = or disjoint i32 %add312.4.1845, 1024
  %add324.4.1848 = or disjoint i32 %mul323.4.1847, %invariant.op517
  %idxprom325.4.1849 = zext nneg i32 %add324.4.1848 to i64
  %arrayidx326.4.1850 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.4.1849
  store i32 %vecext322.4.1846, ptr addrspace(1) %arrayidx326.4.1850, align 4, !tbaa !14
  %vecext322.5.1853 = extractelement <16 x i32> %399, i64 5
  %add312.5.1852 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.5.1854 = or disjoint i32 %add312.5.1852, 1152
  %add324.5.1855 = or disjoint i32 %mul323.5.1854, %invariant.op517
  %idxprom325.5.1856 = zext nneg i32 %add324.5.1855 to i64
  %arrayidx326.5.1857 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.5.1856
  store i32 %vecext322.5.1853, ptr addrspace(1) %arrayidx326.5.1857, align 4, !tbaa !14
  %vecext322.6.1860 = extractelement <16 x i32> %399, i64 6
  %add312.6.1859 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.6.1861 = or disjoint i32 %add312.6.1859, 1280
  %add324.6.1862 = or disjoint i32 %mul323.6.1861, %invariant.op517
  %idxprom325.6.1863 = zext nneg i32 %add324.6.1862 to i64
  %arrayidx326.6.1864 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.6.1863
  store i32 %vecext322.6.1860, ptr addrspace(1) %arrayidx326.6.1864, align 4, !tbaa !14
  %vecext322.7.1867 = extractelement <16 x i32> %399, i64 7
  %add312.7.1866 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.7.1868 = or disjoint i32 %add312.7.1866, 1408
  %add324.7.1869 = or disjoint i32 %mul323.7.1868, %invariant.op517
  %idxprom325.7.1870 = zext nneg i32 %add324.7.1869 to i64
  %arrayidx326.7.1871 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.7.1870
  store i32 %vecext322.7.1867, ptr addrspace(1) %arrayidx326.7.1871, align 4, !tbaa !14
  %vecext322.8.1873 = extractelement <16 x i32> %399, i64 8
  %add312.8.1872 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.8.1874 = or disjoint i32 %add312.8.1872, 2048
  %add324.8.1875 = or disjoint i32 %mul323.8.1874, %invariant.op517
  %idxprom325.8.1876 = zext nneg i32 %add324.8.1875 to i64
  %arrayidx326.8.1877 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.8.1876
  store i32 %vecext322.8.1873, ptr addrspace(1) %arrayidx326.8.1877, align 4, !tbaa !14
  %vecext322.9.1880 = extractelement <16 x i32> %399, i64 9
  %add312.9.1879 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.9.1881 = or disjoint i32 %add312.9.1879, 2176
  %add324.9.1882 = or disjoint i32 %mul323.9.1881, %invariant.op517
  %idxprom325.9.1883 = zext nneg i32 %add324.9.1882 to i64
  %arrayidx326.9.1884 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.9.1883
  store i32 %vecext322.9.1880, ptr addrspace(1) %arrayidx326.9.1884, align 4, !tbaa !14
  %vecext322.10.1887 = extractelement <16 x i32> %399, i64 10
  %add312.10.1886 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.10.1888 = or disjoint i32 %add312.10.1886, 2304
  %add324.10.1889 = or disjoint i32 %mul323.10.1888, %invariant.op517
  %idxprom325.10.1890 = zext nneg i32 %add324.10.1889 to i64
  %arrayidx326.10.1891 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.10.1890
  store i32 %vecext322.10.1887, ptr addrspace(1) %arrayidx326.10.1891, align 4, !tbaa !14
  %vecext322.11.1894 = extractelement <16 x i32> %399, i64 11
  %add312.11.1893 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.11.1895 = or disjoint i32 %add312.11.1893, 2432
  %add324.11.1896 = or disjoint i32 %mul323.11.1895, %invariant.op517
  %idxprom325.11.1897 = zext nneg i32 %add324.11.1896 to i64
  %arrayidx326.11.1898 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.11.1897
  store i32 %vecext322.11.1894, ptr addrspace(1) %arrayidx326.11.1898, align 4, !tbaa !14
  %vecext322.12.1900 = extractelement <16 x i32> %399, i64 12
  %add312.12.1899 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.12.1901 = or disjoint i32 %add312.12.1899, 3072
  %add324.12.1902 = or disjoint i32 %mul323.12.1901, %invariant.op517
  %idxprom325.12.1903 = zext nneg i32 %add324.12.1902 to i64
  %arrayidx326.12.1904 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.12.1903
  store i32 %vecext322.12.1900, ptr addrspace(1) %arrayidx326.12.1904, align 4, !tbaa !14
  %vecext322.13.1907 = extractelement <16 x i32> %399, i64 13
  %add312.13.1906 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.13.1908 = or disjoint i32 %add312.13.1906, 3200
  %add324.13.1909 = or disjoint i32 %mul323.13.1908, %invariant.op517
  %idxprom325.13.1910 = zext nneg i32 %add324.13.1909 to i64
  %arrayidx326.13.1911 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.13.1910
  store i32 %vecext322.13.1907, ptr addrspace(1) %arrayidx326.13.1911, align 4, !tbaa !14
  %vecext322.14.1914 = extractelement <16 x i32> %399, i64 14
  %add312.14.1913 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.14.1915 = or disjoint i32 %add312.14.1913, 3328
  %add324.14.1916 = or disjoint i32 %mul323.14.1915, %invariant.op517
  %idxprom325.14.1917 = zext nneg i32 %add324.14.1916 to i64
  %arrayidx326.14.1918 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.14.1917
  store i32 %vecext322.14.1914, ptr addrspace(1) %arrayidx326.14.1918, align 4, !tbaa !14
  %vecext322.15.1921 = extractelement <16 x i32> %399, i64 15
  %add312.15.1920 = shl nuw nsw i32 %add307.reass.1, 7
  %mul323.15.1922 = or disjoint i32 %add312.15.1920, 3456
  %add324.15.1923 = or disjoint i32 %mul323.15.1922, %invariant.op517
  %idxprom325.15.1924 = zext nneg i32 %add324.15.1923 to i64
  %arrayidx326.15.1925 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.15.1924
  store i32 %vecext322.15.1921, ptr addrspace(1) %arrayidx326.15.1925, align 4, !tbaa !14
  %vecext322.1817.1 = extractelement <16 x i32> %407, i64 0
  %add324.1819.1 = or disjoint i32 %mul323.1823, %add317.reass.1
  %idxprom325.1820.1 = zext nneg i32 %add324.1819.1 to i64
  %arrayidx326.1821.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.1820.1
  store i32 %vecext322.1817.1, ptr addrspace(1) %arrayidx326.1821.1, align 4, !tbaa !14
  %vecext322.1.1.1 = extractelement <16 x i32> %407, i64 1
  %add324.1.1.1 = or disjoint i32 %mul323.1.1829, %add317.reass.1
  %idxprom325.1.1.1 = zext nneg i32 %add324.1.1.1 to i64
  %arrayidx326.1.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.1.1.1
  store i32 %vecext322.1.1.1, ptr addrspace(1) %arrayidx326.1.1.1, align 4, !tbaa !14
  %vecext322.2.1.1 = extractelement <16 x i32> %407, i64 2
  %add324.2.1.1 = or disjoint i32 %mul323.2.1835, %add317.reass.1
  %idxprom325.2.1.1 = zext nneg i32 %add324.2.1.1 to i64
  %arrayidx326.2.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.2.1.1
  store i32 %vecext322.2.1.1, ptr addrspace(1) %arrayidx326.2.1.1, align 4, !tbaa !14
  %vecext322.3.1.1 = extractelement <16 x i32> %407, i64 3
  %add324.3.1.1 = or disjoint i32 %mul323.3.1841, %add317.reass.1
  %idxprom325.3.1.1 = zext nneg i32 %add324.3.1.1 to i64
  %arrayidx326.3.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.3.1.1
  store i32 %vecext322.3.1.1, ptr addrspace(1) %arrayidx326.3.1.1, align 4, !tbaa !14
  %vecext322.4.1.1 = extractelement <16 x i32> %407, i64 4
  %add324.4.1.1 = or disjoint i32 %mul323.4.1847, %add317.reass.1
  %idxprom325.4.1.1 = zext nneg i32 %add324.4.1.1 to i64
  %arrayidx326.4.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.4.1.1
  store i32 %vecext322.4.1.1, ptr addrspace(1) %arrayidx326.4.1.1, align 4, !tbaa !14
  %vecext322.5.1.1 = extractelement <16 x i32> %407, i64 5
  %add324.5.1.1 = or disjoint i32 %mul323.5.1854, %add317.reass.1
  %idxprom325.5.1.1 = zext nneg i32 %add324.5.1.1 to i64
  %arrayidx326.5.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.5.1.1
  store i32 %vecext322.5.1.1, ptr addrspace(1) %arrayidx326.5.1.1, align 4, !tbaa !14
  %vecext322.6.1.1 = extractelement <16 x i32> %407, i64 6
  %add324.6.1.1 = or disjoint i32 %mul323.6.1861, %add317.reass.1
  %idxprom325.6.1.1 = zext nneg i32 %add324.6.1.1 to i64
  %arrayidx326.6.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.6.1.1
  store i32 %vecext322.6.1.1, ptr addrspace(1) %arrayidx326.6.1.1, align 4, !tbaa !14
  %vecext322.7.1.1 = extractelement <16 x i32> %407, i64 7
  %add324.7.1.1 = or disjoint i32 %mul323.7.1868, %add317.reass.1
  %idxprom325.7.1.1 = zext nneg i32 %add324.7.1.1 to i64
  %arrayidx326.7.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.7.1.1
  store i32 %vecext322.7.1.1, ptr addrspace(1) %arrayidx326.7.1.1, align 4, !tbaa !14
  %vecext322.8.1.1 = extractelement <16 x i32> %407, i64 8
  %add324.8.1.1 = or disjoint i32 %mul323.8.1874, %add317.reass.1
  %idxprom325.8.1.1 = zext nneg i32 %add324.8.1.1 to i64
  %arrayidx326.8.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.8.1.1
  store i32 %vecext322.8.1.1, ptr addrspace(1) %arrayidx326.8.1.1, align 4, !tbaa !14
  %vecext322.9.1.1 = extractelement <16 x i32> %407, i64 9
  %add324.9.1.1 = or disjoint i32 %mul323.9.1881, %add317.reass.1
  %idxprom325.9.1.1 = zext nneg i32 %add324.9.1.1 to i64
  %arrayidx326.9.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.9.1.1
  store i32 %vecext322.9.1.1, ptr addrspace(1) %arrayidx326.9.1.1, align 4, !tbaa !14
  %vecext322.10.1.1 = extractelement <16 x i32> %407, i64 10
  %add324.10.1.1 = or disjoint i32 %mul323.10.1888, %add317.reass.1
  %idxprom325.10.1.1 = zext nneg i32 %add324.10.1.1 to i64
  %arrayidx326.10.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.10.1.1
  store i32 %vecext322.10.1.1, ptr addrspace(1) %arrayidx326.10.1.1, align 4, !tbaa !14
  %vecext322.11.1.1 = extractelement <16 x i32> %407, i64 11
  %add324.11.1.1 = or disjoint i32 %mul323.11.1895, %add317.reass.1
  %idxprom325.11.1.1 = zext nneg i32 %add324.11.1.1 to i64
  %arrayidx326.11.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.11.1.1
  store i32 %vecext322.11.1.1, ptr addrspace(1) %arrayidx326.11.1.1, align 4, !tbaa !14
  %vecext322.12.1.1 = extractelement <16 x i32> %407, i64 12
  %add324.12.1.1 = or disjoint i32 %mul323.12.1901, %add317.reass.1
  %idxprom325.12.1.1 = zext nneg i32 %add324.12.1.1 to i64
  %arrayidx326.12.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.12.1.1
  store i32 %vecext322.12.1.1, ptr addrspace(1) %arrayidx326.12.1.1, align 4, !tbaa !14
  %vecext322.13.1.1 = extractelement <16 x i32> %407, i64 13
  %add324.13.1.1 = or disjoint i32 %mul323.13.1908, %add317.reass.1
  %idxprom325.13.1.1 = zext nneg i32 %add324.13.1.1 to i64
  %arrayidx326.13.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.13.1.1
  store i32 %vecext322.13.1.1, ptr addrspace(1) %arrayidx326.13.1.1, align 4, !tbaa !14
  %vecext322.14.1.1 = extractelement <16 x i32> %407, i64 14
  %add324.14.1.1 = or disjoint i32 %mul323.14.1915, %add317.reass.1
  %idxprom325.14.1.1 = zext nneg i32 %add324.14.1.1 to i64
  %arrayidx326.14.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.14.1.1
  store i32 %vecext322.14.1.1, ptr addrspace(1) %arrayidx326.14.1.1, align 4, !tbaa !14
  %vecext322.15.1.1 = extractelement <16 x i32> %407, i64 15
  %add324.15.1.1 = or disjoint i32 %mul323.15.1922, %add317.reass.1
  %idxprom325.15.1.1 = zext nneg i32 %add324.15.1.1 to i64
  %arrayidx326.15.1.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.15.1.1
  store i32 %vecext322.15.1.1, ptr addrspace(1) %arrayidx326.15.1.1, align 4, !tbaa !14
  %add307.reass.2 = add nuw nsw i32 %invariant.op519, 128
  %vecext322.2927 = extractelement <16 x i32> %415, i64 0
  %mul323.2928 = shl nuw nsw i32 %add307.reass.2, 7
  %add324.2929 = or disjoint i32 %mul323.2928, %invariant.op517
  %idxprom325.2930 = zext nneg i32 %add324.2929 to i64
  %arrayidx326.2931 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.2930
  store i32 %vecext322.2927, ptr addrspace(1) %arrayidx326.2931, align 4, !tbaa !14
  %vecext322.1.2 = extractelement <16 x i32> %415, i64 1
  %add309.1.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.1.2 = or disjoint i32 %add309.1.2, 128
  %add324.1.2 = or disjoint i32 %mul323.1.2, %invariant.op517
  %idxprom325.1.2 = zext nneg i32 %add324.1.2 to i64
  %arrayidx326.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.1.2
  store i32 %vecext322.1.2, ptr addrspace(1) %arrayidx326.1.2, align 4, !tbaa !14
  %vecext322.2.2 = extractelement <16 x i32> %415, i64 2
  %add309.2.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.2.2 = or disjoint i32 %add309.2.2, 256
  %add324.2.2 = or disjoint i32 %mul323.2.2, %invariant.op517
  %idxprom325.2.2 = zext nneg i32 %add324.2.2 to i64
  %arrayidx326.2.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.2.2
  store i32 %vecext322.2.2, ptr addrspace(1) %arrayidx326.2.2, align 4, !tbaa !14
  %vecext322.3.2 = extractelement <16 x i32> %415, i64 3
  %add309.3.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.3.2 = or disjoint i32 %add309.3.2, 384
  %add324.3.2 = or disjoint i32 %mul323.3.2, %invariant.op517
  %idxprom325.3.2 = zext nneg i32 %add324.3.2 to i64
  %arrayidx326.3.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.3.2
  store i32 %vecext322.3.2, ptr addrspace(1) %arrayidx326.3.2, align 4, !tbaa !14
  %vecext322.4.2 = extractelement <16 x i32> %415, i64 4
  %add312.4.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.4.2 = or disjoint i32 %add312.4.2, 1024
  %add324.4.2 = or disjoint i32 %mul323.4.2, %invariant.op517
  %idxprom325.4.2 = zext nneg i32 %add324.4.2 to i64
  %arrayidx326.4.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.4.2
  store i32 %vecext322.4.2, ptr addrspace(1) %arrayidx326.4.2, align 4, !tbaa !14
  %vecext322.5.2 = extractelement <16 x i32> %415, i64 5
  %add312.5.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.5.2 = or disjoint i32 %add312.5.2, 1152
  %add324.5.2 = or disjoint i32 %mul323.5.2, %invariant.op517
  %idxprom325.5.2 = zext nneg i32 %add324.5.2 to i64
  %arrayidx326.5.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.5.2
  store i32 %vecext322.5.2, ptr addrspace(1) %arrayidx326.5.2, align 4, !tbaa !14
  %vecext322.6.2 = extractelement <16 x i32> %415, i64 6
  %add312.6.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.6.2 = or disjoint i32 %add312.6.2, 1280
  %add324.6.2 = or disjoint i32 %mul323.6.2, %invariant.op517
  %idxprom325.6.2 = zext nneg i32 %add324.6.2 to i64
  %arrayidx326.6.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.6.2
  store i32 %vecext322.6.2, ptr addrspace(1) %arrayidx326.6.2, align 4, !tbaa !14
  %vecext322.7.2 = extractelement <16 x i32> %415, i64 7
  %add312.7.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.7.2 = or disjoint i32 %add312.7.2, 1408
  %add324.7.2 = or disjoint i32 %mul323.7.2, %invariant.op517
  %idxprom325.7.2 = zext nneg i32 %add324.7.2 to i64
  %arrayidx326.7.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.7.2
  store i32 %vecext322.7.2, ptr addrspace(1) %arrayidx326.7.2, align 4, !tbaa !14
  %vecext322.8.2 = extractelement <16 x i32> %415, i64 8
  %add312.8.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.8.2 = or disjoint i32 %add312.8.2, 2048
  %add324.8.2 = or disjoint i32 %mul323.8.2, %invariant.op517
  %idxprom325.8.2 = zext nneg i32 %add324.8.2 to i64
  %arrayidx326.8.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.8.2
  store i32 %vecext322.8.2, ptr addrspace(1) %arrayidx326.8.2, align 4, !tbaa !14
  %vecext322.9.2 = extractelement <16 x i32> %415, i64 9
  %add312.9.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.9.2 = or disjoint i32 %add312.9.2, 2176
  %add324.9.2 = or disjoint i32 %mul323.9.2, %invariant.op517
  %idxprom325.9.2 = zext nneg i32 %add324.9.2 to i64
  %arrayidx326.9.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.9.2
  store i32 %vecext322.9.2, ptr addrspace(1) %arrayidx326.9.2, align 4, !tbaa !14
  %vecext322.10.2 = extractelement <16 x i32> %415, i64 10
  %add312.10.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.10.2 = or disjoint i32 %add312.10.2, 2304
  %add324.10.2 = or disjoint i32 %mul323.10.2, %invariant.op517
  %idxprom325.10.2 = zext nneg i32 %add324.10.2 to i64
  %arrayidx326.10.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.10.2
  store i32 %vecext322.10.2, ptr addrspace(1) %arrayidx326.10.2, align 4, !tbaa !14
  %vecext322.11.2 = extractelement <16 x i32> %415, i64 11
  %add312.11.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.11.2 = or disjoint i32 %add312.11.2, 2432
  %add324.11.2 = or disjoint i32 %mul323.11.2, %invariant.op517
  %idxprom325.11.2 = zext nneg i32 %add324.11.2 to i64
  %arrayidx326.11.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.11.2
  store i32 %vecext322.11.2, ptr addrspace(1) %arrayidx326.11.2, align 4, !tbaa !14
  %vecext322.12.2 = extractelement <16 x i32> %415, i64 12
  %add312.12.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.12.2 = or disjoint i32 %add312.12.2, 3072
  %add324.12.2 = or disjoint i32 %mul323.12.2, %invariant.op517
  %idxprom325.12.2 = zext nneg i32 %add324.12.2 to i64
  %arrayidx326.12.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.12.2
  store i32 %vecext322.12.2, ptr addrspace(1) %arrayidx326.12.2, align 4, !tbaa !14
  %vecext322.13.2 = extractelement <16 x i32> %415, i64 13
  %add312.13.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.13.2 = or disjoint i32 %add312.13.2, 3200
  %add324.13.2 = or disjoint i32 %mul323.13.2, %invariant.op517
  %idxprom325.13.2 = zext nneg i32 %add324.13.2 to i64
  %arrayidx326.13.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.13.2
  store i32 %vecext322.13.2, ptr addrspace(1) %arrayidx326.13.2, align 4, !tbaa !14
  %vecext322.14.2 = extractelement <16 x i32> %415, i64 14
  %add312.14.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.14.2 = or disjoint i32 %add312.14.2, 3328
  %add324.14.2 = or disjoint i32 %mul323.14.2, %invariant.op517
  %idxprom325.14.2 = zext nneg i32 %add324.14.2 to i64
  %arrayidx326.14.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.14.2
  store i32 %vecext322.14.2, ptr addrspace(1) %arrayidx326.14.2, align 4, !tbaa !14
  %vecext322.15.2 = extractelement <16 x i32> %415, i64 15
  %add312.15.2 = shl nuw nsw i32 %add307.reass.2, 7
  %mul323.15.2 = or disjoint i32 %add312.15.2, 3456
  %add324.15.2 = or disjoint i32 %mul323.15.2, %invariant.op517
  %idxprom325.15.2 = zext nneg i32 %add324.15.2 to i64
  %arrayidx326.15.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.15.2
  store i32 %vecext322.15.2, ptr addrspace(1) %arrayidx326.15.2, align 4, !tbaa !14
  %vecext322.1817.2 = extractelement <16 x i32> %423, i64 0
  %add324.1819.2 = or disjoint i32 %mul323.2928, %add317.reass.1
  %idxprom325.1820.2 = zext nneg i32 %add324.1819.2 to i64
  %arrayidx326.1821.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.1820.2
  store i32 %vecext322.1817.2, ptr addrspace(1) %arrayidx326.1821.2, align 4, !tbaa !14
  %vecext322.1.1.2 = extractelement <16 x i32> %423, i64 1
  %add324.1.1.2 = or disjoint i32 %mul323.1.2, %add317.reass.1
  %idxprom325.1.1.2 = zext nneg i32 %add324.1.1.2 to i64
  %arrayidx326.1.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.1.1.2
  store i32 %vecext322.1.1.2, ptr addrspace(1) %arrayidx326.1.1.2, align 4, !tbaa !14
  %vecext322.2.1.2 = extractelement <16 x i32> %423, i64 2
  %add324.2.1.2 = or disjoint i32 %mul323.2.2, %add317.reass.1
  %idxprom325.2.1.2 = zext nneg i32 %add324.2.1.2 to i64
  %arrayidx326.2.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.2.1.2
  store i32 %vecext322.2.1.2, ptr addrspace(1) %arrayidx326.2.1.2, align 4, !tbaa !14
  %vecext322.3.1.2 = extractelement <16 x i32> %423, i64 3
  %add324.3.1.2 = or disjoint i32 %mul323.3.2, %add317.reass.1
  %idxprom325.3.1.2 = zext nneg i32 %add324.3.1.2 to i64
  %arrayidx326.3.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.3.1.2
  store i32 %vecext322.3.1.2, ptr addrspace(1) %arrayidx326.3.1.2, align 4, !tbaa !14
  %vecext322.4.1.2 = extractelement <16 x i32> %423, i64 4
  %add324.4.1.2 = or disjoint i32 %mul323.4.2, %add317.reass.1
  %idxprom325.4.1.2 = zext nneg i32 %add324.4.1.2 to i64
  %arrayidx326.4.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.4.1.2
  store i32 %vecext322.4.1.2, ptr addrspace(1) %arrayidx326.4.1.2, align 4, !tbaa !14
  %vecext322.5.1.2 = extractelement <16 x i32> %423, i64 5
  %add324.5.1.2 = or disjoint i32 %mul323.5.2, %add317.reass.1
  %idxprom325.5.1.2 = zext nneg i32 %add324.5.1.2 to i64
  %arrayidx326.5.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.5.1.2
  store i32 %vecext322.5.1.2, ptr addrspace(1) %arrayidx326.5.1.2, align 4, !tbaa !14
  %vecext322.6.1.2 = extractelement <16 x i32> %423, i64 6
  %add324.6.1.2 = or disjoint i32 %mul323.6.2, %add317.reass.1
  %idxprom325.6.1.2 = zext nneg i32 %add324.6.1.2 to i64
  %arrayidx326.6.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.6.1.2
  store i32 %vecext322.6.1.2, ptr addrspace(1) %arrayidx326.6.1.2, align 4, !tbaa !14
  %vecext322.7.1.2 = extractelement <16 x i32> %423, i64 7
  %add324.7.1.2 = or disjoint i32 %mul323.7.2, %add317.reass.1
  %idxprom325.7.1.2 = zext nneg i32 %add324.7.1.2 to i64
  %arrayidx326.7.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.7.1.2
  store i32 %vecext322.7.1.2, ptr addrspace(1) %arrayidx326.7.1.2, align 4, !tbaa !14
  %vecext322.8.1.2 = extractelement <16 x i32> %423, i64 8
  %add324.8.1.2 = or disjoint i32 %mul323.8.2, %add317.reass.1
  %idxprom325.8.1.2 = zext nneg i32 %add324.8.1.2 to i64
  %arrayidx326.8.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.8.1.2
  store i32 %vecext322.8.1.2, ptr addrspace(1) %arrayidx326.8.1.2, align 4, !tbaa !14
  %vecext322.9.1.2 = extractelement <16 x i32> %423, i64 9
  %add324.9.1.2 = or disjoint i32 %mul323.9.2, %add317.reass.1
  %idxprom325.9.1.2 = zext nneg i32 %add324.9.1.2 to i64
  %arrayidx326.9.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.9.1.2
  store i32 %vecext322.9.1.2, ptr addrspace(1) %arrayidx326.9.1.2, align 4, !tbaa !14
  %vecext322.10.1.2 = extractelement <16 x i32> %423, i64 10
  %add324.10.1.2 = or disjoint i32 %mul323.10.2, %add317.reass.1
  %idxprom325.10.1.2 = zext nneg i32 %add324.10.1.2 to i64
  %arrayidx326.10.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.10.1.2
  store i32 %vecext322.10.1.2, ptr addrspace(1) %arrayidx326.10.1.2, align 4, !tbaa !14
  %vecext322.11.1.2 = extractelement <16 x i32> %423, i64 11
  %add324.11.1.2 = or disjoint i32 %mul323.11.2, %add317.reass.1
  %idxprom325.11.1.2 = zext nneg i32 %add324.11.1.2 to i64
  %arrayidx326.11.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.11.1.2
  store i32 %vecext322.11.1.2, ptr addrspace(1) %arrayidx326.11.1.2, align 4, !tbaa !14
  %vecext322.12.1.2 = extractelement <16 x i32> %423, i64 12
  %add324.12.1.2 = or disjoint i32 %mul323.12.2, %add317.reass.1
  %idxprom325.12.1.2 = zext nneg i32 %add324.12.1.2 to i64
  %arrayidx326.12.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.12.1.2
  store i32 %vecext322.12.1.2, ptr addrspace(1) %arrayidx326.12.1.2, align 4, !tbaa !14
  %vecext322.13.1.2 = extractelement <16 x i32> %423, i64 13
  %add324.13.1.2 = or disjoint i32 %mul323.13.2, %add317.reass.1
  %idxprom325.13.1.2 = zext nneg i32 %add324.13.1.2 to i64
  %arrayidx326.13.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.13.1.2
  store i32 %vecext322.13.1.2, ptr addrspace(1) %arrayidx326.13.1.2, align 4, !tbaa !14
  %vecext322.14.1.2 = extractelement <16 x i32> %423, i64 14
  %add324.14.1.2 = or disjoint i32 %mul323.14.2, %add317.reass.1
  %idxprom325.14.1.2 = zext nneg i32 %add324.14.1.2 to i64
  %arrayidx326.14.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.14.1.2
  store i32 %vecext322.14.1.2, ptr addrspace(1) %arrayidx326.14.1.2, align 4, !tbaa !14
  %vecext322.15.1.2 = extractelement <16 x i32> %423, i64 15
  %add324.15.1.2 = or disjoint i32 %mul323.15.2, %add317.reass.1
  %idxprom325.15.1.2 = zext nneg i32 %add324.15.1.2 to i64
  %arrayidx326.15.1.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.15.1.2
  store i32 %vecext322.15.1.2, ptr addrspace(1) %arrayidx326.15.1.2, align 4, !tbaa !14
  %add307.reass.3 = add nuw nsw i32 %invariant.op519, 192
  %vecext322.3932 = extractelement <16 x i32> %431, i64 0
  %mul323.3933 = shl nuw nsw i32 %add307.reass.3, 7
  %add324.3934 = or disjoint i32 %mul323.3933, %invariant.op517
  %idxprom325.3935 = zext nneg i32 %add324.3934 to i64
  %arrayidx326.3936 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.3935
  store i32 %vecext322.3932, ptr addrspace(1) %arrayidx326.3936, align 4, !tbaa !14
  %vecext322.1.3 = extractelement <16 x i32> %431, i64 1
  %add309.1.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.1.3 = or disjoint i32 %add309.1.3, 128
  %add324.1.3 = or disjoint i32 %mul323.1.3, %invariant.op517
  %idxprom325.1.3 = zext nneg i32 %add324.1.3 to i64
  %arrayidx326.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.1.3
  store i32 %vecext322.1.3, ptr addrspace(1) %arrayidx326.1.3, align 4, !tbaa !14
  %vecext322.2.3 = extractelement <16 x i32> %431, i64 2
  %add309.2.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.2.3 = or disjoint i32 %add309.2.3, 256
  %add324.2.3 = or disjoint i32 %mul323.2.3, %invariant.op517
  %idxprom325.2.3 = zext nneg i32 %add324.2.3 to i64
  %arrayidx326.2.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.2.3
  store i32 %vecext322.2.3, ptr addrspace(1) %arrayidx326.2.3, align 4, !tbaa !14
  %vecext322.3.3 = extractelement <16 x i32> %431, i64 3
  %add309.3.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.3.3 = or disjoint i32 %add309.3.3, 384
  %add324.3.3 = or disjoint i32 %mul323.3.3, %invariant.op517
  %idxprom325.3.3 = zext nneg i32 %add324.3.3 to i64
  %arrayidx326.3.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.3.3
  store i32 %vecext322.3.3, ptr addrspace(1) %arrayidx326.3.3, align 4, !tbaa !14
  %vecext322.4.3 = extractelement <16 x i32> %431, i64 4
  %add312.4.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.4.3 = or disjoint i32 %add312.4.3, 1024
  %add324.4.3 = or disjoint i32 %mul323.4.3, %invariant.op517
  %idxprom325.4.3 = zext nneg i32 %add324.4.3 to i64
  %arrayidx326.4.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.4.3
  store i32 %vecext322.4.3, ptr addrspace(1) %arrayidx326.4.3, align 4, !tbaa !14
  %vecext322.5.3 = extractelement <16 x i32> %431, i64 5
  %add312.5.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.5.3 = or disjoint i32 %add312.5.3, 1152
  %add324.5.3 = or disjoint i32 %mul323.5.3, %invariant.op517
  %idxprom325.5.3 = zext nneg i32 %add324.5.3 to i64
  %arrayidx326.5.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.5.3
  store i32 %vecext322.5.3, ptr addrspace(1) %arrayidx326.5.3, align 4, !tbaa !14
  %vecext322.6.3 = extractelement <16 x i32> %431, i64 6
  %add312.6.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.6.3 = or disjoint i32 %add312.6.3, 1280
  %add324.6.3 = or disjoint i32 %mul323.6.3, %invariant.op517
  %idxprom325.6.3 = zext nneg i32 %add324.6.3 to i64
  %arrayidx326.6.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.6.3
  store i32 %vecext322.6.3, ptr addrspace(1) %arrayidx326.6.3, align 4, !tbaa !14
  %vecext322.7.3 = extractelement <16 x i32> %431, i64 7
  %add312.7.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.7.3 = or disjoint i32 %add312.7.3, 1408
  %add324.7.3 = or disjoint i32 %mul323.7.3, %invariant.op517
  %idxprom325.7.3 = zext nneg i32 %add324.7.3 to i64
  %arrayidx326.7.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.7.3
  store i32 %vecext322.7.3, ptr addrspace(1) %arrayidx326.7.3, align 4, !tbaa !14
  %vecext322.8.3 = extractelement <16 x i32> %431, i64 8
  %add312.8.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.8.3 = or disjoint i32 %add312.8.3, 2048
  %add324.8.3 = or disjoint i32 %mul323.8.3, %invariant.op517
  %idxprom325.8.3 = zext nneg i32 %add324.8.3 to i64
  %arrayidx326.8.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.8.3
  store i32 %vecext322.8.3, ptr addrspace(1) %arrayidx326.8.3, align 4, !tbaa !14
  %vecext322.9.3 = extractelement <16 x i32> %431, i64 9
  %add312.9.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.9.3 = or disjoint i32 %add312.9.3, 2176
  %add324.9.3 = or disjoint i32 %mul323.9.3, %invariant.op517
  %idxprom325.9.3 = zext nneg i32 %add324.9.3 to i64
  %arrayidx326.9.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.9.3
  store i32 %vecext322.9.3, ptr addrspace(1) %arrayidx326.9.3, align 4, !tbaa !14
  %vecext322.10.3 = extractelement <16 x i32> %431, i64 10
  %add312.10.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.10.3 = or disjoint i32 %add312.10.3, 2304
  %add324.10.3 = or disjoint i32 %mul323.10.3, %invariant.op517
  %idxprom325.10.3 = zext nneg i32 %add324.10.3 to i64
  %arrayidx326.10.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.10.3
  store i32 %vecext322.10.3, ptr addrspace(1) %arrayidx326.10.3, align 4, !tbaa !14
  %vecext322.11.3 = extractelement <16 x i32> %431, i64 11
  %add312.11.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.11.3 = or disjoint i32 %add312.11.3, 2432
  %add324.11.3 = or disjoint i32 %mul323.11.3, %invariant.op517
  %idxprom325.11.3 = zext nneg i32 %add324.11.3 to i64
  %arrayidx326.11.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.11.3
  store i32 %vecext322.11.3, ptr addrspace(1) %arrayidx326.11.3, align 4, !tbaa !14
  %vecext322.12.3 = extractelement <16 x i32> %431, i64 12
  %add312.12.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.12.3 = or disjoint i32 %add312.12.3, 3072
  %add324.12.3 = or disjoint i32 %mul323.12.3, %invariant.op517
  %idxprom325.12.3 = zext nneg i32 %add324.12.3 to i64
  %arrayidx326.12.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.12.3
  store i32 %vecext322.12.3, ptr addrspace(1) %arrayidx326.12.3, align 4, !tbaa !14
  %vecext322.13.3 = extractelement <16 x i32> %431, i64 13
  %add312.13.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.13.3 = or disjoint i32 %add312.13.3, 3200
  %add324.13.3 = or disjoint i32 %mul323.13.3, %invariant.op517
  %idxprom325.13.3 = zext nneg i32 %add324.13.3 to i64
  %arrayidx326.13.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.13.3
  store i32 %vecext322.13.3, ptr addrspace(1) %arrayidx326.13.3, align 4, !tbaa !14
  %vecext322.14.3 = extractelement <16 x i32> %431, i64 14
  %add312.14.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.14.3 = or disjoint i32 %add312.14.3, 3328
  %add324.14.3 = or disjoint i32 %mul323.14.3, %invariant.op517
  %idxprom325.14.3 = zext nneg i32 %add324.14.3 to i64
  %arrayidx326.14.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.14.3
  store i32 %vecext322.14.3, ptr addrspace(1) %arrayidx326.14.3, align 4, !tbaa !14
  %vecext322.15.3 = extractelement <16 x i32> %431, i64 15
  %add312.15.3 = shl nuw nsw i32 %add307.reass.3, 7
  %mul323.15.3 = or disjoint i32 %add312.15.3, 3456
  %add324.15.3 = or disjoint i32 %mul323.15.3, %invariant.op517
  %idxprom325.15.3 = zext nneg i32 %add324.15.3 to i64
  %arrayidx326.15.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.15.3
  store i32 %vecext322.15.3, ptr addrspace(1) %arrayidx326.15.3, align 4, !tbaa !14
  %vecext322.1817.3 = extractelement <16 x i32> %439, i64 0
  %add324.1819.3 = or disjoint i32 %mul323.3933, %add317.reass.1
  %idxprom325.1820.3 = zext nneg i32 %add324.1819.3 to i64
  %arrayidx326.1821.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.1820.3
  store i32 %vecext322.1817.3, ptr addrspace(1) %arrayidx326.1821.3, align 4, !tbaa !14
  %vecext322.1.1.3 = extractelement <16 x i32> %439, i64 1
  %add324.1.1.3 = or disjoint i32 %mul323.1.3, %add317.reass.1
  %idxprom325.1.1.3 = zext nneg i32 %add324.1.1.3 to i64
  %arrayidx326.1.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.1.1.3
  store i32 %vecext322.1.1.3, ptr addrspace(1) %arrayidx326.1.1.3, align 4, !tbaa !14
  %vecext322.2.1.3 = extractelement <16 x i32> %439, i64 2
  %add324.2.1.3 = or disjoint i32 %mul323.2.3, %add317.reass.1
  %idxprom325.2.1.3 = zext nneg i32 %add324.2.1.3 to i64
  %arrayidx326.2.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.2.1.3
  store i32 %vecext322.2.1.3, ptr addrspace(1) %arrayidx326.2.1.3, align 4, !tbaa !14
  %vecext322.3.1.3 = extractelement <16 x i32> %439, i64 3
  %add324.3.1.3 = or disjoint i32 %mul323.3.3, %add317.reass.1
  %idxprom325.3.1.3 = zext nneg i32 %add324.3.1.3 to i64
  %arrayidx326.3.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.3.1.3
  store i32 %vecext322.3.1.3, ptr addrspace(1) %arrayidx326.3.1.3, align 4, !tbaa !14
  %vecext322.4.1.3 = extractelement <16 x i32> %439, i64 4
  %add324.4.1.3 = or disjoint i32 %mul323.4.3, %add317.reass.1
  %idxprom325.4.1.3 = zext nneg i32 %add324.4.1.3 to i64
  %arrayidx326.4.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.4.1.3
  store i32 %vecext322.4.1.3, ptr addrspace(1) %arrayidx326.4.1.3, align 4, !tbaa !14
  %vecext322.5.1.3 = extractelement <16 x i32> %439, i64 5
  %add324.5.1.3 = or disjoint i32 %mul323.5.3, %add317.reass.1
  %idxprom325.5.1.3 = zext nneg i32 %add324.5.1.3 to i64
  %arrayidx326.5.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.5.1.3
  store i32 %vecext322.5.1.3, ptr addrspace(1) %arrayidx326.5.1.3, align 4, !tbaa !14
  %vecext322.6.1.3 = extractelement <16 x i32> %439, i64 6
  %add324.6.1.3 = or disjoint i32 %mul323.6.3, %add317.reass.1
  %idxprom325.6.1.3 = zext nneg i32 %add324.6.1.3 to i64
  %arrayidx326.6.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.6.1.3
  store i32 %vecext322.6.1.3, ptr addrspace(1) %arrayidx326.6.1.3, align 4, !tbaa !14
  %vecext322.7.1.3 = extractelement <16 x i32> %439, i64 7
  %add324.7.1.3 = or disjoint i32 %mul323.7.3, %add317.reass.1
  %idxprom325.7.1.3 = zext nneg i32 %add324.7.1.3 to i64
  %arrayidx326.7.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.7.1.3
  store i32 %vecext322.7.1.3, ptr addrspace(1) %arrayidx326.7.1.3, align 4, !tbaa !14
  %vecext322.8.1.3 = extractelement <16 x i32> %439, i64 8
  %add324.8.1.3 = or disjoint i32 %mul323.8.3, %add317.reass.1
  %idxprom325.8.1.3 = zext nneg i32 %add324.8.1.3 to i64
  %arrayidx326.8.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.8.1.3
  store i32 %vecext322.8.1.3, ptr addrspace(1) %arrayidx326.8.1.3, align 4, !tbaa !14
  %vecext322.9.1.3 = extractelement <16 x i32> %439, i64 9
  %add324.9.1.3 = or disjoint i32 %mul323.9.3, %add317.reass.1
  %idxprom325.9.1.3 = zext nneg i32 %add324.9.1.3 to i64
  %arrayidx326.9.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.9.1.3
  store i32 %vecext322.9.1.3, ptr addrspace(1) %arrayidx326.9.1.3, align 4, !tbaa !14
  %vecext322.10.1.3 = extractelement <16 x i32> %439, i64 10
  %add324.10.1.3 = or disjoint i32 %mul323.10.3, %add317.reass.1
  %idxprom325.10.1.3 = zext nneg i32 %add324.10.1.3 to i64
  %arrayidx326.10.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.10.1.3
  store i32 %vecext322.10.1.3, ptr addrspace(1) %arrayidx326.10.1.3, align 4, !tbaa !14
  %vecext322.11.1.3 = extractelement <16 x i32> %439, i64 11
  %add324.11.1.3 = or disjoint i32 %mul323.11.3, %add317.reass.1
  %idxprom325.11.1.3 = zext nneg i32 %add324.11.1.3 to i64
  %arrayidx326.11.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.11.1.3
  store i32 %vecext322.11.1.3, ptr addrspace(1) %arrayidx326.11.1.3, align 4, !tbaa !14
  %vecext322.12.1.3 = extractelement <16 x i32> %439, i64 12
  %add324.12.1.3 = or disjoint i32 %mul323.12.3, %add317.reass.1
  %idxprom325.12.1.3 = zext nneg i32 %add324.12.1.3 to i64
  %arrayidx326.12.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.12.1.3
  store i32 %vecext322.12.1.3, ptr addrspace(1) %arrayidx326.12.1.3, align 4, !tbaa !14
  %vecext322.13.1.3 = extractelement <16 x i32> %439, i64 13
  %add324.13.1.3 = or disjoint i32 %mul323.13.3, %add317.reass.1
  %idxprom325.13.1.3 = zext nneg i32 %add324.13.1.3 to i64
  %arrayidx326.13.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.13.1.3
  store i32 %vecext322.13.1.3, ptr addrspace(1) %arrayidx326.13.1.3, align 4, !tbaa !14
  %vecext322.14.1.3 = extractelement <16 x i32> %439, i64 14
  %add324.14.1.3 = or disjoint i32 %mul323.14.3, %add317.reass.1
  %idxprom325.14.1.3 = zext nneg i32 %add324.14.1.3 to i64
  %arrayidx326.14.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.14.1.3
  store i32 %vecext322.14.1.3, ptr addrspace(1) %arrayidx326.14.1.3, align 4, !tbaa !14
  %vecext322.15.1.3 = extractelement <16 x i32> %439, i64 15
  %add324.15.1.3 = or disjoint i32 %mul323.15.3, %add317.reass.1
  %idxprom325.15.1.3 = zext nneg i32 %add324.15.1.3 to i64
  %arrayidx326.15.1.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr13, i64 %idxprom325.15.1.3
  store i32 %vecext322.15.1.3, ptr addrspace(1) %arrayidx326.15.1.3, align 4, !tbaa !14
  ret void
}

; Function Attrs: convergent mustprogress nocallback nocreateundeforpoison nofree nosync nounwind willreturn memory(none)
declare <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32, i32, <16 x i32>, i32 immarg, i32 immarg, i32 immarg) #1

; Function Attrs: convergent mustprogress nocallback nofree nounwind willreturn
declare void @llvm.amdgcn.s.barrier() #2

; Function Attrs: mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare noundef range(i32 0, 1024) i32 @llvm.amdgcn.workitem.id.x() #3

; Function Attrs: mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare noundef i32 @llvm.amdgcn.workgroup.id.x() #3

attributes #0 = { convergent mustprogress norecurse nounwind willreturn uwtable "amdgpu-agpr-alloc"="0" "amdgpu-flat-work-group-size"="1,256" "amdgpu-no-cluster-id-x" "amdgpu-no-cluster-id-y" "amdgpu-no-cluster-id-z" "amdgpu-no-completion-action" "amdgpu-no-default-queue" "amdgpu-no-dispatch-id" "amdgpu-no-dispatch-ptr" "amdgpu-no-flat-scratch-init" "amdgpu-no-heap-ptr" "amdgpu-no-hostcall-ptr" "amdgpu-no-implicitarg-ptr" "amdgpu-no-lds-kernel-id" "amdgpu-no-multigrid-sync-arg" "amdgpu-no-queue-ptr" "amdgpu-no-workgroup-id-x" "amdgpu-no-workgroup-id-y" "amdgpu-no-workgroup-id-z" "amdgpu-no-workitem-id-x" "amdgpu-no-workitem-id-y" "amdgpu-no-workitem-id-z" "amdgpu-no-wwm" "amdgpu-waves-per-eu"="2,2" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="gfx90a" "uniform-work-group-size" }
attributes #1 = { convergent mustprogress nocallback nocreateundeforpoison nofree nosync nounwind willreturn memory(none) }
attributes #2 = { convergent mustprogress nocallback nofree nounwind willreturn }
attributes #3 = { mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!llvm.module.flags = !{!0, !1, !2, !3, !4}
!llvm.ident = !{!5, !6}
!llvm.errno.tbaa = !{!7}
!opencl.ocl.version = !{!12}

!0 = !{i32 1, !"amdhsa_code_object_version", i32 600}
!1 = !{i32 1, !"amdgpu_printf_kind", !"hostcall"}
!2 = !{i32 8, !"PIC Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{i32 1, !"wchar_size", i32 4}
!5 = !{!"clang version 24.0.0git (git@github-llvm-mi210:Vasili-Sk/llvm-mi210.git 2d98da4cf3fbb01d12dd08644a2f0507225c80ed)"}
!6 = !{!"AMD clang version 22.0.0git (https://github.com/RadeonOpenCompute/llvm-project roc-7.2.1 26084 f58b06dce1f9c15707c5f808fd002e18c2accf7e)"}
!7 = !{!8, !9, i64 0}
!8 = !{!"__libc_errno", !9, i64 0}
!9 = !{!"int", !10, i64 0}
!10 = !{!"omnipotent char", !11, i64 0}
!11 = !{!"Simple C++ TBAA"}
!12 = !{i32 2, i32 0}
!13 = !{!10, !10, i64 0}
!14 = !{!9, !9, i64 0}
