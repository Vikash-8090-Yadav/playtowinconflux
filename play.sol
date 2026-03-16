 // SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;


contract PayToWinGame {

    address public owner;

    /// Price per 1 power (in wei, e.g. 0.01 CFX = 1e16 wei per power)
    uint256 public pricePerPower;
    /// Max power a single purchase can add (cap per tx)
    uint256 public maxPowerPerPurchase;

    /// Player address => total power bought (cumulative)
    mapping(address => uint256) public powerOf;
    /// Total power ever sold (for stats)
    uint256 public totalPowerSold;
    /// Total CFX collected by the contract
    uint256 public totalCollected;

    event PowerPurchased(address indexed player, uint256 amountPaidWei, uint256 powerAdded);
    event Withdrawn(address indexed to, uint256 amount);
    event PriceUpdated(uint256 newPricePerPower, uint256 newMaxPowerPerPurchase);

    error OnlyOwner();
    error InvalidAmount();
    error ZeroPower();

    modifier onlyOwner() {
        if (msg.sender != owner) revert OnlyOwner();
        _;
    }

    constructor(uint256 _pricePerPower, uint256 _maxPowerPerPurchase) {
        owner = msg.sender;
        pricePerPower = _pricePerPower;   // e.g. 1e16 = 0.01 CFX per 1 power
        maxPowerPerPurchase = _maxPowerPerPurchase; // e.g. 1000
    }

    
    function buyPower() external payable {
        if (msg.value == 0) revert InvalidAmount();
        uint256 power = msg.value / pricePerPower;
        if (power == 0) revert ZeroPower();
        if (power > maxPowerPerPurchase) {
            power = maxPowerPerPurchase;
        }
        uint256 cost = power * pricePerPower;
        if (cost < msg.value) {
            // Refund excess (optional: could leave as donation)
            (bool ok,) = msg.sender.call{ value: msg.value - cost }("");
            require(ok, "Refund failed");
        }
        powerOf[msg.sender] += power;
        totalPowerSold += power;
        totalCollected += cost;
        emit PowerPurchased(msg.sender, cost, power);
    }

    /**
     * Get current power of a player.
     */
    function getPower(address player) external view returns (uint256) {
        return powerOf[player];
    }

    
    function getTotalPowerSold() external view returns (uint256) {
        return totalPowerSold;
    }

    /**
     * Owner withdraws collected CFX.
     */
    function withdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        (bool ok,) = owner.call{ value: balance }("");
        require(ok, "Withdraw failed");
        emit Withdrawn(owner, balance);
    }

    /**
     * Owner updates price and cap.
     */
    function setPrice(uint256 _pricePerPower, uint256 _maxPowerPerPurchase) external onlyOwner {
        pricePerPower = _pricePerPower;
        maxPowerPerPurchase = _maxPowerPerPurchase;
        emit PriceUpdated(_pricePerPower, _maxPowerPerPurchase);
    }

    /// Contract can receive CFX (for buyPower)
    receive() external payable {}
}
