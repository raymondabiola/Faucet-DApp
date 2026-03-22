// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Test} from "forge-std/Test.sol";
import {FaucetToken} from "../src/FaucetToken.sol";

contract FaucetTokenTest is Test {
    FaucetToken public token;
    address public owner;
    address public user1;
    address public user2;

    function setUp() public {
        owner = makeAddr("owner");
        user1 = makeAddr("user1");
        user2 = makeAddr("user2");

        vm.prank(owner);
        token = new FaucetToken(owner);
    }

    function test_DeploymentName() public view {
        assertEq(token.name(), "FaucetToken");
    }

    function test_DeploymentSymbol() public view {
        assertEq(token.symbol(), "FT");
    }

    function test_DeploymentMaxSupply() public view {
        assertEq(token.maxsupply(), 10_000_000 * 10 ** 18);
    }

    function test_DeploymentFaucetAmount() public view {
        assertEq(token.faucetAmount(), 100 * 10 ** 18);
    }

    function test_DeploymentZeroTotalSupply() public view {
        assertEq(token.totalSupply(), 0);
    }

    function test_DeploymentOwnerHasAdminRole() public view {
        assertTrue(token.hasRole(token.DEFAULT_ADMIN_ROLE(), owner));
    }

    function test_DeploymentOwnerHasMinterRole() public view {
        assertTrue(token.hasRole(token.MINTER_ROLE(), owner));
    }

    function test_DeploymentRevertsZeroAddress() public {
        vm.expectRevert(FaucetToken.InvalidAddress.selector);
        new FaucetToken(address(0));
    }

    function test_MintByOwner() public {
        uint256 amount = 1000 * 10 ** 18;
        vm.prank(owner);
        token.mint(user1, amount);

        assertEq(token.balanceOf(user1), amount);
        assertEq(token.totalSupply(), amount);
    }

    function test_MintRevertsForNonMinter() public {
        vm.prank(user1);
        vm.expectRevert();
        token.mint(user1, 100 * 10 ** 18);
    }

    function test_MintRevertsZeroAmount() public {
        vm.prank(owner);
        vm.expectRevert(FaucetToken.InvalidAmount.selector);
        token.mint(user1, 0);
    }

    function test_MintRevertsZeroAddress() public {
        vm.prank(owner);
        vm.expectRevert(FaucetToken.InvalidAddress.selector);
        token.mint(address(0), 100 * 10 ** 18);
    }

    function test_MintRevertsExceedsMaxSupply() public {
        vm.prank(owner);
        vm.expectRevert(FaucetToken.MaxSupplyExceeded.selector);
        token.mint(user1, 10_000_001 * 10 ** 18);
    }

    function test_MintMultipleTimes() public {
        uint256 amount = 500 * 10 ** 18;

        vm.startPrank(owner);
        token.mint(user1, amount);
        token.mint(user2, amount);
        vm.stopPrank();

        assertEq(token.balanceOf(user1), amount);
        assertEq(token.balanceOf(user2), amount);
        assertEq(token.totalSupply(), amount * 2);
    }

    function test_RequestTokenFirstTime() public {
        vm.prank(user1);
        token.requestToken();

        assertEq(token.balanceOf(user1), 100 * 10 ** 18);
        assertEq(token.lastClaimed(user1), block.timestamp);
    }

    function test_RequestTokenRevertsDuringCooldown() public {
        vm.startPrank(user1);
        token.requestToken();

        // Try again immediately — should revert
        vm.expectRevert(
            abi.encodeWithSelector(FaucetToken.AlreadyClaimed.selector, 1 days)
        );
        token.requestToken();
        vm.stopPrank();
    }

    function test_RequestTokenAfterCooldown() public {
        vm.prank(user1);
        token.requestToken();

        // Fast forward past the 1-day cooldown
        vm.warp(block.timestamp + 1 days + 1);

        vm.prank(user1);
        token.requestToken();

        assertEq(token.balanceOf(user1), 200 * 10 ** 18);
    }

    function test_RequestTokenRevertsAtMaxSupply() public {
        // Mint nearly all supply via owner first
        vm.prank(owner);
        token.mint(user2, 10_000_000 * 10 ** 18);

        // Now a faucet claim should fail
        vm.prank(user1);
        vm.expectRevert(FaucetToken.MaxSupplyExceeded.selector);
        token.requestToken();
    }

    function test_RequestTokenMultipleUsers() public {
        vm.prank(user1);
        token.requestToken();

        vm.prank(user2);
        token.requestToken();

        assertEq(token.balanceOf(user1), 100 * 10 ** 18);
        assertEq(token.balanceOf(user2), 100 * 10 ** 18);
        assertEq(token.totalSupply(), 200 * 10 ** 18);
    }
}
