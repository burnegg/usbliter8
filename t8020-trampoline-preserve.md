# T8020 trampoline-preserve mode

## Goal state

Observed fact: T8020 raw boot uses the ROM handoff at `0x100001C8C` and the
ROM trampoline copied from `0x100007640` to `0x19C018000`.

Goal: with an opt-in usbliter8 stage1 mode, keep the ROM trampoline handoff
shape while preventing the copied trampoline from clearing the SRAM ranges and
disabling later ROM reads before 26.5 iBSS starts at `0x19C040000`.

## Static evidence

Observed fact: the T8020 ROM trampoline literal pool contains:

- `0x19C024000..0x19C030000` at offsets `+0x450/+0x458`;
- `0x19C01C000..0x19C020000` at offsets `+0x460/+0x468`;
- `0x19C000000..0x19C008000` at offsets `+0x470/+0x478`;
- `0x19C008000..0x19C018000` at offsets `+0x440/+0x448`.

Observed fact: the corresponding destructive instruction blocks are:

- `+0x00c..+0x038`: two early `dc zva` clear loops;
- `+0x060..+0x084`: `0x23D2D0010` bit0 write, readback, and branch to spin
  on failed verify;
- `+0x244..+0x280`: two late `stp xzr, xzr` clear loops.

Inference: replacing the first instruction of each block with a branch to the
next non-destructive handoff block skips only the destructive producer decisions
while keeping the trampoline's MMU/cache/TLB and register-sanitization handoff.

## Patch contract

Candidate fix: when `T8020_TRAMPOLINE_PRESERVE=1`, T8020 stage1 copies the
original ROM trampoline and then patches the copy at `0x19C018000`:

- `+0x00c = b +0x03c`;
- `+0x060 = b +0x088`;
- `+0x244 = b +0x284`.

Success criterion: at iBSS entry `0x19C040000`, SecureROM code including
`0x10000E274` is still readable/callable.  Failure with ROM preserved should be
treated as an iBSS wrapper ABI/context issue, not as this trampoline edge.
