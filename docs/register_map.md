# APB-SPI Register Map & Protocol Summary
*Spec Reference: Motorola SPI Block Guide V03.06 (S12SPIV3/D)*

## 1. Register Memory Map (8-Bit Registers)

| Register | Name | Offset | Width | Access | Reset Value | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **SPICR1** | SPI Control Register 1 | `0x00` | 8-bit | RW | `0x04` (`8'b0000_0100`) | `CPHA` defaults to `1` on reset |
| **SPICR2** | SPI Control Register 2 | `0x01` | 8-bit | RW* | `0x00` (`8'b0000_0000`) | Reserved bits [7:5], [2] read 0, writes ignored |
| **SPIBR** | SPI Baud Rate Register | `0x02` | 8-bit | RW* | `0x00` (`8'b0000_0000`) | Reserved bits [7], [3] read 0, writes ignored |
| **SPISR** | SPI Status Register | `0x03` | 8-bit | RO | `0x20` (`8'b0010_0000`) | `SPTEF` defaults to `1` on reset; writes ignored |
| *Reserved* | — | `0x04` | 8-bit | RO | `0x00` | Reads 0, writes ignored |
| **SPIDR** | SPI Data Register | `0x05` | 8-bit | RW | `0x00` (`8'b0000_0000`) | Shared address: TX buffer on write, RX buffer on read |
| *Reserved* | — | `0x06`–`0x07` | 8-bit | RO | `0x00` | Reads 0, writes ignored |

---

## 2. Bit-Field Definitions

### SPICR1 (`0x00`, Reset = `0x04`)
| Bit | Field | Access | Reset | Description |
| :--- | :--- | :--- | :--- | :--- |
| `[7]` | `SPIE` | RW | `0` | SPI Interrupt Enable (enables IRQ when `SPIF` or `MODF` is set) |
| `[6]` | `SPE` | RW | `0` | SPI System Enable (`1` = enabled, `0` = disabled/idle & resets `SPISR`) |
| `[5]` | `SPTIE` | RW | `0` | SPI Transmit Interrupt Enable (enables IRQ when `SPTEF` is set) |
| `[4]` | `MSTR` | RW | `0` | Master/Slave Select (`1` = Master, `0` = Slave) |
| `[3]` | `CPOL` | RW | `0` | Clock Polarity (`0` = SCK idle low, `1` = SCK idle high) |
| `[2]` | `CPHA` | RW | `1` | Clock Phase (`0` = sample on odd edges, `1` = sample on even edges) |
| `[1]` | `SSOE` | RW | `0` | Slave Select Output Enable (used with `MODFEN` in Master mode) |
| `[0]` | `LSBFE` | RW | `0` | LSB-First Enable (`0` = MSB first, `1` = LSB first) |

### SPICR2 (`0x01`, Reset = `0x00`)
| Bit | Field | Access | Reset | Description |
| :--- | :--- | :--- | :--- | :--- |
| `[7:5]` | `Reserved` | RO | `3'b000` | Always reads `0`; writes ignored |
| `[4]` | `MODFEN` | RW | `0` | Mode Fault Enable (`1` = SS pin enabled for output or MODF) |
| `[3]` | `BIDIROE` | RW | `0` | Output Enable in Bidirectional mode (`SPC0 = 1`) |
| `[2]` | `Reserved` | RO | `0` | Always reads `0`; writes ignored |
| `[1]` | `SPISWAI` | RW | `0` | SPI Stop in Wait Mode (`1` = stop SCK in wait mode) |
| `[0]` | `SPC0` | RW | `0` | Serial Pin Control 0 (`0` = normal, `1` = bidirectional MOMI/SISO) |

### SPIBR (`0x02`, Reset = `0x00`)
| Bit | Field | Access | Reset | Description |
| :--- | :--- | :--- | :--- | :--- |
| `[7]` | `Reserved` | RO | `0` | Always reads `0`; writes ignored |
| `[6:4]` | `SPPR[2:0]` | RW | `3'b000` | Baud Rate Preselection (`SPPR + 1`) |
| `[3]` | `Reserved` | RO | `0` | Always reads `0`; writes ignored |
| `[2:0]` | `SPR[2:0]` | RW | `3'b000` | Baud Rate Selection (`2^(SPR + 1)`) |

- **Baud Rate Formula:** `BaudRateDivisor = (SPPR + 1) * 2^(SPR + 1)` → `Baud Rate = BusClock / BaudRateDivisor` (Reset default divisor = `2`; note: `DIV2` not supported in slave mode).

### SPISR (`0x03`, Reset = `0x20`)
| Bit | Field | Access | Reset | Description |
| :--- | :--- | :--- | :--- | :--- |
| `[7]` | `SPIF` | RO | `0` | Receive Complete Flag — cleared by reading `SPISR` (with `SPIF=1`) then reading `SPIDR` |
| `[6]` | `Reserved` | RO | `0` | Always reads `0` |
| `[5]` | `SPTEF` | RO | `1` | Transmit Empty Flag — cleared by reading `SPISR` (with `SPTEF=1`) then writing `SPIDR` |
| `[4]` | `MODF` | RO | `0` | Mode Fault Flag — cleared by reading `SPISR` (with `MODF=1`) then writing `SPICR1` |
| `[3:0]` | `Reserved` | RO | `4'b0000` | Always reads `0` |

### SPIDR (`0x05`, Reset = `0x00`)
| Bit | Field | Access | Reset | Description |
| :--- | :--- | :--- | :--- | :--- |
| `[7:0]` | `DATA[7:0]` | RW | `0x00` | Double-buffered 8-bit TX/RX data register |

---

## 3. Critical Protocol Rules for Verification
- **Non-zero Reset Values:** `SPICR1 = 0x04` (`CPHA=1`) and `SPISR = 0x20` (`SPTEF=1`)
- **Mandatory TX Sequence:** Writing `SPIDR` *without* first reading `SPISR` while `SPTEF == 1` is **ignored** by the spec.
- **All 4 SPI Modes Supported:** `CPOL` (`SPICR1[3]`) × `CPHA` (`SPICR1[2]`) + `LSBFE` (`SPICR1[0]`) for MSB/LSB ordering.
- **Config Change Abort:** Changing `CPOL`, `CPHA`, `SSOE`, `LSBFE`, `MODFEN`, `SPC0`, `SPPR`, or `SPR` mid-transfer in Master mode aborts the transfer and forces Idle.
- **Operating Modes:** Run, Wait (`SPISWAI`), and Stop low-power modes + Mode Fault (`MODF`) detection.
