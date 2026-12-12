# simple-escrow

A small Solidity escrow for fixed-value deals where neither side should move first. The payer deposits once; release needs both confirmations. If the deadline passes first, the payer can reclaim the deposit.

## Behaviour

- `deposit()` accepts exactly the configured amount from the payer before the deadline.
- `confirm()` records payer or payee confirmation; the second confirmation releases funds to the payee.
- `refund()` returns the deposit to the payer after the deadline.
- The payee can also trigger `refund()` after the deadline; funds still return to the payer.
- `adminRefund()` is a duplicate safety path for the deployer after the deadline.
- Direct ETH transfers are rejected; funding must go through `deposit()`.
- Status moves from Created to Funded, then Released or Refunded.
- Confirmations after the deadline are rejected, even if both parties are ready.
- The contract keeps no extra balance; transfers use the fixed escrow amount.

## Usage

Deploy with payer, payee, amount, and deadline:

```solidity
SimpleEscrow escrow = new SimpleEscrow(payable(alice), payable(bob), 1 ether, block.timestamp + 7 days);
```

Then:

```text
payer:  escrow.deposit{value: 1 ether}()
payee:  escrow.confirm()
payer:  escrow.confirm()   // releases to payee
```

After the deadline:

```text
payer:  escrow.refund()
```

Views: `summary()`, `partyState(address)`, `confirmationCount()`, `canRefund()`, `statusLabel()`.

## Caveats

- The amount and deadline are immutable after deployment.
- The admin cannot release funds early or redirect them.
- A failed native transfer reverts the state change.
- This is a single-deal contract, not a factory or dispute system.

## Checks

Run the compile check with a local solc 0.8.20+ installation:

```bash
bash scripts/compile.sh
```
