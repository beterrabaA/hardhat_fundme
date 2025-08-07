// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

// Uncomment this line to use console.log
import "contracts/PriceConverter.sol";
import "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

error FundMe__Noti_owner();

/**@title A sample Funding Contract
 * @author Lucas Vieira - aka Beterraba
 * @notice This contract is for creating a sample funding contract
 * @dev This implements price feeds as our library
 */
contract FundMe {
    using PriceConverter for uint256;
    event Funded(address indexed from, uint256 amount);
    mapping(address => uint256) private s_addresToAmountFunded;
    address[] private s_funders;

    address public immutable i_owner;
    uint256 public constant MINIMUM_USD = 50 * 10 * 18;

    AggregatorV3Interface public s_priceFeed;

    modifier only_owner() {
        if (msg.sender != i_owner) revert FundMe__Noti_owner();
        _;
    }

    constructor(address priceFeedAddress) payable {
        i_owner = payable(msg.sender);
        s_priceFeed = AggregatorV3Interface(priceFeedAddress);
    }

    function fund() public payable {
        require(
            msg.value.getConversionRate(s_priceFeed) >= MINIMUM_USD,
            "You need to spend more ETH!"
        );
        s_addresToAmountFunded[msg.sender] += msg.value;
        s_funders.push(msg.sender);
        emit Funded(msg.sender, msg.value);
    }

    function withdraw() public payable only_owner {
        for (
            uint256 funderIndex = 0;
            funderIndex < s_funders.length;
            funderIndex++
        ) {
            address funder = s_funders[funderIndex];
            s_addresToAmountFunded[funder] = 0;
        }
        s_funders = new address[](0);
        (bool sucess, ) = payable(msg.sender).call{
            value: address(this).balance
        }("");
        require(sucess, "Transfer failed");
    }

    function cheaperWithdraw() public payable only_owner {
        address[] memory funders = s_funders;
        for (
            uint256 funderIndex = 0;
            funderIndex < funders.length;
            funderIndex++
        ) {
            address funder = funders[funderIndex];
            s_addresToAmountFunded[funder] = 0;
        }
        s_funders = new address[](0);
        (bool sucess, ) = payable(msg.sender).call{
            value: address(this).balance
        }("");
        require(sucess, "Transfer failed");
    }

    function getOwner() public view returns (address) {
        return i_owner;
    }

    function getFunder(uint256 index) public view returns (address) {
        return s_funders[index];
    }

    function getAddressToAmountFunded(
        address funder
    ) public view returns (uint256) {
        return s_addresToAmountFunded[funder];
    }

    function getPricedFeed() public view returns (AggregatorV3Interface) {
        return s_priceFeed;
    }
}
