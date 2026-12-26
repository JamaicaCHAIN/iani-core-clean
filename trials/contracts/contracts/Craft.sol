// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

/// One-of-a-kind pieces: a painting, a song, a carving. The maker earns a share
/// of every later sale.
contract Craft {
    struct Piece { address maker; address owner; address approved; uint96 price; uint16 share; }

    mapping(uint256 => Piece) public pieces;
    mapping(uint256 => string) public about;
    mapping(address => uint256) public balanceOf;
    mapping(address => uint256) public owed;
    uint256 public count;

    event Transfer(address indexed from, address indexed to, uint256 indexed id);
    event Sold(uint256 indexed id, uint256 price, uint256 toMaker);

    function make(string calldata text, uint16 share) external returns (uint256 id) {
        require(share <= 5000, "share too large");
        id = ++count;
        pieces[id] = Piece(msg.sender, msg.sender, address(0), 0, share);
        about[id] = text;
        ++balanceOf[msg.sender];
        emit Transfer(address(0), msg.sender, id);
    }

    function approve(address who, uint256 id) external {
        require(pieces[id].owner == msg.sender, "not yours");
        pieces[id].approved = who;
    }

    function transferFrom(address from, address to, uint256 id) external {
        Piece storage p = pieces[id];
        require(p.owner == from && to != address(0), "wrong owner");
        require(msg.sender == from || msg.sender == p.approved, "not allowed");
        _move(p, id, to);
    }

    function offer(uint256 id, uint96 price) external {
        require(pieces[id].owner == msg.sender, "not yours");
        pieces[id].price = price;
    }

    function buy(uint256 id) external payable {
        Piece storage p = pieces[id];
        require(p.price != 0 && msg.value == p.price, "wrong payment");
        uint256 toMaker = p.owner == p.maker ? 0 : (msg.value * p.share) / 10_000;
        owed[p.maker] += toMaker;
        owed[p.owner] += msg.value - toMaker;
        emit Sold(id, msg.value, toMaker);
        _move(p, id, msg.sender);
    }

    function withdraw() external {
        uint256 amount = owed[msg.sender];
        owed[msg.sender] = 0;
        payable(msg.sender).transfer(amount);
    }

    function _move(Piece storage p, uint256 id, address to) private {
        address from = p.owner;
        --balanceOf[from];
        ++balanceOf[to];
        p.owner = to;
        p.approved = address(0);
        p.price = 0;
        emit Transfer(from, to, id);
    }
}
