// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Pausable — Emergency stop with guardian and owner roles
/// @notice Owner and guardian can pause. Only owner can unpause. Granular function pausing.
contract Pausable {
    address public owner;
    address public guardian;
    bool public paused;
    mapping(bytes4 => bool) public selectorPaused;

    event Paused(address indexed by);
    event Unpaused(address indexed by);
    event SelectorPaused(bytes4 indexed selector, address indexed by);
    event SelectorUnpaused(bytes4 indexed selector, address indexed by);
    event GuardianSet(address indexed oldGuardian, address indexed newGuardian);
    event OwnershipTransferred(address indexed oldOwner, address indexed newOwner);

    modifier onlyOwner() { require(msg.sender == owner, "not owner"); _; }
    modifier onlyAuthorized() { require(msg.sender == owner || msg.sender == guardian, "not authorized"); _; }
    modifier whenNotPaused() { require(!paused, "paused"); _; }
    modifier whenPaused() { require(paused, "not paused"); _; }
    modifier whenSelectorNotPaused() {
        require(!paused && !selectorPaused[msg.sig], "function paused");
        _;
    }

    constructor(address _guardian) {
        owner = msg.sender;
        guardian = _guardian;
    }

    function pause() external onlyAuthorized whenNotPaused {
        paused = true;
        emit Paused(msg.sender);
    }

    function unpause() external onlyOwner whenPaused {
        paused = false;
        emit Unpaused(msg.sender);
    }

    function pauseSelector(bytes4 _selector) external onlyAuthorized {
        require(!selectorPaused[_selector], "already paused");
        selectorPaused[_selector] = true;
        emit SelectorPaused(_selector, msg.sender);
    }

    function unpauseSelector(bytes4 _selector) external onlyOwner {
        require(selectorPaused[_selector], "not paused");
        selectorPaused[_selector] = false;
        emit SelectorUnpaused(_selector, msg.sender);
    }

    function setGuardian(address _guardian) external onlyOwner {
        address old = guardian;
        guardian = _guardian;
        emit GuardianSet(old, _guardian);
    }

    function transferOwnership(address _newOwner) external onlyOwner {
        require(_newOwner != address(0), "zero address");
        address old = owner;
        owner = _newOwner;
        emit OwnershipTransferred(old, _newOwner);
    }
}

/// @title PausableVault — Example vault using Pausable
contract PausableVault is Pausable {
    mapping(address => uint256) public balances;

    constructor(address _guardian) Pausable(_guardian) {}

    function deposit() external payable whenNotPaused {
        require(msg.value > 0, "zero");
        balances[msg.sender] += msg.value;
    }

    function withdraw(uint256 _amount) external whenSelectorNotPaused {
        require(balances[msg.sender] >= _amount, "insufficient");
        balances[msg.sender] -= _amount;
        (bool ok,) = msg.sender.call{value: _amount}("");
        require(ok, "failed");
    }

    // Emergency withdraw always works (even when paused)
    function emergencyWithdraw() external {
        uint256 bal = balances[msg.sender];
        require(bal > 0, "no balance");
        balances[msg.sender] = 0;
        (bool ok,) = msg.sender.call{value: bal}("");
        require(ok, "failed");
    }
}
