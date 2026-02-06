// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../contracts/CLAWDBounty.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD", "CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDBountyTest is Test {
    CLAWDBounty public bounty;
    MockCLAWD public clawd;
    address public owner = address(0xBEEF);
    address public alice = address(0xA11CE);
    address public bob = address(0xB0B);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant REWARD = 100_000 * 1e18;

    function setUp() public {
        clawd = new MockCLAWD();
        bounty = new CLAWDBounty(address(clawd), 500, owner);
        clawd.transfer(alice, 10e24);
        clawd.transfer(bob, 10e24);
        vm.prank(alice); clawd.approve(address(bounty), type(uint256).max);
        vm.prank(bob); clawd.approve(address(bounty), type(uint256).max);
    }

    function test_CreateBounty() public {
        vm.prank(alice);
        uint256 id = bounty.createBounty(REWARD, "Fix bug", "Fix the login bug");
        assertEq(id, 0);
        assertEq(bounty.nextBountyId(), 1);
        (address creator, uint256 amount,,,,, ) = bounty.getBounty(0);
        assertEq(creator, alice);
        assertEq(amount, REWARD);
    }

    function test_ClaimBounty() public {
        vm.prank(alice);
        bounty.createBounty(REWARD, "Task", "Do it");
        vm.prank(bob);
        bounty.claimBounty(0);
        (,,,, address claimant, CLAWDBounty.Status status,) = bounty.getBounty(0);
        assertEq(claimant, bob);
        assertTrue(status == CLAWDBounty.Status.Claimed);
    }

    function test_ApproveCompletion() public {
        vm.prank(alice);
        bounty.createBounty(REWARD, "Task", "Do it");
        vm.prank(bob);
        bounty.claimBounty(0);

        uint256 bobBefore = clawd.balanceOf(bob);
        uint256 deadBefore = clawd.balanceOf(DEAD);

        vm.prank(owner);
        bounty.approve(0);

        uint256 expectedBurn = REWARD * 500 / 10000; // 5%
        uint256 expectedPay = REWARD - expectedBurn;

        assertEq(clawd.balanceOf(bob), bobBefore + expectedPay);
        assertEq(clawd.balanceOf(DEAD), deadBefore + expectedBurn);
        assertEq(bounty.totalBurned(), expectedBurn);
        assertEq(bounty.totalPaid(), expectedPay);
    }

    function test_CancelByCreator() public {
        vm.prank(alice);
        bounty.createBounty(REWARD, "Task", "Do it");
        uint256 before = clawd.balanceOf(alice);
        vm.prank(alice);
        bounty.cancel(0);
        assertEq(clawd.balanceOf(alice), before + REWARD);
    }

    function test_RevertClaimOwnBounty() public {
        vm.prank(alice);
        bounty.createBounty(REWARD, "Task", "Do it");
        vm.prank(alice);
        vm.expectRevert("Can't claim own bounty");
        bounty.claimBounty(0);
    }

    function test_RevertClaimNotOpen() public {
        vm.prank(alice);
        bounty.createBounty(REWARD, "Task", "Do it");
        vm.prank(bob);
        bounty.claimBounty(0);
        vm.prank(bob);
        vm.expectRevert("Not open");
        bounty.claimBounty(0);
    }

    function test_RevertApproveNotClaimed() public {
        vm.prank(alice);
        bounty.createBounty(REWARD, "Task", "Do it");
        vm.prank(owner);
        vm.expectRevert("Not claimed");
        bounty.approve(0);
    }

    function test_MultipleBounties() public {
        vm.prank(alice);
        bounty.createBounty(REWARD, "Task 1", "Do it");
        vm.prank(alice);
        bounty.createBounty(REWARD * 2, "Task 2", "Do more");
        assertEq(bounty.nextBountyId(), 2);
    }
}
