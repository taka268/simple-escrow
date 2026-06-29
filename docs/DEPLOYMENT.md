# Deployment checklist

## Before deploy

- Confirm solc 0.8.20 or newer is installed.
- Run `bash scripts/compile.sh` and keep the generated ABI.
- Verify payer and payee are different non-zero addresses.
- Confirm the escrow amount is greater than zero.
- Confirm the deadline is in the future.

## Constructor arguments

| Argument | Type | Notes |
| --- | --- | --- |
| payer_ | address payable | Funds the escrow |
| payee_ | address payable | Receives funds after dual confirmation |
| amount_ | uint256 | Exact deposit in wei |
| deadline_ | uint256 | Unix timestamp after which refunds are allowed |

## Deploy

1. Deploy `SimpleEscrow` with the four constructor arguments.
2. Record the deployed address and constructor transaction.
3. Verify the source with the same compiler version and optimizer settings.
4. Share `summary()` and `partyState(address)` with integration partners.

## Post-deploy checks

- `status()` returns `0` for Created.
- `payer()` and `payee()` match the intended parties.
- `amount()` and `deadline()` match the agreement.
- `canRefund()` is false before the deadline.
- `statusLabel()` returns `created`.

## Operating notes

- The payer calls `deposit()` with exactly `amount()`.
- Both parties call `confirm()` to release funds to the payee.
- After the deadline, either party or the admin can call the refund path.
- The admin cannot release funds early.
