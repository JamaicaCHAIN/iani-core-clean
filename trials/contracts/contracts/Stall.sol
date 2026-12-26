// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

/// Everyday goods sold as tokens. The buyer's money stays locked here until the
/// goods are handed over, and comes back if they never are.
contract Stall {
    struct Order { address buyer; uint64 units; uint64 since; bool open; }

    address public immutable seller;
    uint256 public immutable price;
    uint256 public immutable window; // blocks the seller has to hand over
    uint256 public left;
    uint256 public supply;
    uint256 public taken; // what the seller has been paid
    string public name;
    Order[] public orders;
    mapping(address => uint256) public balanceOf;

    event Transfer(address indexed from, address indexed to, uint256 units);
    event Presented(uint256 indexed order, address indexed buyer, uint256 units);
    event Closed(uint256 indexed order, bool handedOver);

    error WrongPayment(uint256 sent, uint256 due);
    error NotYours();
    error NotOpen();
    error TooEarly(uint256 opensAt);

    constructor(address seller_, string memory name_, uint256 price_, uint256 units_, uint256 window_) {
        seller = seller_;
        name = name_;
        price = price_;
        left = units_;
        window = window_;
    }

    function buy(uint256 units) external payable {
        if (msg.value != units * price) revert WrongPayment(msg.value, units * price);
        left -= units;
        supply += units;
        balanceOf[msg.sender] += units;
        emit Transfer(address(0), msg.sender, units);
    }

    function transfer(address to, uint256 units) external returns (bool) {
        balanceOf[msg.sender] -= units;
        balanceOf[to] += units;
        emit Transfer(msg.sender, to, units);
        return true;
    }

    function present(uint64 units) external returns (uint256 id) {
        require(units > 0, "nothing presented");
        balanceOf[msg.sender] -= units;
        id = orders.length;
        orders.push(Order(msg.sender, units, uint64(block.number), true));
        emit Presented(id, msg.sender, units);
    }

    /// The seller hands the goods over: the units are gone and the seller is paid.
    function fulfil(uint256 id) external {
        if (msg.sender != seller) revert NotYours();
        uint256 due = _close(id, true);
        taken += due;
        _pay(seller, due);
    }

    /// The seller never came: the buyer takes the money back.
    function cancel(uint256 id) external {
        Order storage o = orders[id];
        if (msg.sender != o.buyer) revert NotYours();
        if (block.number <= o.since + window) revert TooEarly(o.since + window + 1);
        _pay(o.buyer, _close(id, false));
    }

    function _close(uint256 id, bool handedOver) private returns (uint256) {
        Order storage o = orders[id];
        if (!o.open) revert NotOpen();
        o.open = false;
        supply -= o.units;
        emit Closed(id, handedOver);
        return uint256(o.units) * price;
    }

    function _pay(address to, uint256 amount) private {
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "payment refused");
    }

    function orderCount() external view returns (uint256) { return orders.length; }
}

/// Opens stalls for anyone, to test contracts that create contracts.
contract Market {
    Stall[] public stalls;

    event Opened(address indexed seller, Stall stall);

    function open(string calldata name, uint256 price, uint256 units, uint256 window) external returns (Stall s) {
        s = new Stall(msg.sender, name, price, units, window);
        stalls.push(s);
        emit Opened(msg.sender, s);
    }

    function openAt(bytes32 salt, string calldata name, uint256 price) external returns (Stall s) {
        s = new Stall{salt: salt}(msg.sender, name, price, 5, 1);
        stalls.push(s);
        emit Opened(msg.sender, s);
    }

    /// Asks a stall what is left, and survives a stall that refuses to say.
    function ask(uint256 i, uint256 order) external view returns (uint256 left, bool found) {
        left = stalls[i].left();
        try stalls[i].orders(order) returns (address, uint64, uint64, bool) { found = true; } catch { found = false; }
    }
}
