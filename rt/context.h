#ifndef RT_CONTEXT_H
#define RT_CONTEXT_H

/* x0 through x30 occupy offsets 0 through 240. Keep SP 16-byte aligned. */
#define RT_FRAME_LR 240
#define RT_FRAME_PC 248
#define RT_FRAME_PSTATE 256
#define RT_FRAME_BYTES 272
#define RT_SPSR_EL2H 0x349

#endif
