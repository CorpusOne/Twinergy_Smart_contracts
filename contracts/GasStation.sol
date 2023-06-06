// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";



contract GasStation is Initializable, ReentrancyGuardUpgradeable, OwnableUpgradeable{
    
    mapping (address => address[]) meters;
    address FTM;

    function station_init(address _FTM) external initializer {
        FTM = _FTM;
        __Ownable_init();
    }

    function addMeter(address _meter) external onlyOwner nonReentrant {
        meters[msg.sender].push(_meter);
    } 

    function getMeters() external nonReentrant returns(address[] memory){
         return meters[msg.sender];
    }

    function fundMeters(uint256 _amount) external nonReentrant {
        require(
            IERC20(FTM).balanceOf(msg.sender) >=
                _amount,
            "Insufficient balance"
        );

        uint256 amount_per_meter = _amount/meters[msg.sender].length;
        
        for (uint256 i = 0; i< meters[msg.sender].length; i++ ){
            IERC20(msg.sender).transferFrom(
                        msg.sender,
                        meters[msg.sender][i],
                        amount_per_meter
                    );
        }
        
    }

    function fundMeter(address _meter, uint256 _amount) external nonReentrant {
        IERC20(msg.sender).transferFrom(
                        msg.sender,
                        _meter,
                        _amount
                    );
    }
}