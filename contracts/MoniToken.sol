/**
 * SPDX-License-Identifier: MIT
 */
pragma solidity ^0.8.9;

import '@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol';
import '@openzeppelin/contracts-upgradeable/token/ERC20/ERC20Upgradeable.sol';
import '@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol';
import '@openzeppelin/contracts-upgradeable/token/ERC20/extensions/ERC20BurnableUpgradeable.sol';

/**
 * @author Accubits
 * @title MONI Token
 * @dev Implements a ERC20 token on FANTOM Blockchain.
 */
contract MoniToken is
  Initializable,
  ERC20Upgradeable,
  ERC20BurnableUpgradeable,
  OwnableUpgradeable
{
  /// @custom:oz-upgrades-unsafe-allow constructor
  constructor() {
    _disableInitializers();
  }


  address _vaultAddress;
  /**
   * @dev Constructor function to initialize values when the contract is created.
   * @param name A string representing the name of the token.
   * @param symbol A string representing the symbol of the token.
   * @param totalSupply An unsigned integer representing the initial total supply of tokens for the contract.
   * @param owner An address representing the owner of the contract.
   * @param holdingWallet An address representing the holding wallet of the client,Initial token supply will minted from this address.
   */
  function initialize(
    string memory name,
    string memory symbol,
    uint256 totalSupply,
    address owner,
    address holdingWallet
  ) public initializer {
    __ERC20_init(name, symbol);
    __ERC20Burnable_init();
    __Ownable_init();

    /**
     * The total supply of tokens is calculated in the next line
     * by multiplying the specified value by 10 raised to the power of decimals.
     * This is because the token has a fixed number of decimal places,
     * which can be specified by adding a 'decimals' variable to the contract.
     * Finally, the tokens are minted and assigned to the contract owner's address.
     */
      
    uint256 intialTokenSupply = totalSupply * (10 ** decimals());
    _mint(holdingWallet, intialTokenSupply);

    /**
     * The ownership of the contract is transferred to the specified owner address.
     * This provides full control over the contract to the owner.
     */
    _transferOwnership(owner);

    
    
  }

    // Modifiers
    modifier isVault() {
        require(msg.sender == _vaultAddress, "Only Vault permission");
        _;
    }
  

  /**
   * @dev Mint new tokens.
   * @param to The address to mint the tokens to.
   * @param amount The amount of tokens to mint.
   */
  function mint(address to, uint256 amount) external onlyOwner {
    _mint(to, amount);
  }

}