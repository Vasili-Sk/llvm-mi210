; RUN: %python %S/direct-lds-cfg-v2-resource-cost.py %S/Inputs/direct-lds-cfg-v2-fixture.ll %t opt llc
;
; This is the conservative V02b checkpoint. The real complete plan has an
; enforced allocation target, but lacks certified machine-cost upper bounds.
; Automatic eligibility must remain false. Generic profitable cost facts are
; tested only in DirectLDSProfitabilityTest, not invented as IR assumptions.
