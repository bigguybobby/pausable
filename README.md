# ⏸️ Pausable — Emergency Stop Pattern with Granular Control

> Global pause + per-function pause. Guardian can pause, only owner can unpause.

## Contracts

- **Pausable** — base with global + selector-level pausing, guardian role
- **PausableVault** — demo vault with deposit/withdraw/emergencyWithdraw

## Features

- Global pause/unpause
- Per-function selector pausing
- Guardian role (can pause, cannot unpause)
- Emergency withdraw bypasses pause
- Ownership transfer

## Stats

- ✅ **28/28 tests**, 100% line coverage, 92% branch
- ✅ Slither clean

## License

MIT
