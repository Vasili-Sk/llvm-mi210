; RUN: %python %S/direct-lds-cfg-v2-b128-loop.py %S/Inputs/direct-lds-cfg-v2-b128-loop.ll %t llc opt
;
; Ordinary-source CK Interwave-v2 Full-tail loop. One body consumes two K64
; stages. The full drain consumes two more. Keep the backedge in both images.
