; RUN: %python %S/direct-lds-cfg-v2-b128.py %S/Inputs/direct-lds-cfg-v2-b128-fixture.ll %t opt llc
;
; Real CK XOR geometry. Reconstruct complete K-fragment pairs with four useful
; b128 transports, never an isolated scalar or convenient direct-layout source.
