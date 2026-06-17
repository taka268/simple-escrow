# Gas and storage notes

The contract avoids dynamic storage and external dependencies. All constructor values except the confirmation flags and status are immutable.

## Storage layout

| Slot | Contents | Notes |
| --- | --- | --- |
| 0 | `payerConfirmed`, `payeeConfirmed`, `status` | Packed into one 256-bit slot |
| code | `payer`, `payee`, `admin`, `amount`, `deadline` | Immutable values embedded in bytecode |

There are no arrays, mappings, or strings in storage.

## Write paths

- `deposit()` writes `status` once and emits `Deposited`.
- First `confirm()` writes one boolean and emits `Confirmed`.
- Second `confirm()` writes one boolean, writes `status`, transfers ETH, and emits both `Confirmed` and `Released`.
- `refund()` and `adminRefund()` write `status`, transfer ETH, and emit `Refunded`.

## Practical notes

- Exact gas depends on compiler settings and whether the recipient is a contract.
- Native transfers forward all remaining gas by default in this contract.
- Keeping the amount fixed avoids balance accounting and reduces storage writes.
- A failed transfer reverts the entire transaction, including the status update.
