// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract MEVShare is AccessControl {
    struct MEVReport {
        uint256 blockNumber;
        uint256 mevAmount;
        address searcher;
        uint256 timestamp;
    }

    mapping(uint256 => MEVReport) public reports;
    mapping(address => uint256) public userShares;
    mapping(address => uint256) public claimedRewards;

    uint256 public totalMEV;
    uint256 public userShare = 60; // 60%
    uint256 public searcherShare = 25; // 25%
    uint256 public daoShare = 15; // 15%

    event MEVDetected(uint256 indexed blockNumber, uint256 amount, address searcher);
    event RewardsDistributed(uint256 indexed blockNumber, uint256 userAmount, uint256 searcherAmount);
    event RewardsClaimed(address indexed user, uint256 amount);

    constructor(address admin) {
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
    }

    function reportMEV(uint256 _blockNumber, uint256 _amount, address _searcher) external onlyRole(DEFAULT_ADMIN_ROLE) {
        reports[_blockNumber] = MEVReport({
            blockNumber: _blockNumber,
            mevAmount: _amount,
            searcher: _searcher,
            timestamp: block.timestamp
        });
        totalMEV += _amount;
        emit MEVDetected(_blockNumber, _amount, _searcher);
    }

    function distributeRewards(uint256 _blockNumber) external {
        MEVReport storage report = reports[_blockNumber];
        uint256 userAmount = (report.mevAmount * userShare) / 100;
        uint256 searcherAmount = (report.mevAmount * searcherShare) / 100;
        emit RewardsDistributed(_blockNumber, userAmount, searcherAmount);
    }

    function claimRewards() external {
        uint256 amount = userShares[msg.sender];
        require(amount > 0, "No rewards");
        userShares[msg.sender] = 0;
        claimedRewards[msg.sender] += amount;
        emit RewardsClaimed(msg.sender, amount);
    }

    function setShares(uint256 _user, uint256 _searcher, uint256 _dao) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_user + _searcher + _dao == 100, "Must sum to 100");
        userShare = _user;
        searcherShare = _searcher;
        daoShare = _dao;
    }
}
