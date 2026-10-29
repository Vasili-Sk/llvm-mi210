; RUN: %python %S/direct-lds-cfg-v2-publication.py %S/Inputs/direct-lds-cfg-v2-fixture.ll %t opt llc
;
; Run the normal pipeline, with ABI argument lowering enabled. The experimental
; proof must run before that lowering. It must not run the late narrow transform
; early, change IR, or reuse a proof on already lowered pointers.
