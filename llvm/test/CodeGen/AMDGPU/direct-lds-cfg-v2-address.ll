; RUN: %python %S/direct-lds-cfg-v2-address.py %S/Inputs/direct-lds-cfg-v2-fixture.ll %t opt llc
;
; The generator retains the full queue, stores, and consumers. It replaces only
; producer addresses. Both codegen pass managers must preserve object bytes.
; The standalone pass must preserve normalized IR, including on rejection.
