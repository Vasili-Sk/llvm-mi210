; RUN: %python %S/direct-lds-cfg-v2-actual-b1.py %S/Inputs/direct-lds-cfg-v2-actual-b1.ll %t llc opt
;
; The fixture preserves the actual current-point raw source module and CUID.
; No image produced by this test is loaded. Runtime uses the maintained build.
