// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import "./Stall.sol";

/// A buyer that tries to be paid back twice for one order.
contract Thief {
    Stall public stall;
    uint256 public tries;
    uint256 public paidBack;
    bytes public lastError;

    constructor(Stall s) payable { stall = s; }

    function shop(uint256 units) external {
        stall.buy{value: units * stall.price()}(units);
        stall.present(uint64(units));
    }

    function steal(uint256 order) external { stall.cancel(order); }

    receive() external payable {
        ++paidBack;
        if (tries < 3) {
            ++tries;
            try stall.cancel(0) {} catch (bytes memory why) { lastError = why; }
        }
    }
}

/// Pays out before writing it down: the mistake a thief needs. It shows that
/// the engine itself does not stop this.
contract Careless {
    mapping(address => uint256) public saved;

    function save() external payable { saved[msg.sender] += msg.value; }

    function takeOut() external {
        uint256 amount = saved[msg.sender];
        (bool ok, ) = msg.sender.call{value: amount}("");
        require(ok, "payment refused");
        saved[msg.sender] = 0;
    }
}

contract CarelessThief {
    Careless public box;
    uint256 public rounds;

    constructor(Careless b) payable { box = b; }

    function go() external { box.save{value: address(this).balance}(); box.takeOut(); }

    receive() external payable { if (rounds < 2) { ++rounds; box.takeOut(); } }
}

/// Plain work, for timing.
contract Work {
    mapping(uint256 => uint256) public kept;

    function sums(uint256 n) external pure returns (uint256 x) {
        unchecked { for (uint256 i; i < n; ++i) x = x * 1664525 + i; }
    }

    function hashes(uint256 n) external pure returns (bytes32 h) {
        for (uint256 i; i < n; ++i) h = keccak256(abi.encode(h, i));
    }

    function writes(uint256 n) external {
        for (uint256 i; i < n; ++i) kept[i] = i + 1;
    }

    function forever() external pure { while (true) {} }
}
