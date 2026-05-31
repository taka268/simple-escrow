// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title SimpleEscrow
/// @notice Holds a fixed amount until both parties confirm or the deadline passes.
/// @dev Self-contained: no imports, no external calls except value transfers.
contract SimpleEscrow {
    enum Status {
        Created,
        Funded,
        Released,
        Refunded
    }

    address payable public immutable payer;
    address payable public immutable payee;
    address public immutable admin;
    uint256 public immutable amount;
    uint256 public immutable deadline;

    bool public payerConfirmed;
    bool public payeeConfirmed;
    Status public status;

    event Deposited(address indexed payer, uint256 amount);
    event Confirmed(address indexed party, uint8 confirmationCount);
    event Released(address indexed payee, uint256 amount);
    event Refunded(address indexed payer, uint256 amount);

    error ZeroAddress();
    error SameParty();
    error ZeroAmount();
    error DeadlineNotFuture();
    error NotPayer();
    error NotParty();
    error NotAdmin();
    error AlreadyConfirmed();
    error InvalidStatus();
    error DeadlinePassed();
    error DeadlineNotPassed();
    error WrongDeposit();
    error TransferFailed();
    error DirectDeposit();

    modifier onlyPayer() {
        if (msg.sender != payer) revert NotPayer();
        _;
    }

    modifier onlyParty() {
        if (msg.sender != payer && msg.sender != payee) revert NotParty();
        _;
    }

    modifier inStatus(Status expected) {
        if (status != expected) revert InvalidStatus();
        _;
    }

    constructor(
        address payable payer_,
        address payable payee_,
        uint256 amount_,
        uint256 deadline_
    ) {
        if (payer_ == address(0) || payee_ == address(0)) revert ZeroAddress();
        if (payer_ == payee_) revert SameParty();
        if (amount_ == 0) revert ZeroAmount();
        if (deadline_ <= block.timestamp) revert DeadlineNotFuture();

        payer = payer_;
        payee = payee_;
        admin = msg.sender;
        amount = amount_;
        deadline = deadline_;
    }

    /// @notice Deposit exactly the configured amount before the deadline.
    function deposit() external payable onlyPayer inStatus(Status.Created) {
        if (block.timestamp > deadline) revert DeadlinePassed();
        if (msg.value != amount) revert WrongDeposit();

        status = Status.Funded;
        emit Deposited(msg.sender, msg.value);
    }

    /// @notice Confirm release. Both confirmations release funds to the payee.
    function confirm() external onlyParty inStatus(Status.Funded) {
        if (block.timestamp > deadline) revert DeadlinePassed();

        if (msg.sender == payer) {
            if (payerConfirmed) revert AlreadyConfirmed();
            payerConfirmed = true;
        } else {
            if (payeeConfirmed) revert AlreadyConfirmed();
            payeeConfirmed = true;
        }

        emit Confirmed(msg.sender, confirmationCount());
        if (payerConfirmed && payeeConfirmed) {
            _release();
        }
    }

    /// @notice Return funds to the payer after the deadline.
    function refund() external onlyParty inStatus(Status.Funded) {
        if (block.timestamp <= deadline) revert DeadlineNotPassed();
        _refund();
    }

    /// @notice Admin safety path mirrors refund() after the deadline.
    function adminRefund() external inStatus(Status.Funded) {
        if (msg.sender != admin) revert NotAdmin();
        if (block.timestamp <= deadline) revert DeadlineNotPassed();
        _refund();
    }

    /// @notice Number of parties that have confirmed release.
    function confirmationCount() public view returns (uint8) {
        return (payerConfirmed ? 1 : 0) + (payeeConfirmed ? 1 : 0);
    }

    /// @notice True when the deadline has passed.
    function isExpired() public view returns (bool) {
        return block.timestamp > deadline;
    }

    /// @notice True when refund() can succeed.
    function canRefund() public view returns (bool) {
        return status == Status.Funded && block.timestamp > deadline;
    }

    /// @notice Compact state snapshot for off-chain clients.
    function summary()
        external
        view
        returns (
            Status currentStatus,
            uint256 escrowAmount,
            uint256 currentBalance,
            uint256 deadlineAt,
            uint8 confirmations,
            bool payerDone,
            bool payeeDone
        )
    {
        return (
            status,
            amount,
            address(this).balance,
            deadline,
            confirmationCount(),
            payerConfirmed,
            payeeConfirmed
        );
    }

    /// @notice Party-specific view helper.
    function partyState(address party)
        external
        view
        returns (
            bool isPayer,
            bool isPayee,
            bool confirmed,
            bool canConfirm
        )
    {
        isPayer = party == payer;
        isPayee = party == payee;
        confirmed = isPayer ? payerConfirmed : (isPayee ? payeeConfirmed : false);
        canConfirm =
            status == Status.Funded &&
            block.timestamp <= deadline &&
            (isPayer || isPayee) &&
            !confirmed;
    }

    /// @notice Human-readable status label for dashboards.
    function statusLabel() external view returns (string memory) {
        if (status == Status.Created) return "created";
        if (status == Status.Funded) return "funded";
        if (status == Status.Released) return "released";
        return "refunded";
    }

    function _release() private {
        status = Status.Released;
        (bool ok, ) = payee.call{value: amount}("");
        if (!ok) revert TransferFailed();
        emit Released(payee, amount);
    }

    function _refund() private {
        status = Status.Refunded;
        (bool ok, ) = payer.call{value: amount}("");
        if (!ok) revert TransferFailed();
        emit Refunded(payer, amount);
    }

    receive() external payable {
        revert DirectDeposit();
    }
}
