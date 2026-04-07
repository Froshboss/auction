// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

contract AuctionContract {
    address public owner;
    uint256 public endTime;
    address public highestBidder;
    uint256 public highestBid;
    bool public auctionEnded;
    bool private initialized;

    mapping(address => uint256) public pendingReturns;

    event HighestBidIncreased(address bidder, uint256 amount);
    event AuctionEnded(address winner, uint256 amount);

    function initialize(uint256 _startingPrice, uint256 _durationMinutes) external {
        require(!initialized, "Already initialized");
        require(_durationMinutes > 0, "Duration must be positive");

        initialized = true;
        owner = msg.sender;
        highestBid = _startingPrice;
        endTime = block.timestamp + _durationMinutes * 1 minutes;
    }

    function bid() external payable {
        require(initialized, "Not initialized");
        require(block.timestamp < endTime, "Auction ended");
        require(msg.value > highestBid, "Bid too low");
        require(msg.sender != owner, "Owner cannot bid");

        if (highestBidder != address(0)) {
            pendingReturns[highestBidder] += highestBid;
        }

        highestBidder = msg.sender;
        highestBid = msg.value;
        emit HighestBidIncreased(msg.sender, msg.value);
    }

    function withdraw() external returns (bool) {
        uint256 amount = pendingReturns[msg.sender];
        if (amount > 0) {
            pendingReturns[msg.sender] = 0;
            (bool success, ) = payable(msg.sender).call{value: amount}("");
            if (!success) {
                pendingReturns[msg.sender] = amount;
                return false;
            }
        }
        return true;
    }

    function endAuction() external {
        require(initialized, "Not initialized");
        require(msg.sender == owner, "Only owner");
        require(block.timestamp >= endTime, "Auction not finished");
        require(!auctionEnded, "Already ended");

        auctionEnded = true;
        emit AuctionEnded(highestBidder, highestBid);
        (bool success, ) = payable(owner).call{value: highestBid}("");
        require(success, "Transfer failed");
    }
}
