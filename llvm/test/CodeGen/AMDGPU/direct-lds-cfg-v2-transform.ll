; RUN: %python %S/direct-lds-cfg-v2-transform.py %S/Inputs/direct-lds-cfg-v2-fixture.ll %t opt llc
;
; All 24 calls are created only after the immutable early plan and resource
; decision pass. The override enables only unknown cost, never safety failures.
; Generic known-zero/negative-cost override tests live in the profitability unit.
