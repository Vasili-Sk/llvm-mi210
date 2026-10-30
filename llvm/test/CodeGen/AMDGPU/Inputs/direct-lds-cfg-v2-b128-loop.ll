; ModuleID = '/home/vasilisk/llama_build/spec-test/asm/ck_lab/direct_lds_v2/cfg_v2_b128_loop.cu'
source_filename = "/home/vasilisk/llama_build/spec-test/asm/ck_lab/direct_lds_v2/cfg_v2_b128_loop.cu"
target datalayout = "e-m:e-p:64:64-p1:64:64-p2:32:32-p3:32:32-p4:64:64-p5:32:32-p6:32:32-p7:160:256:256:32-p8:128:128:128:48-p9:192:256:256:32-p10:32:32-p11:32:32-p12:32:32-p13:32:32-p14:32:32-p15:32:32-i64:64-v16:16-v24:32-v32:32-v48:64-v96:128-v192:256-v256:256-v512:512-v1024:1024-v2048:2048-n32:64-S32-A5-G1-ni:7:8:9"
target triple = "amdgpu9.0a-amd-amdhsa"

@_ZZ16cfg_v2_b128_loopE4tile = internal unnamed_addr addrspace(3) global [6144 x i32] undef, align 1024
@__hip_cuid_a1ad42bdf3d3a430 = addrspace(1) global i8 0
@llvm.compiler.used = appending addrspace(1) global [1 x ptr] [ptr addrspacecast (ptr addrspace(1) @__hip_cuid_a1ad42bdf3d3a430 to ptr)], section "llvm.metadata"

; Function Attrs: convergent mustprogress norecurse nounwind uwtable
define protected amdgpu_kernel void @cfg_v2_b128_loop(ptr addrspace(1) noalias nofree noundef readonly captures(none) %a.coerce, ptr addrspace(1) noalias nofree noundef readonly captures(none) %b.coerce, ptr addrspace(1) noalias nofree noundef writeonly captures(none) %operands.coerce, ptr addrspace(1) noalias nofree noundef writeonly %numeric.coerce, i64 noundef %trips) local_unnamed_addr #0 {
entry:
  %0 = add i64 %trips, -65
  %or.cond = icmp ult i64 %0, -64
  br i1 %or.cond, label %return, label %if.end

if.end:                                           ; preds = %entry
  %1 = tail call noundef i32 @llvm.amdgcn.workgroup.id.x()
  %conv = zext i32 %1 to i64
  %add.ptr.idx = mul nuw nsw i64 %conv, 2129920
  %add.ptr = getelementptr inbounds nuw i8, ptr addrspace(1) %a.coerce, i64 %add.ptr.idx
  %add.ptr9.idx = mul nuw nsw i64 %conv, 1064960
  %add.ptr9 = getelementptr inbounds nuw i8, ptr addrspace(1) %b.coerce, i64 %add.ptr9.idx
  %mul10 = shl nuw nsw i64 %trips, 1
  %add = add nuw nsw i64 %mul10, 2
  %mul11 = mul nuw nsw i64 %conv, 49152
  %add.ptr14.idx = mul nuw nsw i64 %mul11, %add
  %add.ptr14 = getelementptr inbounds nuw i8, ptr addrspace(1) %operands.coerce, i64 %add.ptr14.idx
  %add.ptr17.idx = shl nuw nsw i64 %conv, 17
  %2 = tail call noundef range(i32 0, 1024) i32 @llvm.amdgcn.workitem.id.x()
  %shr = lshr i32 %2, 7
  %shr19 = lshr i32 %2, 6
  %and20 = and i32 %shr19, 1
  %shr.i = and i32 %2, 1020
  %mul5.i = mul nuw nsw i32 %shr.i, 520
  %and.i = and i32 %2, 3
  %add6.i = or disjoint i32 %mul5.i, %and.i
  %idxprom.i = zext nneg i32 %add6.i to i64
  %arrayidx.i = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom.i
  %3 = load <4 x i32>, ptr addrspace(1) %arrayidx.i, align 16, !tbaa !13
  %mul5.1.i = add nuw nsw i32 %mul5.i, 520
  %add6.1.i = or disjoint i32 %mul5.1.i, %and.i
  %idxprom.1.i = zext nneg i32 %add6.1.i to i64
  %arrayidx.1.i = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom.1.i
  %4 = load <4 x i32>, ptr addrspace(1) %arrayidx.1.i, align 16, !tbaa !13
  %mul5.2.i = add nuw nsw i32 %mul5.i, 1040
  %add6.2.i = or disjoint i32 %mul5.2.i, %and.i
  %idxprom.2.i = zext nneg i32 %add6.2.i to i64
  %arrayidx.2.i = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom.2.i
  %5 = load <4 x i32>, ptr addrspace(1) %arrayidx.2.i, align 16, !tbaa !13
  %add.3.i = or i32 %2, 3
  %mul5.3.i = mul nuw nsw i32 %add.3.i, 520
  %add6.3.i = or disjoint i32 %mul5.3.i, %and.i
  %idxprom.3.i = zext nneg i32 %add6.3.i to i64
  %arrayidx.3.i = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %idxprom.3.i
  %6 = load <4 x i32>, ptr addrspace(1) %arrayidx.3.i, align 16, !tbaa !13
  %7 = lshr i32 %2, 1
  %mul18.i = and i32 %7, 510
  %mul20.i = mul nuw nsw i32 %mul18.i, 520
  %add22.i = or disjoint i32 %mul20.i, %and.i
  %idxprom23.i = zext nneg i32 %add22.i to i64
  %arrayidx24.i = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr9, i64 %idxprom23.i
  %8 = load <4 x i32>, ptr addrspace(1) %arrayidx24.i, align 16, !tbaa !13
  %add19.1.i = or i32 %7, 1
  %mul20.1.i = mul nuw nsw i32 %add19.1.i, 520
  %add22.1.i = or disjoint i32 %mul20.1.i, %and.i
  %idxprom23.1.i = zext nneg i32 %add22.1.i to i64
  %arrayidx24.1.i = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr9, i64 %idxprom23.1.i
  %9 = load <4 x i32>, ptr addrspace(1) %arrayidx24.1.i, align 16, !tbaa !13
  %and.i91 = shl nuw nsw i32 %2, 1
  %mul1.i.i = and i32 %and.i91, 6
  %mul.i.i = shl nuw nsw i32 %shr.i, 6
  %and3.i45.i = xor i32 %7, %and.i91
  %xor.i.i = shl nuw nsw i32 %and3.i45.i, 4
  %mul4.i.i = and i32 %xor.i.i, 96
  %10 = getelementptr i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_loopE4tile, i32 %mul4.i.i
  %add.ptr.i = getelementptr i8, ptr addrspace(3) %10, i32 %mul.i.i
  store <4 x i32> %3, ptr addrspace(3) %add.ptr.i, align 32, !tbaa !13
  %add.i.1.i = or disjoint i32 %mul1.i.i, 1
  %and3.i.1.i = and i32 %7, 6
  %xor.i.1.i = xor i32 %add.i.1.i, %and3.i.1.i
  %mul4.i.1.i = shl nuw nsw i32 %xor.i.1.i, 4
  %11 = getelementptr i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_loopE4tile, i32 %mul4.i.1.i
  %add.ptr.1.i = getelementptr i8, ptr addrspace(3) %11, i32 %mul.i.i
  store <4 x i32> %4, ptr addrspace(3) %add.ptr.1.i, align 16, !tbaa !13
  %mul.i.2.i = shl nuw nsw i32 %add19.1.i, 7
  %and3.i.2.i = and i32 %add19.1.i, 7
  %xor.i.2.i = xor i32 %and3.i.2.i, %mul1.i.i
  %mul4.i.2.i = shl nuw nsw i32 %xor.i.2.i, 4
  %12 = getelementptr i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_loopE4tile, i32 %mul4.i.2.i
  %add.ptr.2.i = getelementptr i8, ptr addrspace(3) %12, i32 %mul.i.2.i
  store <4 x i32> %5, ptr addrspace(3) %add.ptr.2.i, align 16, !tbaa !13
  %xor.i.3.i = xor i32 %and3.i.2.i, %add.i.1.i
  %mul4.i.3.i = shl nuw nsw i32 %xor.i.3.i, 4
  %13 = getelementptr i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_loopE4tile, i32 %mul4.i.3.i
  %add.ptr.3.i = getelementptr i8, ptr addrspace(3) %13, i32 %mul.i.2.i
  store <4 x i32> %6, ptr addrspace(3) %add.ptr.3.i, align 32, !tbaa !13
  %shr.i34.i = lshr i32 %2, 2
  %mul.i35.i = shl nuw nsw i32 %shr.i34.i, 7
  %and3.i39.i = and i32 %shr.i34.i, 7
  %invariant.gep.i = getelementptr i8, ptr addrspace(3) getelementptr inbounds nuw (i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_loopE4tile, i32 16384), i32 %mul.i35.i
  %xor.i40.i = xor i32 %mul1.i.i, %and3.i39.i
  %mul4.i41.i = shl nuw nsw i32 %xor.i40.i, 4
  %gep.i = getelementptr i8, ptr addrspace(3) %invariant.gep.i, i32 %mul4.i41.i
  store <4 x i32> %8, ptr addrspace(3) %gep.i, align 16, !tbaa !13
  %xor.i40.1.i = xor i32 %add.i.1.i, %and3.i39.i
  %mul4.i41.1.i = shl nuw nsw i32 %xor.i40.1.i, 4
  %gep.1.i = getelementptr i8, ptr addrspace(3) %invariant.gep.i, i32 %mul4.i41.1.i
  store <4 x i32> %9, ptr addrspace(3) %gep.1.i, align 16, !tbaa !13
  %add.ptr.i93 = getelementptr inbounds nuw i8, ptr addrspace(1) %add.ptr, i64 64
  %arrayidx.i99 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr.i93, i64 %idxprom.i
  %14 = load <4 x i32>, ptr addrspace(1) %arrayidx.i99, align 16, !tbaa !13
  %arrayidx.1.i105 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr.i93, i64 %idxprom.1.i
  %15 = load <4 x i32>, ptr addrspace(1) %arrayidx.1.i105, align 16, !tbaa !13
  %arrayidx.2.i112 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr.i93, i64 %idxprom.2.i
  %16 = load <4 x i32>, ptr addrspace(1) %arrayidx.2.i112, align 16, !tbaa !13
  %arrayidx.3.i119 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr.i93, i64 %idxprom.3.i
  %17 = load <4 x i32>, ptr addrspace(1) %arrayidx.3.i119, align 16, !tbaa !13
  %add.ptr3.i = getelementptr inbounds nuw i8, ptr addrspace(1) %add.ptr9, i64 64
  %arrayidx24.i126 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr3.i, i64 %idxprom23.i
  %18 = load <4 x i32>, ptr addrspace(1) %arrayidx24.i126, align 16, !tbaa !13
  %arrayidx24.1.i132 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr3.i, i64 %idxprom23.1.i
  %19 = load <4 x i32>, ptr addrspace(1) %arrayidx24.1.i132, align 16, !tbaa !13
  %20 = shl nuw nsw i32 %shr, 11
  %and.i135 = shl nuw nsw i32 %2, 6
  %21 = and i32 %and.i135, 1920
  %and = lshr i32 %2, 3
  %mul1.i.i136 = and i32 %and, 4
  %and.i.i = and i32 %2, 1
  %add.i.i = or disjoint i32 %mul1.i.i136, %and.i.i
  %and3.i.i = and i32 %7, 7
  %xor.i.i137 = xor i32 %add.i.i, %and3.i.i
  %mul4.i.i138 = shl nuw nsw i32 %xor.i.i137, 4
  %22 = getelementptr i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_loopE4tile, i32 %mul4.i.i138
  %23 = getelementptr i8, ptr addrspace(3) %22, i32 %20
  %add.ptr.i139 = getelementptr i8, ptr addrspace(3) %23, i32 %21
  %conv.i = zext nneg i32 %2 to i64
  %add.i.1.i142 = or disjoint i32 %add.i.i, 2
  %xor.i.1.i144 = xor i32 %add.i.1.i142, %and3.i.i
  %mul4.i.1.i145 = shl nuw nsw i32 %xor.i.1.i144, 4
  %24 = getelementptr i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_loopE4tile, i32 %mul4.i.1.i145
  %25 = getelementptr i8, ptr addrspace(3) %24, i32 %20
  %add.ptr.1.i146 = getelementptr i8, ptr addrspace(3) %25, i32 %21
  %26 = getelementptr i8, ptr addrspace(3) %23, i32 4096
  %add.ptr.1187.i = getelementptr i8, ptr addrspace(3) %26, i32 %21
  %27 = getelementptr i8, ptr addrspace(3) %25, i32 4096
  %add.ptr.1.1.i = getelementptr i8, ptr addrspace(3) %27, i32 %21
  %28 = getelementptr i8, ptr addrspace(3) %23, i32 8192
  %add.ptr.2.i154 = getelementptr i8, ptr addrspace(3) %28, i32 %21
  %29 = getelementptr i8, ptr addrspace(3) %25, i32 8192
  %add.ptr.1.2.i = getelementptr i8, ptr addrspace(3) %29, i32 %21
  %30 = getelementptr i8, ptr addrspace(3) %23, i32 12288
  %add.ptr.3.i161 = getelementptr i8, ptr addrspace(3) %30, i32 %21
  %31 = getelementptr i8, ptr addrspace(3) %25, i32 12288
  %add.ptr.1.3.i = getelementptr i8, ptr addrspace(3) %31, i32 %21
  %32 = shl nuw nsw i32 %and20, 11
  %33 = getelementptr i8, ptr addrspace(3) getelementptr inbounds nuw (i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_loopE4tile, i32 16384), i32 %mul4.i.i138
  %34 = getelementptr i8, ptr addrspace(3) %33, i32 %32
  %add.ptr48.i = getelementptr i8, ptr addrspace(3) %34, i32 %21
  %35 = getelementptr i8, ptr addrspace(3) getelementptr inbounds nuw (i8, ptr addrspace(3) @_ZZ16cfg_v2_b128_loopE4tile, i32 16384), i32 %mul4.i.1.i145
  %36 = getelementptr i8, ptr addrspace(3) %35, i32 %32
  %add.ptr48.1.i = getelementptr i8, ptr addrspace(3) %36, i32 %21
  %37 = getelementptr i8, ptr addrspace(3) %34, i32 4096
  %add.ptr48.1201.i = getelementptr i8, ptr addrspace(3) %37, i32 %21
  %38 = getelementptr i8, ptr addrspace(3) %36, i32 4096
  %add.ptr48.1.1.i = getelementptr i8, ptr addrspace(3) %38, i32 %21
  %invariant.op = add nuw nsw i64 %conv.i, 256
  br label %do.body

do.body:                                          ; preds = %do.body, %if.end
  %accum.sroa.171.0 = phi <16 x i32> [ zeroinitializer, %if.end ], [ %208, %do.body ]
  %accum.sroa.147.0 = phi <16 x i32> [ zeroinitializer, %if.end ], [ %200, %do.body ]
  %accum.sroa.123.0 = phi <16 x i32> [ zeroinitializer, %if.end ], [ %192, %do.body ]
  %accum.sroa.99.0 = phi <16 x i32> [ zeroinitializer, %if.end ], [ %184, %do.body ]
  %accum.sroa.75.0 = phi <16 x i32> [ zeroinitializer, %if.end ], [ %176, %do.body ]
  %accum.sroa.51.0 = phi <16 x i32> [ zeroinitializer, %if.end ], [ %168, %do.body ]
  %accum.sroa.27.0 = phi <16 x i32> [ zeroinitializer, %if.end ], [ %160, %do.body ]
  %accum.sroa.0.0 = phi <16 x i32> [ zeroinitializer, %if.end ], [ %152, %do.body ]
  %aq.sroa.30.0 = phi <4 x i32> [ %17, %if.end ], [ %212, %do.body ]
  %aq.sroa.26.0 = phi <4 x i32> [ %16, %if.end ], [ %211, %do.body ]
  %aq.sroa.22.0 = phi <4 x i32> [ %15, %if.end ], [ %210, %do.body ]
  %aq.sroa.18.0 = phi <4 x i32> [ %14, %if.end ], [ %209, %do.body ]
  %bq.sroa.14.0 = phi <4 x i32> [ %19, %if.end ], [ %214, %do.body ]
  %bq.sroa.10.0 = phi <4 x i32> [ %18, %if.end ], [ %213, %do.body ]
  %i.0 = phi i64 [ 0, %if.end ], [ %add21, %do.body ]
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %mul16.i = shl nuw nsw i64 %i.0, 8
  %39 = load <4 x i32>, ptr addrspace(3) %add.ptr.i139, align 16, !tbaa !13
  %add17.i = add nuw nsw i64 %mul16.i, %conv.i
  %.idx159.i = mul nuw nsw i64 %add17.i, 192
  %40 = getelementptr i8, ptr addrspace(1) %add.ptr14, i64 %.idx159.i
  store <4 x i32> %39, ptr addrspace(1) %40, align 16, !tbaa !13
  %41 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.i146, align 16, !tbaa !13
  %arrayidx24.1.i147 = getelementptr inbounds nuw i8, ptr addrspace(1) %40, i64 16
  store <4 x i32> %41, ptr addrspace(1) %arrayidx24.1.i147, align 16, !tbaa !13
  %42 = load <4 x i32>, ptr addrspace(3) %add.ptr.1187.i, align 16, !tbaa !13
  %43 = getelementptr i8, ptr addrspace(1) %40, i64 32
  store <4 x i32> %42, ptr addrspace(1) %43, align 16, !tbaa !13
  %44 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.1.i, align 16, !tbaa !13
  %arrayidx24.1.1.i = getelementptr i8, ptr addrspace(1) %40, i64 48
  store <4 x i32> %44, ptr addrspace(1) %arrayidx24.1.1.i, align 16, !tbaa !13
  %45 = load <4 x i32>, ptr addrspace(3) %add.ptr.2.i154, align 16, !tbaa !13
  %46 = getelementptr i8, ptr addrspace(1) %40, i64 64
  store <4 x i32> %45, ptr addrspace(1) %46, align 16, !tbaa !13
  %47 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.2.i, align 16, !tbaa !13
  %arrayidx24.1.2.i = getelementptr i8, ptr addrspace(1) %40, i64 80
  store <4 x i32> %47, ptr addrspace(1) %arrayidx24.1.2.i, align 16, !tbaa !13
  %48 = load <4 x i32>, ptr addrspace(3) %add.ptr.3.i161, align 16, !tbaa !13
  %49 = getelementptr i8, ptr addrspace(1) %40, i64 96
  store <4 x i32> %48, ptr addrspace(1) %49, align 16, !tbaa !13
  %50 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.3.i, align 16, !tbaa !13
  %arrayidx24.1.3.i = getelementptr i8, ptr addrspace(1) %40, i64 112
  store <4 x i32> %50, ptr addrspace(1) %arrayidx24.1.3.i, align 16, !tbaa !13
  %51 = load <4 x i32>, ptr addrspace(3) %add.ptr48.i, align 16, !tbaa !13
  %52 = getelementptr i8, ptr addrspace(1) %40, i64 128
  store <4 x i32> %51, ptr addrspace(1) %52, align 16, !tbaa !13
  %53 = load <4 x i32>, ptr addrspace(3) %add.ptr48.1.i, align 16, !tbaa !13
  %arrayidx67.1.i = getelementptr i8, ptr addrspace(1) %40, i64 144
  store <4 x i32> %53, ptr addrspace(1) %arrayidx67.1.i, align 16, !tbaa !13
  %54 = load <4 x i32>, ptr addrspace(3) %add.ptr48.1201.i, align 16, !tbaa !13
  %55 = getelementptr i8, ptr addrspace(1) %40, i64 160
  store <4 x i32> %54, ptr addrspace(1) %55, align 16, !tbaa !13
  %56 = load <4 x i32>, ptr addrspace(3) %add.ptr48.1.1.i, align 16, !tbaa !13
  %arrayidx67.1.1.i = getelementptr i8, ptr addrspace(1) %40, i64 176
  store <4 x i32> %56, ptr addrspace(1) %arrayidx67.1.1.i, align 16, !tbaa !13
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %vecext.i = extractelement <4 x i32> %39, i64 0
  %vecext101.i = extractelement <4 x i32> %51, i64 0
  %57 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.i, i32 %vecext101.i, <16 x i32> %accum.sroa.0.0, i32 0, i32 0, i32 0)
  %vecext.1.i = extractelement <4 x i32> %39, i64 1
  %vecext101.1.i = extractelement <4 x i32> %51, i64 1
  %58 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.i, i32 %vecext101.1.i, <16 x i32> %57, i32 0, i32 0, i32 0)
  %vecext.2.i = extractelement <4 x i32> %39, i64 2
  %vecext101.2.i = extractelement <4 x i32> %51, i64 2
  %59 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.i, i32 %vecext101.2.i, <16 x i32> %58, i32 0, i32 0, i32 0)
  %vecext.3.i = extractelement <4 x i32> %39, i64 3
  %vecext101.3.i = extractelement <4 x i32> %51, i64 3
  %60 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.i, i32 %vecext101.3.i, <16 x i32> %59, i32 0, i32 0, i32 0)
  %vecext.1205.i = extractelement <4 x i32> %41, i64 0
  %vecext101.1206.i = extractelement <4 x i32> %53, i64 0
  %61 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.i, i32 %vecext101.1206.i, <16 x i32> %60, i32 0, i32 0, i32 0)
  %vecext.1.1.i = extractelement <4 x i32> %41, i64 1
  %vecext101.1.1.i = extractelement <4 x i32> %53, i64 1
  %62 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.i, i32 %vecext101.1.1.i, <16 x i32> %61, i32 0, i32 0, i32 0)
  %vecext.2.1.i = extractelement <4 x i32> %41, i64 2
  %vecext101.2.1.i = extractelement <4 x i32> %53, i64 2
  %63 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.i, i32 %vecext101.2.1.i, <16 x i32> %62, i32 0, i32 0, i32 0)
  %vecext.3.1.i = extractelement <4 x i32> %41, i64 3
  %vecext101.3.1.i = extractelement <4 x i32> %53, i64 3
  %64 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.i, i32 %vecext101.3.1.i, <16 x i32> %63, i32 0, i32 0, i32 0)
  %vecext101.1210.i = extractelement <4 x i32> %54, i64 0
  %65 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.i, i32 %vecext101.1210.i, <16 x i32> %accum.sroa.27.0, i32 0, i32 0, i32 0)
  %vecext101.1.1214.i = extractelement <4 x i32> %54, i64 1
  %66 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.i, i32 %vecext101.1.1214.i, <16 x i32> %65, i32 0, i32 0, i32 0)
  %vecext101.2.1218.i = extractelement <4 x i32> %54, i64 2
  %67 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.i, i32 %vecext101.2.1218.i, <16 x i32> %66, i32 0, i32 0, i32 0)
  %vecext101.3.1222.i = extractelement <4 x i32> %54, i64 3
  %68 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.i, i32 %vecext101.3.1222.i, <16 x i32> %67, i32 0, i32 0, i32 0)
  %vecext101.1206.1.i = extractelement <4 x i32> %56, i64 0
  %69 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.i, i32 %vecext101.1206.1.i, <16 x i32> %68, i32 0, i32 0, i32 0)
  %vecext101.1.1.1.i = extractelement <4 x i32> %56, i64 1
  %70 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.i, i32 %vecext101.1.1.1.i, <16 x i32> %69, i32 0, i32 0, i32 0)
  %vecext101.2.1.1.i = extractelement <4 x i32> %56, i64 2
  %71 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.i, i32 %vecext101.2.1.1.i, <16 x i32> %70, i32 0, i32 0, i32 0)
  %vecext101.3.1.1.i = extractelement <4 x i32> %56, i64 3
  %72 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.i, i32 %vecext101.3.1.1.i, <16 x i32> %71, i32 0, i32 0, i32 0)
  %vecext.1227.i = extractelement <4 x i32> %42, i64 0
  %73 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1227.i, i32 %vecext101.i, <16 x i32> %accum.sroa.51.0, i32 0, i32 0, i32 0)
  %vecext.1.1230.i = extractelement <4 x i32> %42, i64 1
  %74 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1230.i, i32 %vecext101.1.i, <16 x i32> %73, i32 0, i32 0, i32 0)
  %vecext.2.1233.i = extractelement <4 x i32> %42, i64 2
  %75 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1233.i, i32 %vecext101.2.i, <16 x i32> %74, i32 0, i32 0, i32 0)
  %vecext.3.1236.i = extractelement <4 x i32> %42, i64 3
  %76 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1236.i, i32 %vecext101.3.i, <16 x i32> %75, i32 0, i32 0, i32 0)
  %vecext.1205.1242.i = extractelement <4 x i32> %44, i64 0
  %77 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.1242.i, i32 %vecext101.1206.i, <16 x i32> %76, i32 0, i32 0, i32 0)
  %vecext.1.1.1245.i = extractelement <4 x i32> %44, i64 1
  %78 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1245.i, i32 %vecext101.1.1.i, <16 x i32> %77, i32 0, i32 0, i32 0)
  %vecext.2.1.1248.i = extractelement <4 x i32> %44, i64 2
  %79 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1248.i, i32 %vecext101.2.1.i, <16 x i32> %78, i32 0, i32 0, i32 0)
  %vecext.3.1.1251.i = extractelement <4 x i32> %44, i64 3
  %80 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1251.i, i32 %vecext101.3.1.i, <16 x i32> %79, i32 0, i32 0, i32 0)
  %81 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1227.i, i32 %vecext101.1210.i, <16 x i32> %accum.sroa.75.0, i32 0, i32 0, i32 0)
  %82 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1230.i, i32 %vecext101.1.1214.i, <16 x i32> %81, i32 0, i32 0, i32 0)
  %83 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1233.i, i32 %vecext101.2.1218.i, <16 x i32> %82, i32 0, i32 0, i32 0)
  %84 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1236.i, i32 %vecext101.3.1222.i, <16 x i32> %83, i32 0, i32 0, i32 0)
  %85 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.1242.i, i32 %vecext101.1206.1.i, <16 x i32> %84, i32 0, i32 0, i32 0)
  %86 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1245.i, i32 %vecext101.1.1.1.i, <16 x i32> %85, i32 0, i32 0, i32 0)
  %87 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1248.i, i32 %vecext101.2.1.1.i, <16 x i32> %86, i32 0, i32 0, i32 0)
  %88 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1251.i, i32 %vecext101.3.1.1.i, <16 x i32> %87, i32 0, i32 0, i32 0)
  %vecext.2255.i = extractelement <4 x i32> %45, i64 0
  %89 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2255.i, i32 %vecext101.i, <16 x i32> %accum.sroa.99.0, i32 0, i32 0, i32 0)
  %vecext.1.2.i = extractelement <4 x i32> %45, i64 1
  %90 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2.i, i32 %vecext101.1.i, <16 x i32> %89, i32 0, i32 0, i32 0)
  %vecext.2.2.i = extractelement <4 x i32> %45, i64 2
  %91 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2.i, i32 %vecext101.2.i, <16 x i32> %90, i32 0, i32 0, i32 0)
  %vecext.3.2.i = extractelement <4 x i32> %45, i64 3
  %92 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2.i, i32 %vecext101.3.i, <16 x i32> %91, i32 0, i32 0, i32 0)
  %vecext.1205.2.i = extractelement <4 x i32> %47, i64 0
  %93 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.2.i, i32 %vecext101.1206.i, <16 x i32> %92, i32 0, i32 0, i32 0)
  %vecext.1.1.2.i = extractelement <4 x i32> %47, i64 1
  %94 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2.i, i32 %vecext101.1.1.i, <16 x i32> %93, i32 0, i32 0, i32 0)
  %vecext.2.1.2.i = extractelement <4 x i32> %47, i64 2
  %95 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2.i, i32 %vecext101.2.1.i, <16 x i32> %94, i32 0, i32 0, i32 0)
  %vecext.3.1.2.i = extractelement <4 x i32> %47, i64 3
  %96 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2.i, i32 %vecext101.3.1.i, <16 x i32> %95, i32 0, i32 0, i32 0)
  %97 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2255.i, i32 %vecext101.1210.i, <16 x i32> %accum.sroa.123.0, i32 0, i32 0, i32 0)
  %98 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2.i, i32 %vecext101.1.1214.i, <16 x i32> %97, i32 0, i32 0, i32 0)
  %99 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2.i, i32 %vecext101.2.1218.i, <16 x i32> %98, i32 0, i32 0, i32 0)
  %100 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2.i, i32 %vecext101.3.1222.i, <16 x i32> %99, i32 0, i32 0, i32 0)
  %101 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.2.i, i32 %vecext101.1206.1.i, <16 x i32> %100, i32 0, i32 0, i32 0)
  %102 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2.i, i32 %vecext101.1.1.1.i, <16 x i32> %101, i32 0, i32 0, i32 0)
  %103 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2.i, i32 %vecext101.2.1.1.i, <16 x i32> %102, i32 0, i32 0, i32 0)
  %104 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2.i, i32 %vecext101.3.1.1.i, <16 x i32> %103, i32 0, i32 0, i32 0)
  %vecext.3258.i = extractelement <4 x i32> %48, i64 0
  %105 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3258.i, i32 %vecext101.i, <16 x i32> %accum.sroa.147.0, i32 0, i32 0, i32 0)
  %vecext.1.3.i = extractelement <4 x i32> %48, i64 1
  %106 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3.i, i32 %vecext101.1.i, <16 x i32> %105, i32 0, i32 0, i32 0)
  %vecext.2.3.i = extractelement <4 x i32> %48, i64 2
  %107 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3.i, i32 %vecext101.2.i, <16 x i32> %106, i32 0, i32 0, i32 0)
  %vecext.3.3.i = extractelement <4 x i32> %48, i64 3
  %108 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3.i, i32 %vecext101.3.i, <16 x i32> %107, i32 0, i32 0, i32 0)
  %vecext.1205.3.i = extractelement <4 x i32> %50, i64 0
  %109 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.3.i, i32 %vecext101.1206.i, <16 x i32> %108, i32 0, i32 0, i32 0)
  %vecext.1.1.3.i = extractelement <4 x i32> %50, i64 1
  %110 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3.i, i32 %vecext101.1.1.i, <16 x i32> %109, i32 0, i32 0, i32 0)
  %vecext.2.1.3.i = extractelement <4 x i32> %50, i64 2
  %111 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3.i, i32 %vecext101.2.1.i, <16 x i32> %110, i32 0, i32 0, i32 0)
  %vecext.3.1.3.i = extractelement <4 x i32> %50, i64 3
  %112 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3.i, i32 %vecext101.3.1.i, <16 x i32> %111, i32 0, i32 0, i32 0)
  %113 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3258.i, i32 %vecext101.1210.i, <16 x i32> %accum.sroa.171.0, i32 0, i32 0, i32 0)
  %114 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3.i, i32 %vecext101.1.1214.i, <16 x i32> %113, i32 0, i32 0, i32 0)
  %115 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3.i, i32 %vecext101.2.1218.i, <16 x i32> %114, i32 0, i32 0, i32 0)
  %116 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3.i, i32 %vecext101.3.1222.i, <16 x i32> %115, i32 0, i32 0, i32 0)
  %117 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.3.i, i32 %vecext101.1206.1.i, <16 x i32> %116, i32 0, i32 0, i32 0)
  %118 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3.i, i32 %vecext101.1.1.1.i, <16 x i32> %117, i32 0, i32 0, i32 0)
  %119 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3.i, i32 %vecext101.2.1.1.i, <16 x i32> %118, i32 0, i32 0, i32 0)
  %120 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3.i, i32 %vecext101.3.1.1.i, <16 x i32> %119, i32 0, i32 0, i32 0)
  store <4 x i32> %aq.sroa.18.0, ptr addrspace(3) %add.ptr.i, align 32, !tbaa !13
  store <4 x i32> %aq.sroa.22.0, ptr addrspace(3) %add.ptr.1.i, align 16, !tbaa !13
  store <4 x i32> %aq.sroa.26.0, ptr addrspace(3) %add.ptr.2.i, align 16, !tbaa !13
  store <4 x i32> %aq.sroa.30.0, ptr addrspace(3) %add.ptr.3.i, align 32, !tbaa !13
  store <4 x i32> %bq.sroa.10.0, ptr addrspace(3) %gep.i, align 16, !tbaa !13
  store <4 x i32> %bq.sroa.14.0, ptr addrspace(3) %gep.1.i, align 16, !tbaa !13
  %add21 = add nuw nsw i64 %i.0, 2
  %mul.i = shl nuw nsw i64 %add21, 2
  %add.ptr.i207 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %mul.i
  %arrayidx.i213 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr.i207, i64 %idxprom.i
  %121 = load <4 x i32>, ptr addrspace(1) %arrayidx.i213, align 16, !tbaa !13
  %arrayidx.1.i220 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr.i207, i64 %idxprom.1.i
  %122 = load <4 x i32>, ptr addrspace(1) %arrayidx.1.i220, align 16, !tbaa !13
  %arrayidx.2.i228 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr.i207, i64 %idxprom.2.i
  %123 = load <4 x i32>, ptr addrspace(1) %arrayidx.2.i228, align 16, !tbaa !13
  %arrayidx.3.i236 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr.i207, i64 %idxprom.3.i
  %124 = load <4 x i32>, ptr addrspace(1) %arrayidx.3.i236, align 16, !tbaa !13
  %add.ptr3.i239 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr9, i64 %mul.i
  %arrayidx24.i245 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr3.i239, i64 %idxprom23.i
  %125 = load <4 x i32>, ptr addrspace(1) %arrayidx24.i245, align 16, !tbaa !13
  %arrayidx24.1.i252 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr3.i239, i64 %idxprom23.1.i
  %126 = load <4 x i32>, ptr addrspace(1) %arrayidx24.1.i252, align 16, !tbaa !13
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %127 = load <4 x i32>, ptr addrspace(3) %add.ptr.i139, align 16, !tbaa !13
  %add17.i266.reass = add nuw nsw i64 %mul16.i, %invariant.op
  %.idx159.i267 = mul nuw nsw i64 %add17.i266.reass, 192
  %128 = getelementptr i8, ptr addrspace(1) %add.ptr14, i64 %.idx159.i267
  store <4 x i32> %127, ptr addrspace(1) %128, align 16, !tbaa !13
  %129 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.i146, align 16, !tbaa !13
  %arrayidx24.1.i281 = getelementptr inbounds nuw i8, ptr addrspace(1) %128, i64 16
  store <4 x i32> %129, ptr addrspace(1) %arrayidx24.1.i281, align 16, !tbaa !13
  %130 = load <4 x i32>, ptr addrspace(3) %add.ptr.1187.i, align 16, !tbaa !13
  %131 = getelementptr i8, ptr addrspace(1) %128, i64 32
  store <4 x i32> %130, ptr addrspace(1) %131, align 16, !tbaa !13
  %132 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.1.i, align 16, !tbaa !13
  %arrayidx24.1.1.i309 = getelementptr i8, ptr addrspace(1) %128, i64 48
  store <4 x i32> %132, ptr addrspace(1) %arrayidx24.1.1.i309, align 16, !tbaa !13
  %133 = load <4 x i32>, ptr addrspace(3) %add.ptr.2.i154, align 16, !tbaa !13
  %134 = getelementptr i8, ptr addrspace(1) %128, i64 64
  store <4 x i32> %133, ptr addrspace(1) %134, align 16, !tbaa !13
  %135 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.2.i, align 16, !tbaa !13
  %arrayidx24.1.2.i337 = getelementptr i8, ptr addrspace(1) %128, i64 80
  store <4 x i32> %135, ptr addrspace(1) %arrayidx24.1.2.i337, align 16, !tbaa !13
  %136 = load <4 x i32>, ptr addrspace(3) %add.ptr.3.i161, align 16, !tbaa !13
  %137 = getelementptr i8, ptr addrspace(1) %128, i64 96
  store <4 x i32> %136, ptr addrspace(1) %137, align 16, !tbaa !13
  %138 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.3.i, align 16, !tbaa !13
  %arrayidx24.1.3.i365 = getelementptr i8, ptr addrspace(1) %128, i64 112
  store <4 x i32> %138, ptr addrspace(1) %arrayidx24.1.3.i365, align 16, !tbaa !13
  %139 = load <4 x i32>, ptr addrspace(3) %add.ptr48.i, align 16, !tbaa !13
  %140 = getelementptr i8, ptr addrspace(1) %128, i64 128
  store <4 x i32> %139, ptr addrspace(1) %140, align 16, !tbaa !13
  %141 = load <4 x i32>, ptr addrspace(3) %add.ptr48.1.i, align 16, !tbaa !13
  %arrayidx67.1.i391 = getelementptr i8, ptr addrspace(1) %128, i64 144
  store <4 x i32> %141, ptr addrspace(1) %arrayidx67.1.i391, align 16, !tbaa !13
  %142 = load <4 x i32>, ptr addrspace(3) %add.ptr48.1201.i, align 16, !tbaa !13
  %143 = getelementptr i8, ptr addrspace(1) %128, i64 160
  store <4 x i32> %142, ptr addrspace(1) %143, align 16, !tbaa !13
  %144 = load <4 x i32>, ptr addrspace(3) %add.ptr48.1.1.i, align 16, !tbaa !13
  %arrayidx67.1.1.i419 = getelementptr i8, ptr addrspace(1) %128, i64 176
  store <4 x i32> %144, ptr addrspace(1) %arrayidx67.1.1.i419, align 16, !tbaa !13
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %vecext.i420 = extractelement <4 x i32> %127, i64 0
  %vecext101.i421 = extractelement <4 x i32> %139, i64 0
  %145 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.i420, i32 %vecext101.i421, <16 x i32> %64, i32 0, i32 0, i32 0)
  %vecext.1.i422 = extractelement <4 x i32> %127, i64 1
  %vecext101.1.i423 = extractelement <4 x i32> %139, i64 1
  %146 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.i422, i32 %vecext101.1.i423, <16 x i32> %145, i32 0, i32 0, i32 0)
  %vecext.2.i424 = extractelement <4 x i32> %127, i64 2
  %vecext101.2.i425 = extractelement <4 x i32> %139, i64 2
  %147 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.i424, i32 %vecext101.2.i425, <16 x i32> %146, i32 0, i32 0, i32 0)
  %vecext.3.i426 = extractelement <4 x i32> %127, i64 3
  %vecext101.3.i427 = extractelement <4 x i32> %139, i64 3
  %148 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.i426, i32 %vecext101.3.i427, <16 x i32> %147, i32 0, i32 0, i32 0)
  %vecext.1205.i428 = extractelement <4 x i32> %129, i64 0
  %vecext101.1206.i429 = extractelement <4 x i32> %141, i64 0
  %149 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.i428, i32 %vecext101.1206.i429, <16 x i32> %148, i32 0, i32 0, i32 0)
  %vecext.1.1.i430 = extractelement <4 x i32> %129, i64 1
  %vecext101.1.1.i431 = extractelement <4 x i32> %141, i64 1
  %150 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.i430, i32 %vecext101.1.1.i431, <16 x i32> %149, i32 0, i32 0, i32 0)
  %vecext.2.1.i432 = extractelement <4 x i32> %129, i64 2
  %vecext101.2.1.i433 = extractelement <4 x i32> %141, i64 2
  %151 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.i432, i32 %vecext101.2.1.i433, <16 x i32> %150, i32 0, i32 0, i32 0)
  %vecext.3.1.i434 = extractelement <4 x i32> %129, i64 3
  %vecext101.3.1.i435 = extractelement <4 x i32> %141, i64 3
  %152 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.i434, i32 %vecext101.3.1.i435, <16 x i32> %151, i32 0, i32 0, i32 0)
  %vecext101.1210.i436 = extractelement <4 x i32> %142, i64 0
  %153 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.i420, i32 %vecext101.1210.i436, <16 x i32> %72, i32 0, i32 0, i32 0)
  %vecext101.1.1214.i438 = extractelement <4 x i32> %142, i64 1
  %154 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.i422, i32 %vecext101.1.1214.i438, <16 x i32> %153, i32 0, i32 0, i32 0)
  %vecext101.2.1218.i440 = extractelement <4 x i32> %142, i64 2
  %155 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.i424, i32 %vecext101.2.1218.i440, <16 x i32> %154, i32 0, i32 0, i32 0)
  %vecext101.3.1222.i442 = extractelement <4 x i32> %142, i64 3
  %156 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.i426, i32 %vecext101.3.1222.i442, <16 x i32> %155, i32 0, i32 0, i32 0)
  %vecext101.1206.1.i444 = extractelement <4 x i32> %144, i64 0
  %157 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.i428, i32 %vecext101.1206.1.i444, <16 x i32> %156, i32 0, i32 0, i32 0)
  %vecext101.1.1.1.i446 = extractelement <4 x i32> %144, i64 1
  %158 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.i430, i32 %vecext101.1.1.1.i446, <16 x i32> %157, i32 0, i32 0, i32 0)
  %vecext101.2.1.1.i448 = extractelement <4 x i32> %144, i64 2
  %159 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.i432, i32 %vecext101.2.1.1.i448, <16 x i32> %158, i32 0, i32 0, i32 0)
  %vecext101.3.1.1.i450 = extractelement <4 x i32> %144, i64 3
  %160 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.i434, i32 %vecext101.3.1.1.i450, <16 x i32> %159, i32 0, i32 0, i32 0)
  %vecext.1227.i452 = extractelement <4 x i32> %130, i64 0
  %161 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1227.i452, i32 %vecext101.i421, <16 x i32> %80, i32 0, i32 0, i32 0)
  %vecext.1.1230.i454 = extractelement <4 x i32> %130, i64 1
  %162 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1230.i454, i32 %vecext101.1.i423, <16 x i32> %161, i32 0, i32 0, i32 0)
  %vecext.2.1233.i456 = extractelement <4 x i32> %130, i64 2
  %163 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1233.i456, i32 %vecext101.2.i425, <16 x i32> %162, i32 0, i32 0, i32 0)
  %vecext.3.1236.i458 = extractelement <4 x i32> %130, i64 3
  %164 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1236.i458, i32 %vecext101.3.i427, <16 x i32> %163, i32 0, i32 0, i32 0)
  %vecext.1205.1242.i460 = extractelement <4 x i32> %132, i64 0
  %165 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.1242.i460, i32 %vecext101.1206.i429, <16 x i32> %164, i32 0, i32 0, i32 0)
  %vecext.1.1.1245.i462 = extractelement <4 x i32> %132, i64 1
  %166 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1245.i462, i32 %vecext101.1.1.i431, <16 x i32> %165, i32 0, i32 0, i32 0)
  %vecext.2.1.1248.i464 = extractelement <4 x i32> %132, i64 2
  %167 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1248.i464, i32 %vecext101.2.1.i433, <16 x i32> %166, i32 0, i32 0, i32 0)
  %vecext.3.1.1251.i466 = extractelement <4 x i32> %132, i64 3
  %168 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1251.i466, i32 %vecext101.3.1.i435, <16 x i32> %167, i32 0, i32 0, i32 0)
  %169 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1227.i452, i32 %vecext101.1210.i436, <16 x i32> %88, i32 0, i32 0, i32 0)
  %170 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1230.i454, i32 %vecext101.1.1214.i438, <16 x i32> %169, i32 0, i32 0, i32 0)
  %171 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1233.i456, i32 %vecext101.2.1218.i440, <16 x i32> %170, i32 0, i32 0, i32 0)
  %172 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1236.i458, i32 %vecext101.3.1222.i442, <16 x i32> %171, i32 0, i32 0, i32 0)
  %173 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.1242.i460, i32 %vecext101.1206.1.i444, <16 x i32> %172, i32 0, i32 0, i32 0)
  %174 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1245.i462, i32 %vecext101.1.1.1.i446, <16 x i32> %173, i32 0, i32 0, i32 0)
  %175 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1248.i464, i32 %vecext101.2.1.1.i448, <16 x i32> %174, i32 0, i32 0, i32 0)
  %176 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1251.i466, i32 %vecext101.3.1.1.i450, <16 x i32> %175, i32 0, i32 0, i32 0)
  %vecext.2255.i476 = extractelement <4 x i32> %133, i64 0
  %177 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2255.i476, i32 %vecext101.i421, <16 x i32> %96, i32 0, i32 0, i32 0)
  %vecext.1.2.i478 = extractelement <4 x i32> %133, i64 1
  %178 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2.i478, i32 %vecext101.1.i423, <16 x i32> %177, i32 0, i32 0, i32 0)
  %vecext.2.2.i480 = extractelement <4 x i32> %133, i64 2
  %179 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2.i480, i32 %vecext101.2.i425, <16 x i32> %178, i32 0, i32 0, i32 0)
  %vecext.3.2.i482 = extractelement <4 x i32> %133, i64 3
  %180 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2.i482, i32 %vecext101.3.i427, <16 x i32> %179, i32 0, i32 0, i32 0)
  %vecext.1205.2.i484 = extractelement <4 x i32> %135, i64 0
  %181 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.2.i484, i32 %vecext101.1206.i429, <16 x i32> %180, i32 0, i32 0, i32 0)
  %vecext.1.1.2.i486 = extractelement <4 x i32> %135, i64 1
  %182 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2.i486, i32 %vecext101.1.1.i431, <16 x i32> %181, i32 0, i32 0, i32 0)
  %vecext.2.1.2.i488 = extractelement <4 x i32> %135, i64 2
  %183 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2.i488, i32 %vecext101.2.1.i433, <16 x i32> %182, i32 0, i32 0, i32 0)
  %vecext.3.1.2.i490 = extractelement <4 x i32> %135, i64 3
  %184 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2.i490, i32 %vecext101.3.1.i435, <16 x i32> %183, i32 0, i32 0, i32 0)
  %185 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2255.i476, i32 %vecext101.1210.i436, <16 x i32> %104, i32 0, i32 0, i32 0)
  %186 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2.i478, i32 %vecext101.1.1214.i438, <16 x i32> %185, i32 0, i32 0, i32 0)
  %187 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2.i480, i32 %vecext101.2.1218.i440, <16 x i32> %186, i32 0, i32 0, i32 0)
  %188 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2.i482, i32 %vecext101.3.1222.i442, <16 x i32> %187, i32 0, i32 0, i32 0)
  %189 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.2.i484, i32 %vecext101.1206.1.i444, <16 x i32> %188, i32 0, i32 0, i32 0)
  %190 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2.i486, i32 %vecext101.1.1.1.i446, <16 x i32> %189, i32 0, i32 0, i32 0)
  %191 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2.i488, i32 %vecext101.2.1.1.i448, <16 x i32> %190, i32 0, i32 0, i32 0)
  %192 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2.i490, i32 %vecext101.3.1.1.i450, <16 x i32> %191, i32 0, i32 0, i32 0)
  %vecext.3258.i500 = extractelement <4 x i32> %136, i64 0
  %193 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3258.i500, i32 %vecext101.i421, <16 x i32> %112, i32 0, i32 0, i32 0)
  %vecext.1.3.i502 = extractelement <4 x i32> %136, i64 1
  %194 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3.i502, i32 %vecext101.1.i423, <16 x i32> %193, i32 0, i32 0, i32 0)
  %vecext.2.3.i504 = extractelement <4 x i32> %136, i64 2
  %195 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3.i504, i32 %vecext101.2.i425, <16 x i32> %194, i32 0, i32 0, i32 0)
  %vecext.3.3.i506 = extractelement <4 x i32> %136, i64 3
  %196 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3.i506, i32 %vecext101.3.i427, <16 x i32> %195, i32 0, i32 0, i32 0)
  %vecext.1205.3.i508 = extractelement <4 x i32> %138, i64 0
  %197 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.3.i508, i32 %vecext101.1206.i429, <16 x i32> %196, i32 0, i32 0, i32 0)
  %vecext.1.1.3.i510 = extractelement <4 x i32> %138, i64 1
  %198 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3.i510, i32 %vecext101.1.1.i431, <16 x i32> %197, i32 0, i32 0, i32 0)
  %vecext.2.1.3.i512 = extractelement <4 x i32> %138, i64 2
  %199 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3.i512, i32 %vecext101.2.1.i433, <16 x i32> %198, i32 0, i32 0, i32 0)
  %vecext.3.1.3.i514 = extractelement <4 x i32> %138, i64 3
  %200 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3.i514, i32 %vecext101.3.1.i435, <16 x i32> %199, i32 0, i32 0, i32 0)
  %201 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3258.i500, i32 %vecext101.1210.i436, <16 x i32> %120, i32 0, i32 0, i32 0)
  %202 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3.i502, i32 %vecext101.1.1214.i438, <16 x i32> %201, i32 0, i32 0, i32 0)
  %203 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3.i504, i32 %vecext101.2.1218.i440, <16 x i32> %202, i32 0, i32 0, i32 0)
  %204 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3.i506, i32 %vecext101.3.1222.i442, <16 x i32> %203, i32 0, i32 0, i32 0)
  %205 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.3.i508, i32 %vecext101.1206.1.i444, <16 x i32> %204, i32 0, i32 0, i32 0)
  %206 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3.i510, i32 %vecext101.1.1.1.i446, <16 x i32> %205, i32 0, i32 0, i32 0)
  %207 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3.i512, i32 %vecext101.2.1.1.i448, <16 x i32> %206, i32 0, i32 0, i32 0)
  %208 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3.i514, i32 %vecext101.3.1.1.i450, <16 x i32> %207, i32 0, i32 0, i32 0)
  store <4 x i32> %121, ptr addrspace(3) %add.ptr.i, align 32, !tbaa !13
  store <4 x i32> %122, ptr addrspace(3) %add.ptr.1.i, align 16, !tbaa !13
  store <4 x i32> %123, ptr addrspace(3) %add.ptr.2.i, align 16, !tbaa !13
  store <4 x i32> %124, ptr addrspace(3) %add.ptr.3.i, align 32, !tbaa !13
  store <4 x i32> %125, ptr addrspace(3) %gep.i, align 16, !tbaa !13
  store <4 x i32> %126, ptr addrspace(3) %gep.1.i, align 16, !tbaa !13
  %add23 = add nuw nsw i64 %i.0, 3
  %mul.i570 = shl nuw nsw i64 %add23, 2
  %add.ptr.i571 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr, i64 %mul.i570
  %arrayidx.i577 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr.i571, i64 %idxprom.i
  %209 = load <4 x i32>, ptr addrspace(1) %arrayidx.i577, align 16, !tbaa !13
  %arrayidx.1.i584 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr.i571, i64 %idxprom.1.i
  %210 = load <4 x i32>, ptr addrspace(1) %arrayidx.1.i584, align 16, !tbaa !13
  %arrayidx.2.i592 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr.i571, i64 %idxprom.2.i
  %211 = load <4 x i32>, ptr addrspace(1) %arrayidx.2.i592, align 16, !tbaa !13
  %arrayidx.3.i600 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr.i571, i64 %idxprom.3.i
  %212 = load <4 x i32>, ptr addrspace(1) %arrayidx.3.i600, align 16, !tbaa !13
  %add.ptr3.i603 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr9, i64 %mul.i570
  %arrayidx24.i609 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr3.i603, i64 %idxprom23.i
  %213 = load <4 x i32>, ptr addrspace(1) %arrayidx24.i609, align 16, !tbaa !13
  %arrayidx24.1.i616 = getelementptr inbounds nuw [16 x i8], ptr addrspace(1) %add.ptr3.i603, i64 %idxprom23.1.i
  %214 = load <4 x i32>, ptr addrspace(1) %arrayidx24.1.i616, align 16, !tbaa !13
  %cmp26 = icmp samesign ult i64 %add21, %mul10
  br i1 %cmp26, label %do.body, label %do.end, !llvm.loop !14

do.end:                                           ; preds = %do.body
  %add.ptr17 = getelementptr inbounds nuw i8, ptr addrspace(1) %numeric.coerce, i64 %add.ptr17.idx
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %mul16.i619 = shl nuw nsw i64 %add21, 8
  %215 = load <4 x i32>, ptr addrspace(3) %add.ptr.i139, align 16, !tbaa !13
  %add17.i630 = add nuw nsw i64 %mul16.i619, %conv.i
  %.idx159.i631 = mul nuw nsw i64 %add17.i630, 192
  %216 = getelementptr i8, ptr addrspace(1) %add.ptr14, i64 %.idx159.i631
  store <4 x i32> %215, ptr addrspace(1) %216, align 16, !tbaa !13
  %217 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.i146, align 16, !tbaa !13
  %arrayidx24.1.i645 = getelementptr inbounds nuw i8, ptr addrspace(1) %216, i64 16
  store <4 x i32> %217, ptr addrspace(1) %arrayidx24.1.i645, align 16, !tbaa !13
  %218 = load <4 x i32>, ptr addrspace(3) %add.ptr.1187.i, align 16, !tbaa !13
  %219 = getelementptr i8, ptr addrspace(1) %216, i64 32
  store <4 x i32> %218, ptr addrspace(1) %219, align 16, !tbaa !13
  %220 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.1.i, align 16, !tbaa !13
  %arrayidx24.1.1.i673 = getelementptr i8, ptr addrspace(1) %216, i64 48
  store <4 x i32> %220, ptr addrspace(1) %arrayidx24.1.1.i673, align 16, !tbaa !13
  %221 = load <4 x i32>, ptr addrspace(3) %add.ptr.2.i154, align 16, !tbaa !13
  %222 = getelementptr i8, ptr addrspace(1) %216, i64 64
  store <4 x i32> %221, ptr addrspace(1) %222, align 16, !tbaa !13
  %223 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.2.i, align 16, !tbaa !13
  %arrayidx24.1.2.i701 = getelementptr i8, ptr addrspace(1) %216, i64 80
  store <4 x i32> %223, ptr addrspace(1) %arrayidx24.1.2.i701, align 16, !tbaa !13
  %224 = load <4 x i32>, ptr addrspace(3) %add.ptr.3.i161, align 16, !tbaa !13
  %225 = getelementptr i8, ptr addrspace(1) %216, i64 96
  store <4 x i32> %224, ptr addrspace(1) %225, align 16, !tbaa !13
  %226 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.3.i, align 16, !tbaa !13
  %arrayidx24.1.3.i729 = getelementptr i8, ptr addrspace(1) %216, i64 112
  store <4 x i32> %226, ptr addrspace(1) %arrayidx24.1.3.i729, align 16, !tbaa !13
  %227 = load <4 x i32>, ptr addrspace(3) %add.ptr48.i, align 16, !tbaa !13
  %228 = getelementptr i8, ptr addrspace(1) %216, i64 128
  store <4 x i32> %227, ptr addrspace(1) %228, align 16, !tbaa !13
  %229 = load <4 x i32>, ptr addrspace(3) %add.ptr48.1.i, align 16, !tbaa !13
  %arrayidx67.1.i755 = getelementptr i8, ptr addrspace(1) %216, i64 144
  store <4 x i32> %229, ptr addrspace(1) %arrayidx67.1.i755, align 16, !tbaa !13
  %230 = load <4 x i32>, ptr addrspace(3) %add.ptr48.1201.i, align 16, !tbaa !13
  %231 = getelementptr i8, ptr addrspace(1) %216, i64 160
  store <4 x i32> %230, ptr addrspace(1) %231, align 16, !tbaa !13
  %232 = load <4 x i32>, ptr addrspace(3) %add.ptr48.1.1.i, align 16, !tbaa !13
  %arrayidx67.1.1.i783 = getelementptr i8, ptr addrspace(1) %216, i64 176
  store <4 x i32> %232, ptr addrspace(1) %arrayidx67.1.1.i783, align 16, !tbaa !13
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %vecext.i784 = extractelement <4 x i32> %215, i64 0
  %vecext101.i785 = extractelement <4 x i32> %227, i64 0
  %233 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.i784, i32 %vecext101.i785, <16 x i32> %152, i32 0, i32 0, i32 0)
  %vecext.1.i786 = extractelement <4 x i32> %215, i64 1
  %vecext101.1.i787 = extractelement <4 x i32> %227, i64 1
  %234 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.i786, i32 %vecext101.1.i787, <16 x i32> %233, i32 0, i32 0, i32 0)
  %vecext.2.i788 = extractelement <4 x i32> %215, i64 2
  %vecext101.2.i789 = extractelement <4 x i32> %227, i64 2
  %235 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.i788, i32 %vecext101.2.i789, <16 x i32> %234, i32 0, i32 0, i32 0)
  %vecext.3.i790 = extractelement <4 x i32> %215, i64 3
  %vecext101.3.i791 = extractelement <4 x i32> %227, i64 3
  %236 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.i790, i32 %vecext101.3.i791, <16 x i32> %235, i32 0, i32 0, i32 0)
  %vecext.1205.i792 = extractelement <4 x i32> %217, i64 0
  %vecext101.1206.i793 = extractelement <4 x i32> %229, i64 0
  %237 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.i792, i32 %vecext101.1206.i793, <16 x i32> %236, i32 0, i32 0, i32 0)
  %vecext.1.1.i794 = extractelement <4 x i32> %217, i64 1
  %vecext101.1.1.i795 = extractelement <4 x i32> %229, i64 1
  %238 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.i794, i32 %vecext101.1.1.i795, <16 x i32> %237, i32 0, i32 0, i32 0)
  %vecext.2.1.i796 = extractelement <4 x i32> %217, i64 2
  %vecext101.2.1.i797 = extractelement <4 x i32> %229, i64 2
  %239 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.i796, i32 %vecext101.2.1.i797, <16 x i32> %238, i32 0, i32 0, i32 0)
  %vecext.3.1.i798 = extractelement <4 x i32> %217, i64 3
  %vecext101.3.1.i799 = extractelement <4 x i32> %229, i64 3
  %240 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.i798, i32 %vecext101.3.1.i799, <16 x i32> %239, i32 0, i32 0, i32 0)
  %vecext101.1210.i800 = extractelement <4 x i32> %230, i64 0
  %241 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.i784, i32 %vecext101.1210.i800, <16 x i32> %160, i32 0, i32 0, i32 0)
  %vecext101.1.1214.i802 = extractelement <4 x i32> %230, i64 1
  %242 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.i786, i32 %vecext101.1.1214.i802, <16 x i32> %241, i32 0, i32 0, i32 0)
  %vecext101.2.1218.i804 = extractelement <4 x i32> %230, i64 2
  %243 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.i788, i32 %vecext101.2.1218.i804, <16 x i32> %242, i32 0, i32 0, i32 0)
  %vecext101.3.1222.i806 = extractelement <4 x i32> %230, i64 3
  %244 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.i790, i32 %vecext101.3.1222.i806, <16 x i32> %243, i32 0, i32 0, i32 0)
  %vecext101.1206.1.i808 = extractelement <4 x i32> %232, i64 0
  %245 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.i792, i32 %vecext101.1206.1.i808, <16 x i32> %244, i32 0, i32 0, i32 0)
  %vecext101.1.1.1.i810 = extractelement <4 x i32> %232, i64 1
  %246 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.i794, i32 %vecext101.1.1.1.i810, <16 x i32> %245, i32 0, i32 0, i32 0)
  %vecext101.2.1.1.i812 = extractelement <4 x i32> %232, i64 2
  %247 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.i796, i32 %vecext101.2.1.1.i812, <16 x i32> %246, i32 0, i32 0, i32 0)
  %vecext101.3.1.1.i814 = extractelement <4 x i32> %232, i64 3
  %248 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.i798, i32 %vecext101.3.1.1.i814, <16 x i32> %247, i32 0, i32 0, i32 0)
  %vecext.1227.i816 = extractelement <4 x i32> %218, i64 0
  %249 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1227.i816, i32 %vecext101.i785, <16 x i32> %168, i32 0, i32 0, i32 0)
  %vecext.1.1230.i818 = extractelement <4 x i32> %218, i64 1
  %250 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1230.i818, i32 %vecext101.1.i787, <16 x i32> %249, i32 0, i32 0, i32 0)
  %vecext.2.1233.i820 = extractelement <4 x i32> %218, i64 2
  %251 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1233.i820, i32 %vecext101.2.i789, <16 x i32> %250, i32 0, i32 0, i32 0)
  %vecext.3.1236.i822 = extractelement <4 x i32> %218, i64 3
  %252 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1236.i822, i32 %vecext101.3.i791, <16 x i32> %251, i32 0, i32 0, i32 0)
  %vecext.1205.1242.i824 = extractelement <4 x i32> %220, i64 0
  %253 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.1242.i824, i32 %vecext101.1206.i793, <16 x i32> %252, i32 0, i32 0, i32 0)
  %vecext.1.1.1245.i826 = extractelement <4 x i32> %220, i64 1
  %254 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1245.i826, i32 %vecext101.1.1.i795, <16 x i32> %253, i32 0, i32 0, i32 0)
  %vecext.2.1.1248.i828 = extractelement <4 x i32> %220, i64 2
  %255 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1248.i828, i32 %vecext101.2.1.i797, <16 x i32> %254, i32 0, i32 0, i32 0)
  %vecext.3.1.1251.i830 = extractelement <4 x i32> %220, i64 3
  %256 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1251.i830, i32 %vecext101.3.1.i799, <16 x i32> %255, i32 0, i32 0, i32 0)
  %257 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1227.i816, i32 %vecext101.1210.i800, <16 x i32> %176, i32 0, i32 0, i32 0)
  %258 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1230.i818, i32 %vecext101.1.1214.i802, <16 x i32> %257, i32 0, i32 0, i32 0)
  %259 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1233.i820, i32 %vecext101.2.1218.i804, <16 x i32> %258, i32 0, i32 0, i32 0)
  %260 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1236.i822, i32 %vecext101.3.1222.i806, <16 x i32> %259, i32 0, i32 0, i32 0)
  %261 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.1242.i824, i32 %vecext101.1206.1.i808, <16 x i32> %260, i32 0, i32 0, i32 0)
  %262 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1245.i826, i32 %vecext101.1.1.1.i810, <16 x i32> %261, i32 0, i32 0, i32 0)
  %263 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1248.i828, i32 %vecext101.2.1.1.i812, <16 x i32> %262, i32 0, i32 0, i32 0)
  %264 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1251.i830, i32 %vecext101.3.1.1.i814, <16 x i32> %263, i32 0, i32 0, i32 0)
  %vecext.2255.i840 = extractelement <4 x i32> %221, i64 0
  %265 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2255.i840, i32 %vecext101.i785, <16 x i32> %184, i32 0, i32 0, i32 0)
  %vecext.1.2.i842 = extractelement <4 x i32> %221, i64 1
  %266 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2.i842, i32 %vecext101.1.i787, <16 x i32> %265, i32 0, i32 0, i32 0)
  %vecext.2.2.i844 = extractelement <4 x i32> %221, i64 2
  %267 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2.i844, i32 %vecext101.2.i789, <16 x i32> %266, i32 0, i32 0, i32 0)
  %vecext.3.2.i846 = extractelement <4 x i32> %221, i64 3
  %268 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2.i846, i32 %vecext101.3.i791, <16 x i32> %267, i32 0, i32 0, i32 0)
  %vecext.1205.2.i848 = extractelement <4 x i32> %223, i64 0
  %269 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.2.i848, i32 %vecext101.1206.i793, <16 x i32> %268, i32 0, i32 0, i32 0)
  %vecext.1.1.2.i850 = extractelement <4 x i32> %223, i64 1
  %270 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2.i850, i32 %vecext101.1.1.i795, <16 x i32> %269, i32 0, i32 0, i32 0)
  %vecext.2.1.2.i852 = extractelement <4 x i32> %223, i64 2
  %271 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2.i852, i32 %vecext101.2.1.i797, <16 x i32> %270, i32 0, i32 0, i32 0)
  %vecext.3.1.2.i854 = extractelement <4 x i32> %223, i64 3
  %272 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2.i854, i32 %vecext101.3.1.i799, <16 x i32> %271, i32 0, i32 0, i32 0)
  %273 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2255.i840, i32 %vecext101.1210.i800, <16 x i32> %192, i32 0, i32 0, i32 0)
  %274 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2.i842, i32 %vecext101.1.1214.i802, <16 x i32> %273, i32 0, i32 0, i32 0)
  %275 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2.i844, i32 %vecext101.2.1218.i804, <16 x i32> %274, i32 0, i32 0, i32 0)
  %276 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2.i846, i32 %vecext101.3.1222.i806, <16 x i32> %275, i32 0, i32 0, i32 0)
  %277 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.2.i848, i32 %vecext101.1206.1.i808, <16 x i32> %276, i32 0, i32 0, i32 0)
  %278 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2.i850, i32 %vecext101.1.1.1.i810, <16 x i32> %277, i32 0, i32 0, i32 0)
  %279 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2.i852, i32 %vecext101.2.1.1.i812, <16 x i32> %278, i32 0, i32 0, i32 0)
  %280 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2.i854, i32 %vecext101.3.1.1.i814, <16 x i32> %279, i32 0, i32 0, i32 0)
  %vecext.3258.i864 = extractelement <4 x i32> %224, i64 0
  %281 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3258.i864, i32 %vecext101.i785, <16 x i32> %200, i32 0, i32 0, i32 0)
  %vecext.1.3.i866 = extractelement <4 x i32> %224, i64 1
  %282 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3.i866, i32 %vecext101.1.i787, <16 x i32> %281, i32 0, i32 0, i32 0)
  %vecext.2.3.i868 = extractelement <4 x i32> %224, i64 2
  %283 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3.i868, i32 %vecext101.2.i789, <16 x i32> %282, i32 0, i32 0, i32 0)
  %vecext.3.3.i870 = extractelement <4 x i32> %224, i64 3
  %284 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3.i870, i32 %vecext101.3.i791, <16 x i32> %283, i32 0, i32 0, i32 0)
  %vecext.1205.3.i872 = extractelement <4 x i32> %226, i64 0
  %285 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.3.i872, i32 %vecext101.1206.i793, <16 x i32> %284, i32 0, i32 0, i32 0)
  %vecext.1.1.3.i874 = extractelement <4 x i32> %226, i64 1
  %286 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3.i874, i32 %vecext101.1.1.i795, <16 x i32> %285, i32 0, i32 0, i32 0)
  %vecext.2.1.3.i876 = extractelement <4 x i32> %226, i64 2
  %287 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3.i876, i32 %vecext101.2.1.i797, <16 x i32> %286, i32 0, i32 0, i32 0)
  %vecext.3.1.3.i878 = extractelement <4 x i32> %226, i64 3
  %288 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3.i878, i32 %vecext101.3.1.i799, <16 x i32> %287, i32 0, i32 0, i32 0)
  %289 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3258.i864, i32 %vecext101.1210.i800, <16 x i32> %208, i32 0, i32 0, i32 0)
  %290 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3.i866, i32 %vecext101.1.1214.i802, <16 x i32> %289, i32 0, i32 0, i32 0)
  %291 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3.i868, i32 %vecext101.2.1218.i804, <16 x i32> %290, i32 0, i32 0, i32 0)
  %292 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3.i870, i32 %vecext101.3.1222.i806, <16 x i32> %291, i32 0, i32 0, i32 0)
  %293 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.3.i872, i32 %vecext101.1206.1.i808, <16 x i32> %292, i32 0, i32 0, i32 0)
  %294 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3.i874, i32 %vecext101.1.1.1.i810, <16 x i32> %293, i32 0, i32 0, i32 0)
  %295 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3.i876, i32 %vecext101.2.1.1.i812, <16 x i32> %294, i32 0, i32 0, i32 0)
  %296 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3.i878, i32 %vecext101.3.1.1.i814, <16 x i32> %295, i32 0, i32 0, i32 0)
  store <4 x i32> %209, ptr addrspace(3) %add.ptr.i, align 32, !tbaa !13
  store <4 x i32> %210, ptr addrspace(3) %add.ptr.1.i, align 16, !tbaa !13
  store <4 x i32> %211, ptr addrspace(3) %add.ptr.2.i, align 16, !tbaa !13
  store <4 x i32> %212, ptr addrspace(3) %add.ptr.3.i, align 32, !tbaa !13
  store <4 x i32> %213, ptr addrspace(3) %gep.i, align 16, !tbaa !13
  store <4 x i32> %214, ptr addrspace(3) %gep.1.i, align 16, !tbaa !13
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %mul16.i934 = shl nuw nsw i64 %add23, 8
  %297 = load <4 x i32>, ptr addrspace(3) %add.ptr.i139, align 16, !tbaa !13
  %add17.i945 = add nuw nsw i64 %mul16.i934, %conv.i
  %.idx159.i946 = mul nuw nsw i64 %add17.i945, 192
  %298 = getelementptr i8, ptr addrspace(1) %add.ptr14, i64 %.idx159.i946
  store <4 x i32> %297, ptr addrspace(1) %298, align 16, !tbaa !13
  %299 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.i146, align 16, !tbaa !13
  %arrayidx24.1.i960 = getelementptr inbounds nuw i8, ptr addrspace(1) %298, i64 16
  store <4 x i32> %299, ptr addrspace(1) %arrayidx24.1.i960, align 16, !tbaa !13
  %300 = load <4 x i32>, ptr addrspace(3) %add.ptr.1187.i, align 16, !tbaa !13
  %301 = getelementptr i8, ptr addrspace(1) %298, i64 32
  store <4 x i32> %300, ptr addrspace(1) %301, align 16, !tbaa !13
  %302 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.1.i, align 16, !tbaa !13
  %arrayidx24.1.1.i988 = getelementptr i8, ptr addrspace(1) %298, i64 48
  store <4 x i32> %302, ptr addrspace(1) %arrayidx24.1.1.i988, align 16, !tbaa !13
  %303 = load <4 x i32>, ptr addrspace(3) %add.ptr.2.i154, align 16, !tbaa !13
  %304 = getelementptr i8, ptr addrspace(1) %298, i64 64
  store <4 x i32> %303, ptr addrspace(1) %304, align 16, !tbaa !13
  %305 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.2.i, align 16, !tbaa !13
  %arrayidx24.1.2.i1016 = getelementptr i8, ptr addrspace(1) %298, i64 80
  store <4 x i32> %305, ptr addrspace(1) %arrayidx24.1.2.i1016, align 16, !tbaa !13
  %306 = load <4 x i32>, ptr addrspace(3) %add.ptr.3.i161, align 16, !tbaa !13
  %307 = getelementptr i8, ptr addrspace(1) %298, i64 96
  store <4 x i32> %306, ptr addrspace(1) %307, align 16, !tbaa !13
  %308 = load <4 x i32>, ptr addrspace(3) %add.ptr.1.3.i, align 16, !tbaa !13
  %arrayidx24.1.3.i1044 = getelementptr i8, ptr addrspace(1) %298, i64 112
  store <4 x i32> %308, ptr addrspace(1) %arrayidx24.1.3.i1044, align 16, !tbaa !13
  %309 = load <4 x i32>, ptr addrspace(3) %add.ptr48.i, align 16, !tbaa !13
  %310 = getelementptr i8, ptr addrspace(1) %298, i64 128
  store <4 x i32> %309, ptr addrspace(1) %310, align 16, !tbaa !13
  %311 = load <4 x i32>, ptr addrspace(3) %add.ptr48.1.i, align 16, !tbaa !13
  %arrayidx67.1.i1070 = getelementptr i8, ptr addrspace(1) %298, i64 144
  store <4 x i32> %311, ptr addrspace(1) %arrayidx67.1.i1070, align 16, !tbaa !13
  %312 = load <4 x i32>, ptr addrspace(3) %add.ptr48.1201.i, align 16, !tbaa !13
  %313 = getelementptr i8, ptr addrspace(1) %298, i64 160
  store <4 x i32> %312, ptr addrspace(1) %313, align 16, !tbaa !13
  %314 = load <4 x i32>, ptr addrspace(3) %add.ptr48.1.1.i, align 16, !tbaa !13
  %arrayidx67.1.1.i1098 = getelementptr i8, ptr addrspace(1) %298, i64 176
  store <4 x i32> %314, ptr addrspace(1) %arrayidx67.1.1.i1098, align 16, !tbaa !13
  fence syncscope("workgroup") release
  tail call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  %vecext.i1099 = extractelement <4 x i32> %297, i64 0
  %vecext101.i1100 = extractelement <4 x i32> %309, i64 0
  %315 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.i1099, i32 %vecext101.i1100, <16 x i32> %240, i32 0, i32 0, i32 0)
  %vecext.1.i1101 = extractelement <4 x i32> %297, i64 1
  %vecext101.1.i1102 = extractelement <4 x i32> %309, i64 1
  %316 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.i1101, i32 %vecext101.1.i1102, <16 x i32> %315, i32 0, i32 0, i32 0)
  %vecext.2.i1103 = extractelement <4 x i32> %297, i64 2
  %vecext101.2.i1104 = extractelement <4 x i32> %309, i64 2
  %317 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.i1103, i32 %vecext101.2.i1104, <16 x i32> %316, i32 0, i32 0, i32 0)
  %vecext.3.i1105 = extractelement <4 x i32> %297, i64 3
  %vecext101.3.i1106 = extractelement <4 x i32> %309, i64 3
  %318 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.i1105, i32 %vecext101.3.i1106, <16 x i32> %317, i32 0, i32 0, i32 0)
  %vecext.1205.i1107 = extractelement <4 x i32> %299, i64 0
  %vecext101.1206.i1108 = extractelement <4 x i32> %311, i64 0
  %319 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.i1107, i32 %vecext101.1206.i1108, <16 x i32> %318, i32 0, i32 0, i32 0)
  %vecext.1.1.i1109 = extractelement <4 x i32> %299, i64 1
  %vecext101.1.1.i1110 = extractelement <4 x i32> %311, i64 1
  %320 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.i1109, i32 %vecext101.1.1.i1110, <16 x i32> %319, i32 0, i32 0, i32 0)
  %vecext.2.1.i1111 = extractelement <4 x i32> %299, i64 2
  %vecext101.2.1.i1112 = extractelement <4 x i32> %311, i64 2
  %321 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.i1111, i32 %vecext101.2.1.i1112, <16 x i32> %320, i32 0, i32 0, i32 0)
  %vecext.3.1.i1113 = extractelement <4 x i32> %299, i64 3
  %vecext101.3.1.i1114 = extractelement <4 x i32> %311, i64 3
  %322 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.i1113, i32 %vecext101.3.1.i1114, <16 x i32> %321, i32 0, i32 0, i32 0)
  %vecext101.1210.i1115 = extractelement <4 x i32> %312, i64 0
  %323 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.i1099, i32 %vecext101.1210.i1115, <16 x i32> %248, i32 0, i32 0, i32 0)
  %vecext101.1.1214.i1117 = extractelement <4 x i32> %312, i64 1
  %324 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.i1101, i32 %vecext101.1.1214.i1117, <16 x i32> %323, i32 0, i32 0, i32 0)
  %vecext101.2.1218.i1119 = extractelement <4 x i32> %312, i64 2
  %325 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.i1103, i32 %vecext101.2.1218.i1119, <16 x i32> %324, i32 0, i32 0, i32 0)
  %vecext101.3.1222.i1121 = extractelement <4 x i32> %312, i64 3
  %326 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.i1105, i32 %vecext101.3.1222.i1121, <16 x i32> %325, i32 0, i32 0, i32 0)
  %vecext101.1206.1.i1123 = extractelement <4 x i32> %314, i64 0
  %327 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.i1107, i32 %vecext101.1206.1.i1123, <16 x i32> %326, i32 0, i32 0, i32 0)
  %vecext101.1.1.1.i1125 = extractelement <4 x i32> %314, i64 1
  %328 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.i1109, i32 %vecext101.1.1.1.i1125, <16 x i32> %327, i32 0, i32 0, i32 0)
  %vecext101.2.1.1.i1127 = extractelement <4 x i32> %314, i64 2
  %329 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.i1111, i32 %vecext101.2.1.1.i1127, <16 x i32> %328, i32 0, i32 0, i32 0)
  %vecext101.3.1.1.i1129 = extractelement <4 x i32> %314, i64 3
  %330 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.i1113, i32 %vecext101.3.1.1.i1129, <16 x i32> %329, i32 0, i32 0, i32 0)
  %vecext.1227.i1131 = extractelement <4 x i32> %300, i64 0
  %331 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1227.i1131, i32 %vecext101.i1100, <16 x i32> %256, i32 0, i32 0, i32 0)
  %vecext.1.1230.i1133 = extractelement <4 x i32> %300, i64 1
  %332 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1230.i1133, i32 %vecext101.1.i1102, <16 x i32> %331, i32 0, i32 0, i32 0)
  %vecext.2.1233.i1135 = extractelement <4 x i32> %300, i64 2
  %333 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1233.i1135, i32 %vecext101.2.i1104, <16 x i32> %332, i32 0, i32 0, i32 0)
  %vecext.3.1236.i1137 = extractelement <4 x i32> %300, i64 3
  %334 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1236.i1137, i32 %vecext101.3.i1106, <16 x i32> %333, i32 0, i32 0, i32 0)
  %vecext.1205.1242.i1139 = extractelement <4 x i32> %302, i64 0
  %335 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.1242.i1139, i32 %vecext101.1206.i1108, <16 x i32> %334, i32 0, i32 0, i32 0)
  %vecext.1.1.1245.i1141 = extractelement <4 x i32> %302, i64 1
  %336 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1245.i1141, i32 %vecext101.1.1.i1110, <16 x i32> %335, i32 0, i32 0, i32 0)
  %vecext.2.1.1248.i1143 = extractelement <4 x i32> %302, i64 2
  %337 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1248.i1143, i32 %vecext101.2.1.i1112, <16 x i32> %336, i32 0, i32 0, i32 0)
  %vecext.3.1.1251.i1145 = extractelement <4 x i32> %302, i64 3
  %338 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1251.i1145, i32 %vecext101.3.1.i1114, <16 x i32> %337, i32 0, i32 0, i32 0)
  %339 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1227.i1131, i32 %vecext101.1210.i1115, <16 x i32> %264, i32 0, i32 0, i32 0)
  %340 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1230.i1133, i32 %vecext101.1.1214.i1117, <16 x i32> %339, i32 0, i32 0, i32 0)
  %341 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1233.i1135, i32 %vecext101.2.1218.i1119, <16 x i32> %340, i32 0, i32 0, i32 0)
  %342 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1236.i1137, i32 %vecext101.3.1222.i1121, <16 x i32> %341, i32 0, i32 0, i32 0)
  %343 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.1242.i1139, i32 %vecext101.1206.1.i1123, <16 x i32> %342, i32 0, i32 0, i32 0)
  %344 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.1245.i1141, i32 %vecext101.1.1.1.i1125, <16 x i32> %343, i32 0, i32 0, i32 0)
  %345 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.1248.i1143, i32 %vecext101.2.1.1.i1127, <16 x i32> %344, i32 0, i32 0, i32 0)
  %346 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.1251.i1145, i32 %vecext101.3.1.1.i1129, <16 x i32> %345, i32 0, i32 0, i32 0)
  %vecext.2255.i1155 = extractelement <4 x i32> %303, i64 0
  %347 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2255.i1155, i32 %vecext101.i1100, <16 x i32> %272, i32 0, i32 0, i32 0)
  %vecext.1.2.i1157 = extractelement <4 x i32> %303, i64 1
  %348 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2.i1157, i32 %vecext101.1.i1102, <16 x i32> %347, i32 0, i32 0, i32 0)
  %vecext.2.2.i1159 = extractelement <4 x i32> %303, i64 2
  %349 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2.i1159, i32 %vecext101.2.i1104, <16 x i32> %348, i32 0, i32 0, i32 0)
  %vecext.3.2.i1161 = extractelement <4 x i32> %303, i64 3
  %350 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2.i1161, i32 %vecext101.3.i1106, <16 x i32> %349, i32 0, i32 0, i32 0)
  %vecext.1205.2.i1163 = extractelement <4 x i32> %305, i64 0
  %351 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.2.i1163, i32 %vecext101.1206.i1108, <16 x i32> %350, i32 0, i32 0, i32 0)
  %vecext.1.1.2.i1165 = extractelement <4 x i32> %305, i64 1
  %352 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2.i1165, i32 %vecext101.1.1.i1110, <16 x i32> %351, i32 0, i32 0, i32 0)
  %vecext.2.1.2.i1167 = extractelement <4 x i32> %305, i64 2
  %353 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2.i1167, i32 %vecext101.2.1.i1112, <16 x i32> %352, i32 0, i32 0, i32 0)
  %vecext.3.1.2.i1169 = extractelement <4 x i32> %305, i64 3
  %354 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2.i1169, i32 %vecext101.3.1.i1114, <16 x i32> %353, i32 0, i32 0, i32 0)
  %355 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2255.i1155, i32 %vecext101.1210.i1115, <16 x i32> %280, i32 0, i32 0, i32 0)
  %356 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.2.i1157, i32 %vecext101.1.1214.i1117, <16 x i32> %355, i32 0, i32 0, i32 0)
  %357 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.2.i1159, i32 %vecext101.2.1218.i1119, <16 x i32> %356, i32 0, i32 0, i32 0)
  %358 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.2.i1161, i32 %vecext101.3.1222.i1121, <16 x i32> %357, i32 0, i32 0, i32 0)
  %359 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.2.i1163, i32 %vecext101.1206.1.i1123, <16 x i32> %358, i32 0, i32 0, i32 0)
  %360 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.2.i1165, i32 %vecext101.1.1.1.i1125, <16 x i32> %359, i32 0, i32 0, i32 0)
  %361 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.2.i1167, i32 %vecext101.2.1.1.i1127, <16 x i32> %360, i32 0, i32 0, i32 0)
  %362 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.2.i1169, i32 %vecext101.3.1.1.i1129, <16 x i32> %361, i32 0, i32 0, i32 0)
  %vecext.3258.i1179 = extractelement <4 x i32> %306, i64 0
  %363 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3258.i1179, i32 %vecext101.i1100, <16 x i32> %288, i32 0, i32 0, i32 0)
  %vecext.1.3.i1181 = extractelement <4 x i32> %306, i64 1
  %364 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3.i1181, i32 %vecext101.1.i1102, <16 x i32> %363, i32 0, i32 0, i32 0)
  %vecext.2.3.i1183 = extractelement <4 x i32> %306, i64 2
  %365 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3.i1183, i32 %vecext101.2.i1104, <16 x i32> %364, i32 0, i32 0, i32 0)
  %vecext.3.3.i1185 = extractelement <4 x i32> %306, i64 3
  %366 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3.i1185, i32 %vecext101.3.i1106, <16 x i32> %365, i32 0, i32 0, i32 0)
  %vecext.1205.3.i1187 = extractelement <4 x i32> %308, i64 0
  %367 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.3.i1187, i32 %vecext101.1206.i1108, <16 x i32> %366, i32 0, i32 0, i32 0)
  %vecext.1.1.3.i1189 = extractelement <4 x i32> %308, i64 1
  %368 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3.i1189, i32 %vecext101.1.1.i1110, <16 x i32> %367, i32 0, i32 0, i32 0)
  %vecext.2.1.3.i1191 = extractelement <4 x i32> %308, i64 2
  %369 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3.i1191, i32 %vecext101.2.1.i1112, <16 x i32> %368, i32 0, i32 0, i32 0)
  %vecext.3.1.3.i1193 = extractelement <4 x i32> %308, i64 3
  %370 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3.i1193, i32 %vecext101.3.1.i1114, <16 x i32> %369, i32 0, i32 0, i32 0)
  %371 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3258.i1179, i32 %vecext101.1210.i1115, <16 x i32> %296, i32 0, i32 0, i32 0)
  %372 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.3.i1181, i32 %vecext101.1.1214.i1117, <16 x i32> %371, i32 0, i32 0, i32 0)
  %373 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.3.i1183, i32 %vecext101.2.1218.i1119, <16 x i32> %372, i32 0, i32 0, i32 0)
  %374 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.3.i1185, i32 %vecext101.3.1222.i1121, <16 x i32> %373, i32 0, i32 0, i32 0)
  %375 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1205.3.i1187, i32 %vecext101.1206.1.i1123, <16 x i32> %374, i32 0, i32 0, i32 0)
  %376 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.1.1.3.i1189, i32 %vecext101.1.1.1.i1125, <16 x i32> %375, i32 0, i32 0, i32 0)
  %377 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.2.1.3.i1191, i32 %vecext101.2.1.1.i1127, <16 x i32> %376, i32 0, i32 0, i32 0)
  %378 = tail call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(i32 %vecext.3.1.3.i1193, i32 %vecext101.3.1.1.i1129, <16 x i32> %377, i32 0, i32 0, i32 0)
  %379 = shl nuw nsw i32 %shr, 5
  %invariant.op1977 = or disjoint i32 %379, %mul1.i.i136
  %380 = shl nuw nsw i32 %and20, 5
  %and51 = and i32 %2, 31
  %invariant.op1974 = or disjoint i32 %380, %and51
  %381 = shl nuw nsw i32 %invariant.op1977, 7
  %invariant.op1975 = or disjoint i32 %invariant.op1974, %381
  %vecext = extractelement <16 x i32> %322, i64 0
  %idxprom57 = zext nneg i32 %invariant.op1975 to i64
  %arrayidx58 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57
  store i32 %vecext, ptr addrspace(1) %arrayidx58, align 4, !tbaa !17
  %vecext.1 = extractelement <16 x i32> %330, i64 0
  %382 = zext nneg i32 %invariant.op1975 to i64
  %383 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %382
  %arrayidx58.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %383, i64 256
  store i32 %vecext.1, ptr addrspace(1) %arrayidx58.1, align 4, !tbaa !17
  %mul55.1 = add nuw nsw i32 %381, 8192
  %invariant.op1975.1 = or disjoint i32 %invariant.op1974, %mul55.1
  %vecext.11987 = extractelement <16 x i32> %338, i64 0
  %idxprom57.11988 = zext nneg i32 %invariant.op1975.1 to i64
  %arrayidx58.11989 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988
  store i32 %vecext.11987, ptr addrspace(1) %arrayidx58.11989, align 4, !tbaa !17
  %vecext.1.1 = extractelement <16 x i32> %346, i64 0
  %384 = zext nneg i32 %invariant.op1975.1 to i64
  %385 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %384
  %arrayidx58.1.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %385, i64 256
  store i32 %vecext.1.1, ptr addrspace(1) %arrayidx58.1.1, align 4, !tbaa !17
  %mul55.2 = add nuw nsw i32 %381, 16384
  %invariant.op1975.2 = or disjoint i32 %invariant.op1974, %mul55.2
  %vecext.2 = extractelement <16 x i32> %354, i64 0
  %idxprom57.2 = zext nneg i32 %invariant.op1975.2 to i64
  %arrayidx58.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2
  store i32 %vecext.2, ptr addrspace(1) %arrayidx58.2, align 4, !tbaa !17
  %vecext.1.2 = extractelement <16 x i32> %362, i64 0
  %386 = zext nneg i32 %invariant.op1975.2 to i64
  %387 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %386
  %arrayidx58.1.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %387, i64 256
  store i32 %vecext.1.2, ptr addrspace(1) %arrayidx58.1.2, align 4, !tbaa !17
  %mul55.3 = add nuw nsw i32 %381, 24576
  %invariant.op1975.3 = or disjoint i32 %invariant.op1974, %mul55.3
  %vecext.3 = extractelement <16 x i32> %370, i64 0
  %idxprom57.3 = zext nneg i32 %invariant.op1975.3 to i64
  %arrayidx58.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3
  store i32 %vecext.3, ptr addrspace(1) %arrayidx58.3, align 4, !tbaa !17
  %vecext.1.3 = extractelement <16 x i32> %378, i64 0
  %388 = zext nneg i32 %invariant.op1975.3 to i64
  %389 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %388
  %arrayidx58.1.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %389, i64 256
  store i32 %vecext.1.3, ptr addrspace(1) %arrayidx58.1.3, align 4, !tbaa !17
  %invariant.op1978.1 = shl nuw nsw i32 %invariant.op1977, 7
  %390 = or disjoint i32 %invariant.op1978.1, 128
  %invariant.op1975.11990 = or disjoint i32 %invariant.op1974, %390
  %vecext.11991 = extractelement <16 x i32> %322, i64 1
  %idxprom57.11992 = zext nneg i32 %invariant.op1975.11990 to i64
  %arrayidx58.11993 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11992
  store i32 %vecext.11991, ptr addrspace(1) %arrayidx58.11993, align 4, !tbaa !17
  %vecext.1.11995 = extractelement <16 x i32> %330, i64 1
  %391 = zext nneg i32 %invariant.op1975.11990 to i64
  %392 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %391
  %arrayidx58.1.11998 = getelementptr inbounds nuw i8, ptr addrspace(1) %392, i64 256
  store i32 %vecext.1.11995, ptr addrspace(1) %arrayidx58.1.11998, align 4, !tbaa !17
  %mul55.1.1 = add nuw nsw i32 %invariant.op1978.1, 8320
  %invariant.op1975.1.1 = or disjoint i32 %invariant.op1974, %mul55.1.1
  %vecext.11987.1 = extractelement <16 x i32> %338, i64 1
  %idxprom57.11988.1 = zext nneg i32 %invariant.op1975.1.1 to i64
  %arrayidx58.11989.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.1
  store i32 %vecext.11987.1, ptr addrspace(1) %arrayidx58.11989.1, align 4, !tbaa !17
  %vecext.1.1.1 = extractelement <16 x i32> %346, i64 1
  %393 = zext nneg i32 %invariant.op1975.1.1 to i64
  %394 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %393
  %arrayidx58.1.1.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %394, i64 256
  store i32 %vecext.1.1.1, ptr addrspace(1) %arrayidx58.1.1.1, align 4, !tbaa !17
  %mul55.2.1 = add nuw nsw i32 %invariant.op1978.1, 16512
  %invariant.op1975.2.1 = or disjoint i32 %invariant.op1974, %mul55.2.1
  %vecext.2.1 = extractelement <16 x i32> %354, i64 1
  %idxprom57.2.1 = zext nneg i32 %invariant.op1975.2.1 to i64
  %arrayidx58.2.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.1
  store i32 %vecext.2.1, ptr addrspace(1) %arrayidx58.2.1, align 4, !tbaa !17
  %vecext.1.2.1 = extractelement <16 x i32> %362, i64 1
  %395 = zext nneg i32 %invariant.op1975.2.1 to i64
  %396 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %395
  %arrayidx58.1.2.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %396, i64 256
  store i32 %vecext.1.2.1, ptr addrspace(1) %arrayidx58.1.2.1, align 4, !tbaa !17
  %mul55.3.1 = add nuw nsw i32 %invariant.op1978.1, 24704
  %invariant.op1975.3.1 = or disjoint i32 %invariant.op1974, %mul55.3.1
  %vecext.3.1 = extractelement <16 x i32> %370, i64 1
  %idxprom57.3.1 = zext nneg i32 %invariant.op1975.3.1 to i64
  %arrayidx58.3.1 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.1
  store i32 %vecext.3.1, ptr addrspace(1) %arrayidx58.3.1, align 4, !tbaa !17
  %vecext.1.3.1 = extractelement <16 x i32> %378, i64 1
  %397 = zext nneg i32 %invariant.op1975.3.1 to i64
  %398 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %397
  %arrayidx58.1.3.1 = getelementptr inbounds nuw i8, ptr addrspace(1) %398, i64 256
  store i32 %vecext.1.3.1, ptr addrspace(1) %arrayidx58.1.3.1, align 4, !tbaa !17
  %invariant.op1978.2 = shl nuw nsw i32 %invariant.op1977, 7
  %399 = or disjoint i32 %invariant.op1978.2, 256
  %invariant.op1975.22000 = or disjoint i32 %invariant.op1974, %399
  %vecext.22001 = extractelement <16 x i32> %322, i64 2
  %idxprom57.22002 = zext nneg i32 %invariant.op1975.22000 to i64
  %arrayidx58.22003 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.22002
  store i32 %vecext.22001, ptr addrspace(1) %arrayidx58.22003, align 4, !tbaa !17
  %vecext.1.22005 = extractelement <16 x i32> %330, i64 2
  %400 = zext nneg i32 %invariant.op1975.22000 to i64
  %401 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %400
  %arrayidx58.1.22008 = getelementptr inbounds nuw i8, ptr addrspace(1) %401, i64 256
  store i32 %vecext.1.22005, ptr addrspace(1) %arrayidx58.1.22008, align 4, !tbaa !17
  %mul55.1.2 = add nuw nsw i32 %invariant.op1978.2, 8448
  %invariant.op1975.1.2 = or disjoint i32 %invariant.op1974, %mul55.1.2
  %vecext.11987.2 = extractelement <16 x i32> %338, i64 2
  %idxprom57.11988.2 = zext nneg i32 %invariant.op1975.1.2 to i64
  %arrayidx58.11989.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.2
  store i32 %vecext.11987.2, ptr addrspace(1) %arrayidx58.11989.2, align 4, !tbaa !17
  %vecext.1.1.2 = extractelement <16 x i32> %346, i64 2
  %402 = zext nneg i32 %invariant.op1975.1.2 to i64
  %403 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %402
  %arrayidx58.1.1.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %403, i64 256
  store i32 %vecext.1.1.2, ptr addrspace(1) %arrayidx58.1.1.2, align 4, !tbaa !17
  %mul55.2.2 = add nuw nsw i32 %invariant.op1978.2, 16640
  %invariant.op1975.2.2 = or disjoint i32 %invariant.op1974, %mul55.2.2
  %vecext.2.2 = extractelement <16 x i32> %354, i64 2
  %idxprom57.2.2 = zext nneg i32 %invariant.op1975.2.2 to i64
  %arrayidx58.2.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.2
  store i32 %vecext.2.2, ptr addrspace(1) %arrayidx58.2.2, align 4, !tbaa !17
  %vecext.1.2.2 = extractelement <16 x i32> %362, i64 2
  %404 = zext nneg i32 %invariant.op1975.2.2 to i64
  %405 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %404
  %arrayidx58.1.2.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %405, i64 256
  store i32 %vecext.1.2.2, ptr addrspace(1) %arrayidx58.1.2.2, align 4, !tbaa !17
  %mul55.3.2 = add nuw nsw i32 %invariant.op1978.2, 24832
  %invariant.op1975.3.2 = or disjoint i32 %invariant.op1974, %mul55.3.2
  %vecext.3.2 = extractelement <16 x i32> %370, i64 2
  %idxprom57.3.2 = zext nneg i32 %invariant.op1975.3.2 to i64
  %arrayidx58.3.2 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.2
  store i32 %vecext.3.2, ptr addrspace(1) %arrayidx58.3.2, align 4, !tbaa !17
  %vecext.1.3.2 = extractelement <16 x i32> %378, i64 2
  %406 = zext nneg i32 %invariant.op1975.3.2 to i64
  %407 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %406
  %arrayidx58.1.3.2 = getelementptr inbounds nuw i8, ptr addrspace(1) %407, i64 256
  store i32 %vecext.1.3.2, ptr addrspace(1) %arrayidx58.1.3.2, align 4, !tbaa !17
  %invariant.op1978.3 = shl nuw nsw i32 %invariant.op1977, 7
  %408 = or disjoint i32 %invariant.op1978.3, 384
  %invariant.op1975.32010 = or disjoint i32 %invariant.op1974, %408
  %vecext.32011 = extractelement <16 x i32> %322, i64 3
  %idxprom57.32012 = zext nneg i32 %invariant.op1975.32010 to i64
  %arrayidx58.32013 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.32012
  store i32 %vecext.32011, ptr addrspace(1) %arrayidx58.32013, align 4, !tbaa !17
  %vecext.1.32015 = extractelement <16 x i32> %330, i64 3
  %409 = zext nneg i32 %invariant.op1975.32010 to i64
  %410 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %409
  %arrayidx58.1.32018 = getelementptr inbounds nuw i8, ptr addrspace(1) %410, i64 256
  store i32 %vecext.1.32015, ptr addrspace(1) %arrayidx58.1.32018, align 4, !tbaa !17
  %mul55.1.3 = add nuw nsw i32 %invariant.op1978.3, 8576
  %invariant.op1975.1.3 = or disjoint i32 %invariant.op1974, %mul55.1.3
  %vecext.11987.3 = extractelement <16 x i32> %338, i64 3
  %idxprom57.11988.3 = zext nneg i32 %invariant.op1975.1.3 to i64
  %arrayidx58.11989.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.3
  store i32 %vecext.11987.3, ptr addrspace(1) %arrayidx58.11989.3, align 4, !tbaa !17
  %vecext.1.1.3 = extractelement <16 x i32> %346, i64 3
  %411 = zext nneg i32 %invariant.op1975.1.3 to i64
  %412 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %411
  %arrayidx58.1.1.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %412, i64 256
  store i32 %vecext.1.1.3, ptr addrspace(1) %arrayidx58.1.1.3, align 4, !tbaa !17
  %mul55.2.3 = add nuw nsw i32 %invariant.op1978.3, 16768
  %invariant.op1975.2.3 = or disjoint i32 %invariant.op1974, %mul55.2.3
  %vecext.2.3 = extractelement <16 x i32> %354, i64 3
  %idxprom57.2.3 = zext nneg i32 %invariant.op1975.2.3 to i64
  %arrayidx58.2.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.3
  store i32 %vecext.2.3, ptr addrspace(1) %arrayidx58.2.3, align 4, !tbaa !17
  %vecext.1.2.3 = extractelement <16 x i32> %362, i64 3
  %413 = zext nneg i32 %invariant.op1975.2.3 to i64
  %414 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %413
  %arrayidx58.1.2.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %414, i64 256
  store i32 %vecext.1.2.3, ptr addrspace(1) %arrayidx58.1.2.3, align 4, !tbaa !17
  %mul55.3.3 = add nuw nsw i32 %invariant.op1978.3, 24960
  %invariant.op1975.3.3 = or disjoint i32 %invariant.op1974, %mul55.3.3
  %vecext.3.3 = extractelement <16 x i32> %370, i64 3
  %idxprom57.3.3 = zext nneg i32 %invariant.op1975.3.3 to i64
  %arrayidx58.3.3 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.3
  store i32 %vecext.3.3, ptr addrspace(1) %arrayidx58.3.3, align 4, !tbaa !17
  %vecext.1.3.3 = extractelement <16 x i32> %378, i64 3
  %415 = zext nneg i32 %invariant.op1975.3.3 to i64
  %416 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %415
  %arrayidx58.1.3.3 = getelementptr inbounds nuw i8, ptr addrspace(1) %416, i64 256
  store i32 %vecext.1.3.3, ptr addrspace(1) %arrayidx58.1.3.3, align 4, !tbaa !17
  %invariant.op1979.4 = shl nuw nsw i32 %invariant.op1977, 7
  %417 = or disjoint i32 %invariant.op1979.4, 1024
  %invariant.op1975.4 = or disjoint i32 %invariant.op1974, %417
  %vecext.4 = extractelement <16 x i32> %322, i64 4
  %idxprom57.4 = zext nneg i32 %invariant.op1975.4 to i64
  %arrayidx58.4 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.4
  store i32 %vecext.4, ptr addrspace(1) %arrayidx58.4, align 4, !tbaa !17
  %vecext.1.4 = extractelement <16 x i32> %330, i64 4
  %418 = zext nneg i32 %invariant.op1975.4 to i64
  %419 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %418
  %arrayidx58.1.4 = getelementptr inbounds nuw i8, ptr addrspace(1) %419, i64 256
  store i32 %vecext.1.4, ptr addrspace(1) %arrayidx58.1.4, align 4, !tbaa !17
  %mul55.1.4 = add nuw nsw i32 %invariant.op1979.4, 9216
  %invariant.op1975.1.4 = or disjoint i32 %invariant.op1974, %mul55.1.4
  %vecext.11987.4 = extractelement <16 x i32> %338, i64 4
  %idxprom57.11988.4 = zext nneg i32 %invariant.op1975.1.4 to i64
  %arrayidx58.11989.4 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.4
  store i32 %vecext.11987.4, ptr addrspace(1) %arrayidx58.11989.4, align 4, !tbaa !17
  %vecext.1.1.4 = extractelement <16 x i32> %346, i64 4
  %420 = zext nneg i32 %invariant.op1975.1.4 to i64
  %421 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %420
  %arrayidx58.1.1.4 = getelementptr inbounds nuw i8, ptr addrspace(1) %421, i64 256
  store i32 %vecext.1.1.4, ptr addrspace(1) %arrayidx58.1.1.4, align 4, !tbaa !17
  %mul55.2.4 = add nuw nsw i32 %invariant.op1979.4, 17408
  %invariant.op1975.2.4 = or disjoint i32 %invariant.op1974, %mul55.2.4
  %vecext.2.4 = extractelement <16 x i32> %354, i64 4
  %idxprom57.2.4 = zext nneg i32 %invariant.op1975.2.4 to i64
  %arrayidx58.2.4 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.4
  store i32 %vecext.2.4, ptr addrspace(1) %arrayidx58.2.4, align 4, !tbaa !17
  %vecext.1.2.4 = extractelement <16 x i32> %362, i64 4
  %422 = zext nneg i32 %invariant.op1975.2.4 to i64
  %423 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %422
  %arrayidx58.1.2.4 = getelementptr inbounds nuw i8, ptr addrspace(1) %423, i64 256
  store i32 %vecext.1.2.4, ptr addrspace(1) %arrayidx58.1.2.4, align 4, !tbaa !17
  %mul55.3.4 = add nuw nsw i32 %invariant.op1979.4, 25600
  %invariant.op1975.3.4 = or disjoint i32 %invariant.op1974, %mul55.3.4
  %vecext.3.4 = extractelement <16 x i32> %370, i64 4
  %idxprom57.3.4 = zext nneg i32 %invariant.op1975.3.4 to i64
  %arrayidx58.3.4 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.4
  store i32 %vecext.3.4, ptr addrspace(1) %arrayidx58.3.4, align 4, !tbaa !17
  %vecext.1.3.4 = extractelement <16 x i32> %378, i64 4
  %424 = zext nneg i32 %invariant.op1975.3.4 to i64
  %425 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %424
  %arrayidx58.1.3.4 = getelementptr inbounds nuw i8, ptr addrspace(1) %425, i64 256
  store i32 %vecext.1.3.4, ptr addrspace(1) %arrayidx58.1.3.4, align 4, !tbaa !17
  %invariant.op1979.5 = shl nuw nsw i32 %invariant.op1977, 7
  %426 = or disjoint i32 %invariant.op1979.5, 1152
  %invariant.op1975.5 = or disjoint i32 %invariant.op1974, %426
  %vecext.5 = extractelement <16 x i32> %322, i64 5
  %idxprom57.5 = zext nneg i32 %invariant.op1975.5 to i64
  %arrayidx58.5 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.5
  store i32 %vecext.5, ptr addrspace(1) %arrayidx58.5, align 4, !tbaa !17
  %vecext.1.5 = extractelement <16 x i32> %330, i64 5
  %427 = zext nneg i32 %invariant.op1975.5 to i64
  %428 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %427
  %arrayidx58.1.5 = getelementptr inbounds nuw i8, ptr addrspace(1) %428, i64 256
  store i32 %vecext.1.5, ptr addrspace(1) %arrayidx58.1.5, align 4, !tbaa !17
  %mul55.1.5 = add nuw nsw i32 %invariant.op1979.5, 9344
  %invariant.op1975.1.5 = or disjoint i32 %invariant.op1974, %mul55.1.5
  %vecext.11987.5 = extractelement <16 x i32> %338, i64 5
  %idxprom57.11988.5 = zext nneg i32 %invariant.op1975.1.5 to i64
  %arrayidx58.11989.5 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.5
  store i32 %vecext.11987.5, ptr addrspace(1) %arrayidx58.11989.5, align 4, !tbaa !17
  %vecext.1.1.5 = extractelement <16 x i32> %346, i64 5
  %429 = zext nneg i32 %invariant.op1975.1.5 to i64
  %430 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %429
  %arrayidx58.1.1.5 = getelementptr inbounds nuw i8, ptr addrspace(1) %430, i64 256
  store i32 %vecext.1.1.5, ptr addrspace(1) %arrayidx58.1.1.5, align 4, !tbaa !17
  %mul55.2.5 = add nuw nsw i32 %invariant.op1979.5, 17536
  %invariant.op1975.2.5 = or disjoint i32 %invariant.op1974, %mul55.2.5
  %vecext.2.5 = extractelement <16 x i32> %354, i64 5
  %idxprom57.2.5 = zext nneg i32 %invariant.op1975.2.5 to i64
  %arrayidx58.2.5 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.5
  store i32 %vecext.2.5, ptr addrspace(1) %arrayidx58.2.5, align 4, !tbaa !17
  %vecext.1.2.5 = extractelement <16 x i32> %362, i64 5
  %431 = zext nneg i32 %invariant.op1975.2.5 to i64
  %432 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %431
  %arrayidx58.1.2.5 = getelementptr inbounds nuw i8, ptr addrspace(1) %432, i64 256
  store i32 %vecext.1.2.5, ptr addrspace(1) %arrayidx58.1.2.5, align 4, !tbaa !17
  %mul55.3.5 = add nuw nsw i32 %invariant.op1979.5, 25728
  %invariant.op1975.3.5 = or disjoint i32 %invariant.op1974, %mul55.3.5
  %vecext.3.5 = extractelement <16 x i32> %370, i64 5
  %idxprom57.3.5 = zext nneg i32 %invariant.op1975.3.5 to i64
  %arrayidx58.3.5 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.5
  store i32 %vecext.3.5, ptr addrspace(1) %arrayidx58.3.5, align 4, !tbaa !17
  %vecext.1.3.5 = extractelement <16 x i32> %378, i64 5
  %433 = zext nneg i32 %invariant.op1975.3.5 to i64
  %434 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %433
  %arrayidx58.1.3.5 = getelementptr inbounds nuw i8, ptr addrspace(1) %434, i64 256
  store i32 %vecext.1.3.5, ptr addrspace(1) %arrayidx58.1.3.5, align 4, !tbaa !17
  %invariant.op1979.6 = shl nuw nsw i32 %invariant.op1977, 7
  %435 = or disjoint i32 %invariant.op1979.6, 1280
  %invariant.op1975.6 = or disjoint i32 %invariant.op1974, %435
  %vecext.6 = extractelement <16 x i32> %322, i64 6
  %idxprom57.6 = zext nneg i32 %invariant.op1975.6 to i64
  %arrayidx58.6 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.6
  store i32 %vecext.6, ptr addrspace(1) %arrayidx58.6, align 4, !tbaa !17
  %vecext.1.6 = extractelement <16 x i32> %330, i64 6
  %436 = zext nneg i32 %invariant.op1975.6 to i64
  %437 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %436
  %arrayidx58.1.6 = getelementptr inbounds nuw i8, ptr addrspace(1) %437, i64 256
  store i32 %vecext.1.6, ptr addrspace(1) %arrayidx58.1.6, align 4, !tbaa !17
  %mul55.1.6 = add nuw nsw i32 %invariant.op1979.6, 9472
  %invariant.op1975.1.6 = or disjoint i32 %invariant.op1974, %mul55.1.6
  %vecext.11987.6 = extractelement <16 x i32> %338, i64 6
  %idxprom57.11988.6 = zext nneg i32 %invariant.op1975.1.6 to i64
  %arrayidx58.11989.6 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.6
  store i32 %vecext.11987.6, ptr addrspace(1) %arrayidx58.11989.6, align 4, !tbaa !17
  %vecext.1.1.6 = extractelement <16 x i32> %346, i64 6
  %438 = zext nneg i32 %invariant.op1975.1.6 to i64
  %439 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %438
  %arrayidx58.1.1.6 = getelementptr inbounds nuw i8, ptr addrspace(1) %439, i64 256
  store i32 %vecext.1.1.6, ptr addrspace(1) %arrayidx58.1.1.6, align 4, !tbaa !17
  %mul55.2.6 = add nuw nsw i32 %invariant.op1979.6, 17664
  %invariant.op1975.2.6 = or disjoint i32 %invariant.op1974, %mul55.2.6
  %vecext.2.6 = extractelement <16 x i32> %354, i64 6
  %idxprom57.2.6 = zext nneg i32 %invariant.op1975.2.6 to i64
  %arrayidx58.2.6 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.6
  store i32 %vecext.2.6, ptr addrspace(1) %arrayidx58.2.6, align 4, !tbaa !17
  %vecext.1.2.6 = extractelement <16 x i32> %362, i64 6
  %440 = zext nneg i32 %invariant.op1975.2.6 to i64
  %441 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %440
  %arrayidx58.1.2.6 = getelementptr inbounds nuw i8, ptr addrspace(1) %441, i64 256
  store i32 %vecext.1.2.6, ptr addrspace(1) %arrayidx58.1.2.6, align 4, !tbaa !17
  %mul55.3.6 = add nuw nsw i32 %invariant.op1979.6, 25856
  %invariant.op1975.3.6 = or disjoint i32 %invariant.op1974, %mul55.3.6
  %vecext.3.6 = extractelement <16 x i32> %370, i64 6
  %idxprom57.3.6 = zext nneg i32 %invariant.op1975.3.6 to i64
  %arrayidx58.3.6 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.6
  store i32 %vecext.3.6, ptr addrspace(1) %arrayidx58.3.6, align 4, !tbaa !17
  %vecext.1.3.6 = extractelement <16 x i32> %378, i64 6
  %442 = zext nneg i32 %invariant.op1975.3.6 to i64
  %443 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %442
  %arrayidx58.1.3.6 = getelementptr inbounds nuw i8, ptr addrspace(1) %443, i64 256
  store i32 %vecext.1.3.6, ptr addrspace(1) %arrayidx58.1.3.6, align 4, !tbaa !17
  %invariant.op1979.7 = shl nuw nsw i32 %invariant.op1977, 7
  %444 = or disjoint i32 %invariant.op1979.7, 1408
  %invariant.op1975.7 = or disjoint i32 %invariant.op1974, %444
  %vecext.7 = extractelement <16 x i32> %322, i64 7
  %idxprom57.7 = zext nneg i32 %invariant.op1975.7 to i64
  %arrayidx58.7 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.7
  store i32 %vecext.7, ptr addrspace(1) %arrayidx58.7, align 4, !tbaa !17
  %vecext.1.7 = extractelement <16 x i32> %330, i64 7
  %445 = zext nneg i32 %invariant.op1975.7 to i64
  %446 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %445
  %arrayidx58.1.7 = getelementptr inbounds nuw i8, ptr addrspace(1) %446, i64 256
  store i32 %vecext.1.7, ptr addrspace(1) %arrayidx58.1.7, align 4, !tbaa !17
  %mul55.1.7 = add nuw nsw i32 %invariant.op1979.7, 9600
  %invariant.op1975.1.7 = or disjoint i32 %invariant.op1974, %mul55.1.7
  %vecext.11987.7 = extractelement <16 x i32> %338, i64 7
  %idxprom57.11988.7 = zext nneg i32 %invariant.op1975.1.7 to i64
  %arrayidx58.11989.7 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.7
  store i32 %vecext.11987.7, ptr addrspace(1) %arrayidx58.11989.7, align 4, !tbaa !17
  %vecext.1.1.7 = extractelement <16 x i32> %346, i64 7
  %447 = zext nneg i32 %invariant.op1975.1.7 to i64
  %448 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %447
  %arrayidx58.1.1.7 = getelementptr inbounds nuw i8, ptr addrspace(1) %448, i64 256
  store i32 %vecext.1.1.7, ptr addrspace(1) %arrayidx58.1.1.7, align 4, !tbaa !17
  %mul55.2.7 = add nuw nsw i32 %invariant.op1979.7, 17792
  %invariant.op1975.2.7 = or disjoint i32 %invariant.op1974, %mul55.2.7
  %vecext.2.7 = extractelement <16 x i32> %354, i64 7
  %idxprom57.2.7 = zext nneg i32 %invariant.op1975.2.7 to i64
  %arrayidx58.2.7 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.7
  store i32 %vecext.2.7, ptr addrspace(1) %arrayidx58.2.7, align 4, !tbaa !17
  %vecext.1.2.7 = extractelement <16 x i32> %362, i64 7
  %449 = zext nneg i32 %invariant.op1975.2.7 to i64
  %450 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %449
  %arrayidx58.1.2.7 = getelementptr inbounds nuw i8, ptr addrspace(1) %450, i64 256
  store i32 %vecext.1.2.7, ptr addrspace(1) %arrayidx58.1.2.7, align 4, !tbaa !17
  %mul55.3.7 = add nuw nsw i32 %invariant.op1979.7, 25984
  %invariant.op1975.3.7 = or disjoint i32 %invariant.op1974, %mul55.3.7
  %vecext.3.7 = extractelement <16 x i32> %370, i64 7
  %idxprom57.3.7 = zext nneg i32 %invariant.op1975.3.7 to i64
  %arrayidx58.3.7 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.7
  store i32 %vecext.3.7, ptr addrspace(1) %arrayidx58.3.7, align 4, !tbaa !17
  %vecext.1.3.7 = extractelement <16 x i32> %378, i64 7
  %451 = zext nneg i32 %invariant.op1975.3.7 to i64
  %452 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %451
  %arrayidx58.1.3.7 = getelementptr inbounds nuw i8, ptr addrspace(1) %452, i64 256
  store i32 %vecext.1.3.7, ptr addrspace(1) %arrayidx58.1.3.7, align 4, !tbaa !17
  %invariant.op1979.8 = shl nuw nsw i32 %invariant.op1977, 7
  %453 = or disjoint i32 %invariant.op1979.8, 2048
  %invariant.op1975.8 = or disjoint i32 %invariant.op1974, %453
  %vecext.8 = extractelement <16 x i32> %322, i64 8
  %idxprom57.8 = zext nneg i32 %invariant.op1975.8 to i64
  %arrayidx58.8 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.8
  store i32 %vecext.8, ptr addrspace(1) %arrayidx58.8, align 4, !tbaa !17
  %vecext.1.8 = extractelement <16 x i32> %330, i64 8
  %454 = zext nneg i32 %invariant.op1975.8 to i64
  %455 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %454
  %arrayidx58.1.8 = getelementptr inbounds nuw i8, ptr addrspace(1) %455, i64 256
  store i32 %vecext.1.8, ptr addrspace(1) %arrayidx58.1.8, align 4, !tbaa !17
  %mul55.1.8 = add nuw nsw i32 %invariant.op1979.8, 10240
  %invariant.op1975.1.8 = or disjoint i32 %invariant.op1974, %mul55.1.8
  %vecext.11987.8 = extractelement <16 x i32> %338, i64 8
  %idxprom57.11988.8 = zext nneg i32 %invariant.op1975.1.8 to i64
  %arrayidx58.11989.8 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.8
  store i32 %vecext.11987.8, ptr addrspace(1) %arrayidx58.11989.8, align 4, !tbaa !17
  %vecext.1.1.8 = extractelement <16 x i32> %346, i64 8
  %456 = zext nneg i32 %invariant.op1975.1.8 to i64
  %457 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %456
  %arrayidx58.1.1.8 = getelementptr inbounds nuw i8, ptr addrspace(1) %457, i64 256
  store i32 %vecext.1.1.8, ptr addrspace(1) %arrayidx58.1.1.8, align 4, !tbaa !17
  %mul55.2.8 = add nuw nsw i32 %invariant.op1979.8, 18432
  %invariant.op1975.2.8 = or disjoint i32 %invariant.op1974, %mul55.2.8
  %vecext.2.8 = extractelement <16 x i32> %354, i64 8
  %idxprom57.2.8 = zext nneg i32 %invariant.op1975.2.8 to i64
  %arrayidx58.2.8 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.8
  store i32 %vecext.2.8, ptr addrspace(1) %arrayidx58.2.8, align 4, !tbaa !17
  %vecext.1.2.8 = extractelement <16 x i32> %362, i64 8
  %458 = zext nneg i32 %invariant.op1975.2.8 to i64
  %459 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %458
  %arrayidx58.1.2.8 = getelementptr inbounds nuw i8, ptr addrspace(1) %459, i64 256
  store i32 %vecext.1.2.8, ptr addrspace(1) %arrayidx58.1.2.8, align 4, !tbaa !17
  %mul55.3.8 = add nuw nsw i32 %invariant.op1979.8, 26624
  %invariant.op1975.3.8 = or disjoint i32 %invariant.op1974, %mul55.3.8
  %vecext.3.8 = extractelement <16 x i32> %370, i64 8
  %idxprom57.3.8 = zext nneg i32 %invariant.op1975.3.8 to i64
  %arrayidx58.3.8 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.8
  store i32 %vecext.3.8, ptr addrspace(1) %arrayidx58.3.8, align 4, !tbaa !17
  %vecext.1.3.8 = extractelement <16 x i32> %378, i64 8
  %460 = zext nneg i32 %invariant.op1975.3.8 to i64
  %461 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %460
  %arrayidx58.1.3.8 = getelementptr inbounds nuw i8, ptr addrspace(1) %461, i64 256
  store i32 %vecext.1.3.8, ptr addrspace(1) %arrayidx58.1.3.8, align 4, !tbaa !17
  %invariant.op1979.9 = shl nuw nsw i32 %invariant.op1977, 7
  %462 = or disjoint i32 %invariant.op1979.9, 2176
  %invariant.op1975.9 = or disjoint i32 %invariant.op1974, %462
  %vecext.9 = extractelement <16 x i32> %322, i64 9
  %idxprom57.9 = zext nneg i32 %invariant.op1975.9 to i64
  %arrayidx58.9 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.9
  store i32 %vecext.9, ptr addrspace(1) %arrayidx58.9, align 4, !tbaa !17
  %vecext.1.9 = extractelement <16 x i32> %330, i64 9
  %463 = zext nneg i32 %invariant.op1975.9 to i64
  %464 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %463
  %arrayidx58.1.9 = getelementptr inbounds nuw i8, ptr addrspace(1) %464, i64 256
  store i32 %vecext.1.9, ptr addrspace(1) %arrayidx58.1.9, align 4, !tbaa !17
  %mul55.1.9 = add nuw nsw i32 %invariant.op1979.9, 10368
  %invariant.op1975.1.9 = or disjoint i32 %invariant.op1974, %mul55.1.9
  %vecext.11987.9 = extractelement <16 x i32> %338, i64 9
  %idxprom57.11988.9 = zext nneg i32 %invariant.op1975.1.9 to i64
  %arrayidx58.11989.9 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.9
  store i32 %vecext.11987.9, ptr addrspace(1) %arrayidx58.11989.9, align 4, !tbaa !17
  %vecext.1.1.9 = extractelement <16 x i32> %346, i64 9
  %465 = zext nneg i32 %invariant.op1975.1.9 to i64
  %466 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %465
  %arrayidx58.1.1.9 = getelementptr inbounds nuw i8, ptr addrspace(1) %466, i64 256
  store i32 %vecext.1.1.9, ptr addrspace(1) %arrayidx58.1.1.9, align 4, !tbaa !17
  %mul55.2.9 = add nuw nsw i32 %invariant.op1979.9, 18560
  %invariant.op1975.2.9 = or disjoint i32 %invariant.op1974, %mul55.2.9
  %vecext.2.9 = extractelement <16 x i32> %354, i64 9
  %idxprom57.2.9 = zext nneg i32 %invariant.op1975.2.9 to i64
  %arrayidx58.2.9 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.9
  store i32 %vecext.2.9, ptr addrspace(1) %arrayidx58.2.9, align 4, !tbaa !17
  %vecext.1.2.9 = extractelement <16 x i32> %362, i64 9
  %467 = zext nneg i32 %invariant.op1975.2.9 to i64
  %468 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %467
  %arrayidx58.1.2.9 = getelementptr inbounds nuw i8, ptr addrspace(1) %468, i64 256
  store i32 %vecext.1.2.9, ptr addrspace(1) %arrayidx58.1.2.9, align 4, !tbaa !17
  %mul55.3.9 = add nuw nsw i32 %invariant.op1979.9, 26752
  %invariant.op1975.3.9 = or disjoint i32 %invariant.op1974, %mul55.3.9
  %vecext.3.9 = extractelement <16 x i32> %370, i64 9
  %idxprom57.3.9 = zext nneg i32 %invariant.op1975.3.9 to i64
  %arrayidx58.3.9 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.9
  store i32 %vecext.3.9, ptr addrspace(1) %arrayidx58.3.9, align 4, !tbaa !17
  %vecext.1.3.9 = extractelement <16 x i32> %378, i64 9
  %469 = zext nneg i32 %invariant.op1975.3.9 to i64
  %470 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %469
  %arrayidx58.1.3.9 = getelementptr inbounds nuw i8, ptr addrspace(1) %470, i64 256
  store i32 %vecext.1.3.9, ptr addrspace(1) %arrayidx58.1.3.9, align 4, !tbaa !17
  %invariant.op1979.10 = shl nuw nsw i32 %invariant.op1977, 7
  %471 = or disjoint i32 %invariant.op1979.10, 2304
  %invariant.op1975.10 = or disjoint i32 %invariant.op1974, %471
  %vecext.10 = extractelement <16 x i32> %322, i64 10
  %idxprom57.10 = zext nneg i32 %invariant.op1975.10 to i64
  %arrayidx58.10 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.10
  store i32 %vecext.10, ptr addrspace(1) %arrayidx58.10, align 4, !tbaa !17
  %vecext.1.10 = extractelement <16 x i32> %330, i64 10
  %472 = zext nneg i32 %invariant.op1975.10 to i64
  %473 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %472
  %arrayidx58.1.10 = getelementptr inbounds nuw i8, ptr addrspace(1) %473, i64 256
  store i32 %vecext.1.10, ptr addrspace(1) %arrayidx58.1.10, align 4, !tbaa !17
  %mul55.1.10 = add nuw nsw i32 %invariant.op1979.10, 10496
  %invariant.op1975.1.10 = or disjoint i32 %invariant.op1974, %mul55.1.10
  %vecext.11987.10 = extractelement <16 x i32> %338, i64 10
  %idxprom57.11988.10 = zext nneg i32 %invariant.op1975.1.10 to i64
  %arrayidx58.11989.10 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.10
  store i32 %vecext.11987.10, ptr addrspace(1) %arrayidx58.11989.10, align 4, !tbaa !17
  %vecext.1.1.10 = extractelement <16 x i32> %346, i64 10
  %474 = zext nneg i32 %invariant.op1975.1.10 to i64
  %475 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %474
  %arrayidx58.1.1.10 = getelementptr inbounds nuw i8, ptr addrspace(1) %475, i64 256
  store i32 %vecext.1.1.10, ptr addrspace(1) %arrayidx58.1.1.10, align 4, !tbaa !17
  %mul55.2.10 = add nuw nsw i32 %invariant.op1979.10, 18688
  %invariant.op1975.2.10 = or disjoint i32 %invariant.op1974, %mul55.2.10
  %vecext.2.10 = extractelement <16 x i32> %354, i64 10
  %idxprom57.2.10 = zext nneg i32 %invariant.op1975.2.10 to i64
  %arrayidx58.2.10 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.10
  store i32 %vecext.2.10, ptr addrspace(1) %arrayidx58.2.10, align 4, !tbaa !17
  %vecext.1.2.10 = extractelement <16 x i32> %362, i64 10
  %476 = zext nneg i32 %invariant.op1975.2.10 to i64
  %477 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %476
  %arrayidx58.1.2.10 = getelementptr inbounds nuw i8, ptr addrspace(1) %477, i64 256
  store i32 %vecext.1.2.10, ptr addrspace(1) %arrayidx58.1.2.10, align 4, !tbaa !17
  %mul55.3.10 = add nuw nsw i32 %invariant.op1979.10, 26880
  %invariant.op1975.3.10 = or disjoint i32 %invariant.op1974, %mul55.3.10
  %vecext.3.10 = extractelement <16 x i32> %370, i64 10
  %idxprom57.3.10 = zext nneg i32 %invariant.op1975.3.10 to i64
  %arrayidx58.3.10 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.10
  store i32 %vecext.3.10, ptr addrspace(1) %arrayidx58.3.10, align 4, !tbaa !17
  %vecext.1.3.10 = extractelement <16 x i32> %378, i64 10
  %478 = zext nneg i32 %invariant.op1975.3.10 to i64
  %479 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %478
  %arrayidx58.1.3.10 = getelementptr inbounds nuw i8, ptr addrspace(1) %479, i64 256
  store i32 %vecext.1.3.10, ptr addrspace(1) %arrayidx58.1.3.10, align 4, !tbaa !17
  %invariant.op1979.11 = shl nuw nsw i32 %invariant.op1977, 7
  %480 = or disjoint i32 %invariant.op1979.11, 2432
  %invariant.op1975.11 = or disjoint i32 %invariant.op1974, %480
  %vecext.11 = extractelement <16 x i32> %322, i64 11
  %idxprom57.11 = zext nneg i32 %invariant.op1975.11 to i64
  %arrayidx58.11 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11
  store i32 %vecext.11, ptr addrspace(1) %arrayidx58.11, align 4, !tbaa !17
  %vecext.1.11 = extractelement <16 x i32> %330, i64 11
  %481 = zext nneg i32 %invariant.op1975.11 to i64
  %482 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %481
  %arrayidx58.1.11 = getelementptr inbounds nuw i8, ptr addrspace(1) %482, i64 256
  store i32 %vecext.1.11, ptr addrspace(1) %arrayidx58.1.11, align 4, !tbaa !17
  %mul55.1.11 = add nuw nsw i32 %invariant.op1979.11, 10624
  %invariant.op1975.1.11 = or disjoint i32 %invariant.op1974, %mul55.1.11
  %vecext.11987.11 = extractelement <16 x i32> %338, i64 11
  %idxprom57.11988.11 = zext nneg i32 %invariant.op1975.1.11 to i64
  %arrayidx58.11989.11 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.11
  store i32 %vecext.11987.11, ptr addrspace(1) %arrayidx58.11989.11, align 4, !tbaa !17
  %vecext.1.1.11 = extractelement <16 x i32> %346, i64 11
  %483 = zext nneg i32 %invariant.op1975.1.11 to i64
  %484 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %483
  %arrayidx58.1.1.11 = getelementptr inbounds nuw i8, ptr addrspace(1) %484, i64 256
  store i32 %vecext.1.1.11, ptr addrspace(1) %arrayidx58.1.1.11, align 4, !tbaa !17
  %mul55.2.11 = add nuw nsw i32 %invariant.op1979.11, 18816
  %invariant.op1975.2.11 = or disjoint i32 %invariant.op1974, %mul55.2.11
  %vecext.2.11 = extractelement <16 x i32> %354, i64 11
  %idxprom57.2.11 = zext nneg i32 %invariant.op1975.2.11 to i64
  %arrayidx58.2.11 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.11
  store i32 %vecext.2.11, ptr addrspace(1) %arrayidx58.2.11, align 4, !tbaa !17
  %vecext.1.2.11 = extractelement <16 x i32> %362, i64 11
  %485 = zext nneg i32 %invariant.op1975.2.11 to i64
  %486 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %485
  %arrayidx58.1.2.11 = getelementptr inbounds nuw i8, ptr addrspace(1) %486, i64 256
  store i32 %vecext.1.2.11, ptr addrspace(1) %arrayidx58.1.2.11, align 4, !tbaa !17
  %mul55.3.11 = add nuw nsw i32 %invariant.op1979.11, 27008
  %invariant.op1975.3.11 = or disjoint i32 %invariant.op1974, %mul55.3.11
  %vecext.3.11 = extractelement <16 x i32> %370, i64 11
  %idxprom57.3.11 = zext nneg i32 %invariant.op1975.3.11 to i64
  %arrayidx58.3.11 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.11
  store i32 %vecext.3.11, ptr addrspace(1) %arrayidx58.3.11, align 4, !tbaa !17
  %vecext.1.3.11 = extractelement <16 x i32> %378, i64 11
  %487 = zext nneg i32 %invariant.op1975.3.11 to i64
  %488 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %487
  %arrayidx58.1.3.11 = getelementptr inbounds nuw i8, ptr addrspace(1) %488, i64 256
  store i32 %vecext.1.3.11, ptr addrspace(1) %arrayidx58.1.3.11, align 4, !tbaa !17
  %invariant.op1979.12 = shl nuw nsw i32 %invariant.op1977, 7
  %489 = or disjoint i32 %invariant.op1979.12, 3072
  %invariant.op1975.12 = or disjoint i32 %invariant.op1974, %489
  %vecext.12 = extractelement <16 x i32> %322, i64 12
  %idxprom57.12 = zext nneg i32 %invariant.op1975.12 to i64
  %arrayidx58.12 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.12
  store i32 %vecext.12, ptr addrspace(1) %arrayidx58.12, align 4, !tbaa !17
  %vecext.1.12 = extractelement <16 x i32> %330, i64 12
  %490 = zext nneg i32 %invariant.op1975.12 to i64
  %491 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %490
  %arrayidx58.1.12 = getelementptr inbounds nuw i8, ptr addrspace(1) %491, i64 256
  store i32 %vecext.1.12, ptr addrspace(1) %arrayidx58.1.12, align 4, !tbaa !17
  %mul55.1.12 = add nuw nsw i32 %invariant.op1979.12, 11264
  %invariant.op1975.1.12 = or disjoint i32 %invariant.op1974, %mul55.1.12
  %vecext.11987.12 = extractelement <16 x i32> %338, i64 12
  %idxprom57.11988.12 = zext nneg i32 %invariant.op1975.1.12 to i64
  %arrayidx58.11989.12 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.12
  store i32 %vecext.11987.12, ptr addrspace(1) %arrayidx58.11989.12, align 4, !tbaa !17
  %vecext.1.1.12 = extractelement <16 x i32> %346, i64 12
  %492 = zext nneg i32 %invariant.op1975.1.12 to i64
  %493 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %492
  %arrayidx58.1.1.12 = getelementptr inbounds nuw i8, ptr addrspace(1) %493, i64 256
  store i32 %vecext.1.1.12, ptr addrspace(1) %arrayidx58.1.1.12, align 4, !tbaa !17
  %mul55.2.12 = add nuw nsw i32 %invariant.op1979.12, 19456
  %invariant.op1975.2.12 = or disjoint i32 %invariant.op1974, %mul55.2.12
  %vecext.2.12 = extractelement <16 x i32> %354, i64 12
  %idxprom57.2.12 = zext nneg i32 %invariant.op1975.2.12 to i64
  %arrayidx58.2.12 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.12
  store i32 %vecext.2.12, ptr addrspace(1) %arrayidx58.2.12, align 4, !tbaa !17
  %vecext.1.2.12 = extractelement <16 x i32> %362, i64 12
  %494 = zext nneg i32 %invariant.op1975.2.12 to i64
  %495 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %494
  %arrayidx58.1.2.12 = getelementptr inbounds nuw i8, ptr addrspace(1) %495, i64 256
  store i32 %vecext.1.2.12, ptr addrspace(1) %arrayidx58.1.2.12, align 4, !tbaa !17
  %mul55.3.12 = add nuw nsw i32 %invariant.op1979.12, 27648
  %invariant.op1975.3.12 = or disjoint i32 %invariant.op1974, %mul55.3.12
  %vecext.3.12 = extractelement <16 x i32> %370, i64 12
  %idxprom57.3.12 = zext nneg i32 %invariant.op1975.3.12 to i64
  %arrayidx58.3.12 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.12
  store i32 %vecext.3.12, ptr addrspace(1) %arrayidx58.3.12, align 4, !tbaa !17
  %vecext.1.3.12 = extractelement <16 x i32> %378, i64 12
  %496 = zext nneg i32 %invariant.op1975.3.12 to i64
  %497 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %496
  %arrayidx58.1.3.12 = getelementptr inbounds nuw i8, ptr addrspace(1) %497, i64 256
  store i32 %vecext.1.3.12, ptr addrspace(1) %arrayidx58.1.3.12, align 4, !tbaa !17
  %invariant.op1979.13 = shl nuw nsw i32 %invariant.op1977, 7
  %498 = or disjoint i32 %invariant.op1979.13, 3200
  %invariant.op1975.13 = or disjoint i32 %invariant.op1974, %498
  %vecext.13 = extractelement <16 x i32> %322, i64 13
  %idxprom57.13 = zext nneg i32 %invariant.op1975.13 to i64
  %arrayidx58.13 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.13
  store i32 %vecext.13, ptr addrspace(1) %arrayidx58.13, align 4, !tbaa !17
  %vecext.1.13 = extractelement <16 x i32> %330, i64 13
  %499 = zext nneg i32 %invariant.op1975.13 to i64
  %500 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %499
  %arrayidx58.1.13 = getelementptr inbounds nuw i8, ptr addrspace(1) %500, i64 256
  store i32 %vecext.1.13, ptr addrspace(1) %arrayidx58.1.13, align 4, !tbaa !17
  %mul55.1.13 = add nuw nsw i32 %invariant.op1979.13, 11392
  %invariant.op1975.1.13 = or disjoint i32 %invariant.op1974, %mul55.1.13
  %vecext.11987.13 = extractelement <16 x i32> %338, i64 13
  %idxprom57.11988.13 = zext nneg i32 %invariant.op1975.1.13 to i64
  %arrayidx58.11989.13 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.13
  store i32 %vecext.11987.13, ptr addrspace(1) %arrayidx58.11989.13, align 4, !tbaa !17
  %vecext.1.1.13 = extractelement <16 x i32> %346, i64 13
  %501 = zext nneg i32 %invariant.op1975.1.13 to i64
  %502 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %501
  %arrayidx58.1.1.13 = getelementptr inbounds nuw i8, ptr addrspace(1) %502, i64 256
  store i32 %vecext.1.1.13, ptr addrspace(1) %arrayidx58.1.1.13, align 4, !tbaa !17
  %mul55.2.13 = add nuw nsw i32 %invariant.op1979.13, 19584
  %invariant.op1975.2.13 = or disjoint i32 %invariant.op1974, %mul55.2.13
  %vecext.2.13 = extractelement <16 x i32> %354, i64 13
  %idxprom57.2.13 = zext nneg i32 %invariant.op1975.2.13 to i64
  %arrayidx58.2.13 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.13
  store i32 %vecext.2.13, ptr addrspace(1) %arrayidx58.2.13, align 4, !tbaa !17
  %vecext.1.2.13 = extractelement <16 x i32> %362, i64 13
  %503 = zext nneg i32 %invariant.op1975.2.13 to i64
  %504 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %503
  %arrayidx58.1.2.13 = getelementptr inbounds nuw i8, ptr addrspace(1) %504, i64 256
  store i32 %vecext.1.2.13, ptr addrspace(1) %arrayidx58.1.2.13, align 4, !tbaa !17
  %mul55.3.13 = add nuw nsw i32 %invariant.op1979.13, 27776
  %invariant.op1975.3.13 = or disjoint i32 %invariant.op1974, %mul55.3.13
  %vecext.3.13 = extractelement <16 x i32> %370, i64 13
  %idxprom57.3.13 = zext nneg i32 %invariant.op1975.3.13 to i64
  %arrayidx58.3.13 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.13
  store i32 %vecext.3.13, ptr addrspace(1) %arrayidx58.3.13, align 4, !tbaa !17
  %vecext.1.3.13 = extractelement <16 x i32> %378, i64 13
  %505 = zext nneg i32 %invariant.op1975.3.13 to i64
  %506 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %505
  %arrayidx58.1.3.13 = getelementptr inbounds nuw i8, ptr addrspace(1) %506, i64 256
  store i32 %vecext.1.3.13, ptr addrspace(1) %arrayidx58.1.3.13, align 4, !tbaa !17
  %invariant.op1979.14 = shl nuw nsw i32 %invariant.op1977, 7
  %507 = or disjoint i32 %invariant.op1979.14, 3328
  %invariant.op1975.14 = or disjoint i32 %invariant.op1974, %507
  %vecext.14 = extractelement <16 x i32> %322, i64 14
  %idxprom57.14 = zext nneg i32 %invariant.op1975.14 to i64
  %arrayidx58.14 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.14
  store i32 %vecext.14, ptr addrspace(1) %arrayidx58.14, align 4, !tbaa !17
  %vecext.1.14 = extractelement <16 x i32> %330, i64 14
  %508 = zext nneg i32 %invariant.op1975.14 to i64
  %509 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %508
  %arrayidx58.1.14 = getelementptr inbounds nuw i8, ptr addrspace(1) %509, i64 256
  store i32 %vecext.1.14, ptr addrspace(1) %arrayidx58.1.14, align 4, !tbaa !17
  %mul55.1.14 = add nuw nsw i32 %invariant.op1979.14, 11520
  %invariant.op1975.1.14 = or disjoint i32 %invariant.op1974, %mul55.1.14
  %vecext.11987.14 = extractelement <16 x i32> %338, i64 14
  %idxprom57.11988.14 = zext nneg i32 %invariant.op1975.1.14 to i64
  %arrayidx58.11989.14 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.14
  store i32 %vecext.11987.14, ptr addrspace(1) %arrayidx58.11989.14, align 4, !tbaa !17
  %vecext.1.1.14 = extractelement <16 x i32> %346, i64 14
  %510 = zext nneg i32 %invariant.op1975.1.14 to i64
  %511 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %510
  %arrayidx58.1.1.14 = getelementptr inbounds nuw i8, ptr addrspace(1) %511, i64 256
  store i32 %vecext.1.1.14, ptr addrspace(1) %arrayidx58.1.1.14, align 4, !tbaa !17
  %mul55.2.14 = add nuw nsw i32 %invariant.op1979.14, 19712
  %invariant.op1975.2.14 = or disjoint i32 %invariant.op1974, %mul55.2.14
  %vecext.2.14 = extractelement <16 x i32> %354, i64 14
  %idxprom57.2.14 = zext nneg i32 %invariant.op1975.2.14 to i64
  %arrayidx58.2.14 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.14
  store i32 %vecext.2.14, ptr addrspace(1) %arrayidx58.2.14, align 4, !tbaa !17
  %vecext.1.2.14 = extractelement <16 x i32> %362, i64 14
  %512 = zext nneg i32 %invariant.op1975.2.14 to i64
  %513 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %512
  %arrayidx58.1.2.14 = getelementptr inbounds nuw i8, ptr addrspace(1) %513, i64 256
  store i32 %vecext.1.2.14, ptr addrspace(1) %arrayidx58.1.2.14, align 4, !tbaa !17
  %mul55.3.14 = add nuw nsw i32 %invariant.op1979.14, 27904
  %invariant.op1975.3.14 = or disjoint i32 %invariant.op1974, %mul55.3.14
  %vecext.3.14 = extractelement <16 x i32> %370, i64 14
  %idxprom57.3.14 = zext nneg i32 %invariant.op1975.3.14 to i64
  %arrayidx58.3.14 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.14
  store i32 %vecext.3.14, ptr addrspace(1) %arrayidx58.3.14, align 4, !tbaa !17
  %vecext.1.3.14 = extractelement <16 x i32> %378, i64 14
  %514 = zext nneg i32 %invariant.op1975.3.14 to i64
  %515 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %514
  %arrayidx58.1.3.14 = getelementptr inbounds nuw i8, ptr addrspace(1) %515, i64 256
  store i32 %vecext.1.3.14, ptr addrspace(1) %arrayidx58.1.3.14, align 4, !tbaa !17
  %invariant.op1979.15 = shl nuw nsw i32 %invariant.op1977, 7
  %516 = or disjoint i32 %invariant.op1979.15, 3456
  %invariant.op1975.15 = or disjoint i32 %invariant.op1974, %516
  %vecext.15 = extractelement <16 x i32> %322, i64 15
  %idxprom57.15 = zext nneg i32 %invariant.op1975.15 to i64
  %arrayidx58.15 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.15
  store i32 %vecext.15, ptr addrspace(1) %arrayidx58.15, align 4, !tbaa !17
  %vecext.1.15 = extractelement <16 x i32> %330, i64 15
  %517 = zext nneg i32 %invariant.op1975.15 to i64
  %518 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %517
  %arrayidx58.1.15 = getelementptr inbounds nuw i8, ptr addrspace(1) %518, i64 256
  store i32 %vecext.1.15, ptr addrspace(1) %arrayidx58.1.15, align 4, !tbaa !17
  %mul55.1.15 = add nuw nsw i32 %invariant.op1979.15, 11648
  %invariant.op1975.1.15 = or disjoint i32 %invariant.op1974, %mul55.1.15
  %vecext.11987.15 = extractelement <16 x i32> %338, i64 15
  %idxprom57.11988.15 = zext nneg i32 %invariant.op1975.1.15 to i64
  %arrayidx58.11989.15 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.11988.15
  store i32 %vecext.11987.15, ptr addrspace(1) %arrayidx58.11989.15, align 4, !tbaa !17
  %vecext.1.1.15 = extractelement <16 x i32> %346, i64 15
  %519 = zext nneg i32 %invariant.op1975.1.15 to i64
  %520 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %519
  %arrayidx58.1.1.15 = getelementptr inbounds nuw i8, ptr addrspace(1) %520, i64 256
  store i32 %vecext.1.1.15, ptr addrspace(1) %arrayidx58.1.1.15, align 4, !tbaa !17
  %mul55.2.15 = add nuw nsw i32 %invariant.op1979.15, 19840
  %invariant.op1975.2.15 = or disjoint i32 %invariant.op1974, %mul55.2.15
  %vecext.2.15 = extractelement <16 x i32> %354, i64 15
  %idxprom57.2.15 = zext nneg i32 %invariant.op1975.2.15 to i64
  %arrayidx58.2.15 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.2.15
  store i32 %vecext.2.15, ptr addrspace(1) %arrayidx58.2.15, align 4, !tbaa !17
  %vecext.1.2.15 = extractelement <16 x i32> %362, i64 15
  %521 = zext nneg i32 %invariant.op1975.2.15 to i64
  %522 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %521
  %arrayidx58.1.2.15 = getelementptr inbounds nuw i8, ptr addrspace(1) %522, i64 256
  store i32 %vecext.1.2.15, ptr addrspace(1) %arrayidx58.1.2.15, align 4, !tbaa !17
  %mul55.3.15 = add nuw nsw i32 %invariant.op1979.15, 28032
  %invariant.op1975.3.15 = or disjoint i32 %invariant.op1974, %mul55.3.15
  %vecext.3.15 = extractelement <16 x i32> %370, i64 15
  %idxprom57.3.15 = zext nneg i32 %invariant.op1975.3.15 to i64
  %arrayidx58.3.15 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %idxprom57.3.15
  store i32 %vecext.3.15, ptr addrspace(1) %arrayidx58.3.15, align 4, !tbaa !17
  %vecext.1.3.15 = extractelement <16 x i32> %378, i64 15
  %523 = zext nneg i32 %invariant.op1975.3.15 to i64
  %524 = getelementptr inbounds nuw [4 x i8], ptr addrspace(1) %add.ptr17, i64 %523
  %arrayidx58.1.3.15 = getelementptr inbounds nuw i8, ptr addrspace(1) %524, i64 256
  store i32 %vecext.1.3.15, ptr addrspace(1) %arrayidx58.1.3.15, align 4, !tbaa !17
  br label %return

return:                                           ; preds = %entry, %do.end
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

attributes #0 = { convergent mustprogress norecurse nounwind uwtable "amdgpu-agpr-alloc"="0" "amdgpu-flat-work-group-size"="1,256" "amdgpu-no-cluster-id-x" "amdgpu-no-cluster-id-y" "amdgpu-no-cluster-id-z" "amdgpu-no-completion-action" "amdgpu-no-default-queue" "amdgpu-no-dispatch-id" "amdgpu-no-dispatch-ptr" "amdgpu-no-flat-scratch-init" "amdgpu-no-heap-ptr" "amdgpu-no-hostcall-ptr" "amdgpu-no-implicitarg-ptr" "amdgpu-no-lds-kernel-id" "amdgpu-no-multigrid-sync-arg" "amdgpu-no-queue-ptr" "amdgpu-no-workgroup-id-x" "amdgpu-no-workgroup-id-y" "amdgpu-no-workgroup-id-z" "amdgpu-no-workitem-id-x" "amdgpu-no-workitem-id-y" "amdgpu-no-workitem-id-z" "amdgpu-no-wwm" "amdgpu-waves-per-eu"="2,2" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="gfx90a" "uniform-work-group-size" }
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
!5 = !{!"clang version 24.0.0git (git@github-llvm-mi210:Vasili-Sk/llvm-mi210.git f17fb8e1d6d8f975fc14a71276f25b8f584e64eb)"}
!6 = !{!"AMD clang version 22.0.0git (https://github.com/RadeonOpenCompute/llvm-project roc-7.2.1 26084 f58b06dce1f9c15707c5f808fd002e18c2accf7e)"}
!7 = !{!8, !9, i64 0}
!8 = !{!"__libc_errno", !9, i64 0}
!9 = !{!"int", !10, i64 0}
!10 = !{!"omnipotent char", !11, i64 0}
!11 = !{!"Simple C++ TBAA"}
!12 = !{i32 2, i32 0}
!13 = !{!10, !10, i64 0}
!14 = distinct !{!14, !15, !16}
!15 = !{!"llvm.loop.mustprogress"}
!16 = !{!"llvm.loop.unroll.disable"}
!17 = !{!9, !9, i64 0}
