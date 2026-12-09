// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./GCShare.sol";

/// @title GCExchange
/// @notice GC 份额/股本的**无结算币**核心。
/// 不存在 GCUSDT、USDT 或任何第三方币：平台激活直接从 GC 总库存转出 GC份额，
/// 同时按当前单价冲入 GC 股本；单价增长仍由 _maybeRaiseQuote 负责。
contract GCExchange {
    uint256 public constant TOTAL_SUPPLY = 200_000_000 * 1e6;
    uint256 internal constant ONE = 1e6;

    GCShare public gcShare;
    address public founder;
    address public proxy;

    uint256 public inventory;
    uint256 public gcEquity;
    /// @dev 分润已迁到平台账本；链上保留为 0，兼容旧读接口。
    uint256 public gcProfit;
    uint256 public totalStaked;
    /// @dev 1 GC份额最小单位对应多少人民币最小单位（1e6 = 1 元/份）。
    uint256 public quote;

    event Activated(address indexed to, uint256 gcAmount, uint256 equity);
    event Contributed(uint256 equityAmount);

    modifier onlyProxy() {
        require(msg.sender == proxy, "proxy");
        _;
    }

    constructor(address gc_, address founder_) {
        require(gc_ != address(0) && founder_ != address(0), "zero");
        gcShare = GCShare(gc_);
        founder = founder_;
        proxy = founder_;
        quote = ONE;
        inventory = TOTAL_SUPPLY;
    }

    /// @dev 服务公司地址部署时固定，不可变更。
    function setProxy(address) external pure {
        revert("fixed");
    }

    function outstandingGcc() public view returns (uint256) {
        return TOTAL_SUPPLY - inventory;
    }

    function equityGap() public view returns (uint256) {
        uint256 debt = outstandingGcc();
        if (gcEquity >= debt) return 0;
        return debt - gcEquity;
    }

    function stakeCapacity() public pure returns (uint256) {
        return 0;
    }

    function gcProfitOf(address) public pure returns (uint256) {
        return 0;
    }

    function _maybeRaiseQuote() internal {
        uint256 out = outstandingGcc();
        if (out == 0) return;
        uint256 backing = (gcEquity * ONE) / out;
        if (backing > quote) quote = backing;
    }

    /// @notice 平台激活：从 GC 库存按当前单价转出 gcAmount，并按 gcAmount × quote 冲入股本。
    function activate(address to, uint256 gcAmount) external onlyProxy {
        require(to != address(0) && gcAmount > 0, "amount");
        require(inventory >= gcAmount, "inventory");
        uint256 equity = (gcAmount * quote) / ONE;
        inventory -= gcAmount;
        gcEquity += equity;
        require(gcShare.transfer(to, gcAmount), "gc");
        _maybeRaiseQuote();
        emit Activated(to, gcAmount, equity);
    }

    /// @notice 平台向股本入账（不增发 GC、不动库存），用于既有增长策略；
    /// 只有 proxy 可调用，且不涉及任何币的转账。
    function contribute(uint256 equityAmount) external onlyProxy {
        require(equityAmount > 0, "amount");
        gcEquity += equityAmount;
        _maybeRaiseQuote();
        emit Contributed(equityAmount);
    }
}
