# Test Plans

## Branch Comparator (rtl/common/branch_cmp.sv)

| a | b | eq | lt | ltu | Why this case |
|---|---|---|---|---|---|
| 0x00000002 | 0x00000002 | 1 | 0 | 0 | equal, positive |
| 0x00000002 | 0x00000003 | 0 | 1 | 1 | a < b, both positive |
| 0x00000003 | 0x00000002 | 0 | 0 | 0 | a > b, both positive |
| 0x00000002 | 0xFFFFFFFE | 0 | 0 | 1 | 2 vs -2: signs differ |
| 0x00000001 | 0xFFFFFFFF | 0 | 0 | 1 | 1 vs -1: signs differ |
| 0xFFFFFFFF | 0xFFFFFFFF | 1 | 0 | 0 | equal, negative |
| 0xFFFFFFFF | 0x00000000 | 0 | 1 | 0 | -1 vs 0 |
| 0x7FFFFFFF | 0x80000000 | 0 | 0 | 1 | largest positive vs most negative |
| 0x80000000 | 0x7FFFFFFF | 0 | 1 | 0 | same, reversed |
| 0x00000000 | 0x00000000 | 1 | 0 | 0 | both zero |
