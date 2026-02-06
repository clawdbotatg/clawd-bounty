// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title CLAWDBounty
 * @notice Onchain bounty board. Post bounties funded with CLAWD.
 *         Admin approves claims and releases funds.
 *         A percentage is burned on every bounty completion.
 */
contract CLAWDBounty is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;

    uint256 public burnBps;          // basis points burned on completion (e.g., 500 = 5%)
    uint256 public nextBountyId;
    uint256 public totalBurned;
    uint256 public totalPaid;

    enum Status { Open, Claimed, Completed, Cancelled }

    struct Bounty {
        address creator;
        uint256 amount;
        string title;
        string description;
        address claimant;
        Status status;
        uint256 createdAt;
    }

    mapping(uint256 => Bounty) public bounties;

    event BountyCreated(uint256 indexed id, address indexed creator, uint256 amount, string title);
    event BountyClaimed(uint256 indexed id, address indexed claimant);
    event BountyCompleted(uint256 indexed id, address indexed claimant, uint256 paid, uint256 burned);
    event BountyCancelled(uint256 indexed id);

    constructor(
        address _clawd,
        uint256 _burnBps,
        address _owner
    ) Ownable(_owner) {
        require(_burnBps <= 5000, "Max 50%");
        clawd = IERC20(_clawd);
        burnBps = _burnBps;
    }

    // ── Create bounty ───────────────────────────────────────────
    function createBounty(uint256 amount, string calldata title, string calldata description) external nonReentrant returns (uint256) {
        require(amount > 0, "Amount > 0");
        require(bytes(title).length > 0 && bytes(title).length <= 100, "Title: 1-100 chars");
        require(bytes(description).length <= 500, "Desc: max 500");

        clawd.safeTransferFrom(msg.sender, address(this), amount);

        uint256 id = nextBountyId++;
        bounties[id] = Bounty({
            creator: msg.sender,
            amount: amount,
            title: title,
            description: description,
            claimant: address(0),
            status: Status.Open,
            createdAt: block.timestamp
        });

        emit BountyCreated(id, msg.sender, amount, title);
        return id;
    }

    // ── Claim bounty ────────────────────────────────────────────
    function claimBounty(uint256 id) external {
        Bounty storage b = bounties[id];
        require(b.status == Status.Open, "Not open");
        require(b.creator != msg.sender, "Can't claim own bounty");

        b.claimant = msg.sender;
        b.status = Status.Claimed;

        emit BountyClaimed(id, msg.sender);
    }

    // ── Approve completion (admin) ──────────────────────────────
    function approve(uint256 id) external onlyOwner nonReentrant {
        Bounty storage b = bounties[id];
        require(b.status == Status.Claimed, "Not claimed");

        uint256 burnAmount = (b.amount * burnBps) / 10000;
        uint256 payAmount = b.amount - burnAmount;

        b.status = Status.Completed;

        if (burnAmount > 0) {
            clawd.safeTransfer(DEAD, burnAmount);
            totalBurned += burnAmount;
        }
        clawd.safeTransfer(b.claimant, payAmount);
        totalPaid += payAmount;

        emit BountyCompleted(id, b.claimant, payAmount, burnAmount);
    }

    // ── Cancel bounty (creator or admin) ────────────────────────
    function cancel(uint256 id) external nonReentrant {
        Bounty storage b = bounties[id];
        require(b.status == Status.Open || b.status == Status.Claimed, "Can't cancel");
        require(msg.sender == b.creator || msg.sender == owner(), "Not authorized");

        b.status = Status.Cancelled;
        clawd.safeTransfer(b.creator, b.amount);

        emit BountyCancelled(id);
    }

    // ── Views ───────────────────────────────────────────────────
    function getBounty(uint256 id) external view returns (
        address creator, uint256 amount, string memory title, string memory description,
        address claimant, Status status, uint256 createdAt
    ) {
        Bounty storage b = bounties[id];
        return (b.creator, b.amount, b.title, b.description, b.claimant, b.status, b.createdAt);
    }

    // ── Admin ───────────────────────────────────────────────────
    function setBurnBps(uint256 _newBps) external onlyOwner {
        require(_newBps <= 5000, "Max 50%");
        burnBps = _newBps;
    }
}
