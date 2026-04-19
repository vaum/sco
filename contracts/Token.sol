pragma solidity 0.7.0;

import "./IERC20.sol";
import "./IMintableToken.sol";
import "./IDividends.sol";
import "./SafeMath.sol";

contract Token is IERC20, IMintableToken, IDividends {
  // ------------------------------------------ //
  // ----- BEGIN: DO NOT EDIT THIS SECTION ---- //
  // ------------------------------------------ //
  using SafeMath for uint256;
  uint256 public totalSupply;
  uint256 public decimals = 18;
  string public name = "Test token";
  string public symbol = "TEST";
  mapping (address => uint256) public balanceOf;
  // ------------------------------------------ //
  // ----- END: DO NOT EDIT THIS SECTION ------ //  
  // ------------------------------------------ //

  mapping(address => mapping(address => uint256)) private _allowances;
  mapping(address => uint256) private _withdrawableDividends;

  address[] private _tokenHolders;
  // 1-based index, 0 means not present.
  mapping(address => uint256) private _holderIndex;

  // IERC20

  function allowance(address owner, address spender) external view override returns (uint256) {
    return _allowances[owner][spender];
  }

  function transfer(address to, uint256 value) external override returns (bool) {
    _transfer(msg.sender, to, value);
    return true;
  }

  function approve(address spender, uint256 value) external override returns (bool) {
    _allowances[msg.sender][spender] = value;
    return true;
  }

  function transferFrom(address from, address to, uint256 value) external override returns (bool) {
    _allowances[from][msg.sender] = _allowances[from][msg.sender].sub(value);
    _transfer(from, to, value);
    return true;
  }

  // IMintableToken

  function mint() external payable override {
    require(msg.value > 0);
    balanceOf[msg.sender] = balanceOf[msg.sender].add(msg.value);
    totalSupply = totalSupply.add(msg.value);
    _addHolder(msg.sender);
  }

  function burn(address payable dest) external override {
    uint256 amount = balanceOf[msg.sender];
    balanceOf[msg.sender] = 0;
    totalSupply = totalSupply.sub(amount);
    _removeHolder(msg.sender);

    (bool ok, ) = dest.call{ value: amount }("");
    require(ok);
  }

  // IDividends

  function getNumTokenHolders() external view override returns (uint256) {
    return _tokenHolders.length;
  }

  function getTokenHolder(uint256 index) external view override returns (address) {
    if (index == 0 || index > _tokenHolders.length) {
      return address(0);
    }
    return _tokenHolders[index - 1];
  }

  function recordDividend() external payable override {
    require(msg.value > 0);
    require(totalSupply > 0);

    for (uint256 i = 0; i < _tokenHolders.length; i = i.add(1)) {
      address holder = _tokenHolders[i];
      uint256 payout = msg.value.mul(balanceOf[holder]).div(totalSupply);
      _withdrawableDividends[holder] = _withdrawableDividends[holder].add(payout);
    }
  }

  function getWithdrawableDividend(address payee) external view override returns (uint256) {
    return _withdrawableDividends[payee];
  }

  function withdrawDividend(address payable dest) external override {
    uint256 amount = _withdrawableDividends[msg.sender];
    _withdrawableDividends[msg.sender] = 0;

    (bool ok, ) = dest.call{ value: amount }("");
    require(ok);
  }

  function _transfer(address from, address to, uint256 value) internal {
    balanceOf[from] = balanceOf[from].sub(value);
    balanceOf[to] = balanceOf[to].add(value);

    if (balanceOf[from] == 0) {
      _removeHolder(from);
    }
    if (balanceOf[to] > 0) {
      _addHolder(to);
    }
  }

  function _addHolder(address holder) internal {
    if (holder == address(0) || balanceOf[holder] == 0 || _holderIndex[holder] != 0) {
      return;
    }
    _tokenHolders.push(holder);
    _holderIndex[holder] = _tokenHolders.length;
  }

  function _removeHolder(address holder) internal {
    uint256 index = _holderIndex[holder];
    if (index == 0) {
      return;
    }

    uint256 lastIndex = _tokenHolders.length;
    if (index != lastIndex) {
      address lastHolder = _tokenHolders[lastIndex - 1];
      _tokenHolders[index - 1] = lastHolder;
      _holderIndex[lastHolder] = index;
    }

    _tokenHolders.pop();
    _holderIndex[holder] = 0;
  }
}
