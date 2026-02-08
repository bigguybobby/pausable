// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/Pausable.sol";

contract PausableTest is Test {
    PausableVault vault;
    address guardian = makeAddr("guardian");
    address alice = makeAddr("alice");

    function setUp() public {
        vault = new PausableVault(guardian);
        vm.deal(alice, 10 ether);
    }

    // ─── Constructor ─────────────────────────────────────────────────
    function test_constructor() public view {
        assertEq(vault.owner(), address(this));
        assertEq(vault.guardian(), guardian);
        assertFalse(vault.paused());
    }

    // ─── Pause/Unpause ───────────────────────────────────────────────
    function test_pause_owner() public {
        vault.pause();
        assertTrue(vault.paused());
    }

    function test_pause_guardian() public {
        vm.prank(guardian);
        vault.pause();
        assertTrue(vault.paused());
    }

    function test_pause_unauthorized() public {
        vm.prank(alice);
        vm.expectRevert(bytes("not authorized"));
        vault.pause();
    }

    function test_pause_alreadyPaused() public {
        vault.pause();
        vm.expectRevert(bytes("paused"));
        vault.pause();
    }

    function test_unpause() public {
        vault.pause();
        vault.unpause();
        assertFalse(vault.paused());
    }

    function test_unpause_onlyOwner() public {
        vault.pause();
        vm.prank(guardian);
        vm.expectRevert(bytes("not owner"));
        vault.unpause();
    }

    function test_unpause_notPaused() public {
        vm.expectRevert(bytes("not paused"));
        vault.unpause();
    }

    // ─── Selector Pause ──────────────────────────────────────────────
    function test_pauseSelector() public {
        bytes4 sel = PausableVault.withdraw.selector;
        vault.pauseSelector(sel);
        assertTrue(vault.selectorPaused(sel));
    }

    function test_pauseSelector_guardian() public {
        bytes4 sel = PausableVault.withdraw.selector;
        vm.prank(guardian);
        vault.pauseSelector(sel);
        assertTrue(vault.selectorPaused(sel));
    }

    function test_pauseSelector_alreadyPaused() public {
        bytes4 sel = PausableVault.withdraw.selector;
        vault.pauseSelector(sel);
        vm.expectRevert(bytes("already paused"));
        vault.pauseSelector(sel);
    }

    function test_unpauseSelector() public {
        bytes4 sel = PausableVault.withdraw.selector;
        vault.pauseSelector(sel);
        vault.unpauseSelector(sel);
        assertFalse(vault.selectorPaused(sel));
    }

    function test_unpauseSelector_onlyOwner() public {
        bytes4 sel = PausableVault.withdraw.selector;
        vault.pauseSelector(sel);
        vm.prank(guardian);
        vm.expectRevert(bytes("not owner"));
        vault.unpauseSelector(sel);
    }

    function test_unpauseSelector_notPaused() public {
        bytes4 sel = PausableVault.withdraw.selector;
        vm.expectRevert(bytes("not paused"));
        vault.unpauseSelector(sel);
    }

    // ─── Vault Integration ───────────────────────────────────────────
    function test_deposit() public {
        vm.prank(alice);
        vault.deposit{value: 1 ether}();
        assertEq(vault.balances(alice), 1 ether);
    }

    function test_deposit_whenPaused() public {
        vault.pause();
        vm.prank(alice);
        vm.expectRevert(bytes("paused"));
        vault.deposit{value: 1 ether}();
    }

    function test_withdraw() public {
        vm.startPrank(alice);
        vault.deposit{value: 2 ether}();
        vault.withdraw(1 ether);
        vm.stopPrank();
        assertEq(vault.balances(alice), 1 ether);
    }

    function test_withdraw_whenGlobalPaused() public {
        vm.prank(alice);
        vault.deposit{value: 1 ether}();
        vault.pause();
        vm.prank(alice);
        vm.expectRevert(bytes("function paused"));
        vault.withdraw(1 ether);
    }

    function test_withdraw_whenSelectorPaused() public {
        vm.prank(alice);
        vault.deposit{value: 1 ether}();
        vault.pauseSelector(PausableVault.withdraw.selector);
        vm.prank(alice);
        vm.expectRevert(bytes("function paused"));
        vault.withdraw(1 ether);
    }

    function test_emergencyWithdraw_whenPaused() public {
        vm.prank(alice);
        vault.deposit{value: 5 ether}();
        vault.pause();
        // Emergency withdraw works even when paused
        vm.prank(alice);
        vault.emergencyWithdraw();
        assertEq(vault.balances(alice), 0);
        assertEq(alice.balance, 10 ether);
    }

    function test_emergencyWithdraw_noBalance() public {
        vm.prank(alice);
        vm.expectRevert(bytes("no balance"));
        vault.emergencyWithdraw();
    }

    // ─── Guardian / Owner Management ─────────────────────────────────
    function test_setGuardian() public {
        vault.setGuardian(alice);
        assertEq(vault.guardian(), alice);
    }

    function test_setGuardian_notOwner() public {
        vm.prank(alice);
        vm.expectRevert(bytes("not owner"));
        vault.setGuardian(alice);
    }

    function test_transferOwnership() public {
        vault.transferOwnership(alice);
        assertEq(vault.owner(), alice);
    }

    function test_transferOwnership_zero() public {
        vm.expectRevert(bytes("zero address"));
        vault.transferOwnership(address(0));
    }

    function test_transferOwnership_notOwner() public {
        vm.prank(alice);
        vm.expectRevert(bytes("not owner"));
        vault.transferOwnership(alice);
    }

    function test_deposit_zero() public {
        vm.prank(alice);
        vm.expectRevert(bytes("zero"));
        vault.deposit();
    }

    function test_withdraw_insufficient() public {
        vm.prank(alice);
        vm.expectRevert(bytes("insufficient"));
        vault.withdraw(1 ether);
    }
}
