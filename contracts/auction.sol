// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

contract SimpleAuction {
    address public immutable owner;
    uint256 public immutable endTime;
    
    address public highestBidder;
    uint256 public highestBid;
    bool public auctionEnded;

    // Mapping to track refundable amounts for outbid users
    mapping(address => uint256) public pendingReturns;

    event HighestBidIncreased(address bidder, uint256 amount);
    event AuctionEnded(address winner, uint256 amount);

    constructor(uint256 _startingPrice, uint256 _durationInMinutes) {
        owner = msg.sender;
        highestBid = _startingPrice;
        endTime = block.timestamp + (_durationInMinutes * 1 minutes);
    }

    /// Bid on the auction. Funds are held in the contract if outbid.
    function bid() external payable {
        require(block.timestamp < endTime, "Auction already ended.");
        require(msg.value > highestBid, "Bid not high enough.");
        require(msg.sender != owner, "Owner cannot bid on their own auction.");

        if (highestBidder != address(0)) {
            // Add the previous highest bid to the refund mapping
            pendingReturns[highestBidder] += highestBid;
        }

        highestBidder = msg.sender;
        highestBid = msg.value;
        emit HighestBidIncreased(msg.sender, msg.value);
    }

    /// Withdraw a bid that was outbid.
    function withdraw() external returns (bool) {
        uint256 amount = pendingReturns[msg.sender];
        if (amount > 0) {
            // Zero the balance before the call to prevent reentrancy
            pendingReturns[msg.sender] = 0;

            (bool success, ) = payable(msg.sender).call{value: amount}("");
            if (!success) {
                pendingReturns[msg.sender] = amount;
                return false;
            }
        }
        return true;
    }

    /// End the auction and send the highest bid to the owner.
    function endAuction() external {
        require(msg.sender == owner, "Only owner can end auction.");
        require(block.timestamp >= endTime, "Auction not yet finished.");
        require(!auctionEnded, "Auction end already called.");

        auctionEnded = true;
        emit AuctionEnded(highestBidder, highestBid);

        // Interaction: Send funds to owner
        (bool success, ) = payable(owner).call{value: highestBid}("");
        require(success, "Transfer to owner failed.");
    }
}