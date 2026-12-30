// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./GCShare.sol";

interface IRedeemToken {
    function mint(address to, uint256 value) external;
}

/// @title GCExchange
/// @notice GC 份额/股本的**无结算币**核心，支持激活、股本注入与兑出。
/// 不存在 GCUSDT、USDT 或任何第三方币：平台激活直接从 GC 总库存转出 GC份额，
/// 同时按当前单价冲入 GC 股本；单价增长仍由 _maybeRaiseQuote 负责。
/// 兑出把用户 GC份额收回库存，按当前单价从 GC 股本列支并铸造等额 RMB（现金账户）。
contract GCExchange {
    uint256 public constant TOTAL_SUPPLY = 200_000_000 * 1e6;
    uint256 internal constant ONE = 1e6;

    GCShare public gcShare;
    /// @notice 现金账户链上 RMB（PartnerToken，6 位小数）；owner 应为本合约。
    IRedeemToken public rmbToken;
    address public founder;
    address public proxy;

    uint256 public inventory;
    /// @dev 总股本。兑出按当前价列支，允许小于 0（有符号）。
    int256 public gcEquity;
    /// @dev 分润已迁到平台账本；链上保留为 0，兼容旧读接口。
    uint256 public gcProfit;
    uint256 public totalStaked;
    /// @dev 1 GC份额最小单位对应多少人民币最小单位（1e6 = 1 元/份）。
    uint256 public quote;

    event Activated(address indexed to, uint256 gcAmount, uint256 equity);
    event Contributed(uint256 equityAmount);
    event Redeemed(address indexed from, uint256 gcAmount, uint256 rmbAmount);
    event RmbMinted(address indexed to, uint256 amount);

    modifier onlyProxy() {
        require(msg.sender == proxy, "proxy");
        _;
    }

    constructor(address gc_, address founder_, address rmb_, uint256 inventory_,
                uint256 equity_, uint256 quote_) {
        require(gc_ != address(0) && founder_ != address(0) && rmb_ != address(0), "zero");
        require(inventory_ <= TOTAL_SUPPLY && quote_ > 0, "state");
        gcShare = GCShare(gc_);
        rmbToken = IRedeemToken(rmb_);
        founder = founder_;
        proxy = founder_;
        quote = quote_;
        inventory = inventory_;
        gcEquity = int256(equity_);
    }

    /// @dev 服务公司地址部署时固定，不可变更。
    function setProxy(address) external pure {
        revert("fixed");
    }

    function outstandingGcc() public view returns (uint256) {
        return TOTAL_SUPPLY - inventory;
    }

    function equityGap() public view returns (int256) {
        return int256(outstandingGcc()) - gcEquity;
    }

    function stakeCapacity() public pure returns (uint256) {
        return 0;
    }

    function gcProfitOf(address) public pure returns (uint256) {
        return 0;
    }

    function _maybeRaiseQuote() internal {
        uint256 out = outstandingGcc();
        if (out == 0 || gcEquity <= 0) return;
        uint256 backing = (uint256(gcEquity) * ONE) / out;
        if (backing > quote) quote = backing;
    }

    /// @notice 平台激活：从 GC 库存按当前单价转出 gcAmount，并按 gcAmount × quote 冲入股本。
    function activate(address to, uint256 gcAmount) external onlyProxy {
        require(to != address(0) && gcAmount > 0, "amount");
        require(inventory >= gcAmount, "inventory");
        uint256 equity = (gcAmount * quote) / ONE;
        inventory -= gcAmount;
        gcEquity += int256(equity);
        require(gcShare.transfer(to, gcAmount), "gc");
        _maybeRaiseQuote();
        emit Activated(to, gcAmount, equity);
    }

    /// @notice 平台向股本入账（不增发 GC、不动库存），用于既有增长策略；
    /// 只有 proxy 可调用，且不涉及任何币的转账。
    function contribute(uint256 equityAmount) external onlyProxy {
        require(equityAmount > 0, "amount");
        gcEquity += int256(equityAmount);
        _maybeRaiseQuote();
        emit Contributed(equityAmount);
    }

    /// @notice 平台按业务发放 RMB（现金账户）。RMB 合约的 owner 必须是本合约。
    function mintRmb(address to, uint256 value) external onlyProxy {
        require(to != address(0) && value > 0, "amount");
        rmbToken.mint(to, value);
        emit RmbMinted(to, value);
    }

    /// @notice 兑出：归还 GC 份额到库存，按当前单价从（可为负的）总股本列支，
    /// 并把等额 RMB 铸给调用者。调用前须先向本合约 approve 足额 GC 份额。
    function redeem(uint256 gcAmount) external {
        require(gcAmount > 0, "amount");
        uint256 rmbAmount = (gcAmount * quote) / ONE;
        require(rmbAmount > 0 && rmbAmount <= uint256(type(int256).max), "amount");
        require(gcShare.transferFrom(msg.sender, address(this), gcAmount), "gc");
        inventory += gcAmount;
        gcEquity -= int256(rmbAmount);
        rmbToken.mint(msg.sender, rmbAmount);
        _maybeRaiseQuote();
        emit Redeemed(msg.sender, gcAmount, rmbAmount);
    }
}
