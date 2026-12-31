// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./GCShare.sol";

interface IRedeemToken {
    function mint(address to, uint256 value) external;
}

/// @title GCExchange
/// @notice GC份额 / 股本 / 质押 / 分润 的唯一链上账本（v3）。
///
/// - activate：平台从库存按当前单价转出 GC 份额，同额冲入 GC 股本；
/// - contributeProfit(P)：利润净额 P 的 1/3 冲入 GC 股本；2/3 按当前在押 GC 占比如实记入
///   各质押人的链上可领分润；没有质押人时 2/3 也进股本池。本金币仍是平台自有记账单位
///   （1e6 = 1 元），不涉及任何第三方结算币；
/// - stake(amount, months)：用户先向本合约 approve GCShare，再由本合约 transferFrom 锁仓；
/// - unstake(id)：到期后由合约把 GC 份额退回原地址；永久质押（months = 0）不可解押；
/// - claimProfit：把链上可领分润铸成等额 RMB（PartnerToken，6 位小数）到本人现金账户。
/// - contribute(equityAmount)：保留的纯股本入账入口（仅 proxy），不参与 GC 分润记账。
contract GCExchange {
    uint256 public constant TOTAL_SUPPLY = 200_000_000 * 1e6;
    uint256 internal constant ONE = 1e6;
    /// @dev 1 分钱 = 10_000（1e6 精度）；利润的三分之一按分向下取整，和平台利润报表一致。
    uint256 internal constant CENT = 10_000;
    uint256 internal constant MONTH_SECONDS = 30 days;

    GCShare public gcShare;
    /// @notice 现金账户链上 RMB（PartnerToken，6 位小数）；owner 应为 GCExchange。
    IRedeemToken public rmbToken;
    address public founder;
    address public proxy;

    uint256 public inventory;
    /// @dev 总股本。兑出按当前价列支，允许小于 0（有符号）。
    int256 public gcEquity;
    /// @dev 链上可领分润合计（各族地址 gcProfitOf 之和）；领取后减少。
    uint256 public gcProfit;
    /// @dev 当前在押 GC 份额合计；stake / unstake 同步变动。
    uint256 public totalStaked;
    /// @dev 1 GC份额最小单位对应多少 RMB 最小单位（1e6 = 1 元/份）。
    uint256 public quote;

    /// @dev 累计利润入项金额（含已分给质押人与进股本池的部分）。
    uint256 public totalProfit;
    /// @dev 累计已领取分润。
    uint256 public totalProfitClaimed;
    uint256 public nextStakeId = 1;

    struct StakePosition {
        address owner;
        uint256 amount;
        uint256 months;
        uint256 start;
        uint256 end;
        bool active;
    }

    mapping(uint256 => StakePosition) private _stakePositions;
    mapping(address => uint256[]) private _stakeIds;
    mapping(address => uint256) public stakedOf;
    address[] private _stakers;
    mapping(address => bool) private _stakerSeen;
    mapping(address => uint256) private _claimableProfit;

    event Activated(address indexed to, uint256 gcAmount, uint256 equity);
    event Contributed(uint256 equityAmount);
    event Redeemed(address indexed from, uint256 gcAmount, uint256 rmbAmount);
    event RmbMinted(address indexed to, uint256 amount);

    event Staked(address indexed owner, uint256 indexed id, uint256 amount,
                 uint256 months, uint256 start, uint256 end);
    event Unstaked(address indexed owner, uint256 indexed id, uint256 amount);
    event ProfitContributed(uint256 profitAmount, uint256 equityPart, uint256 stakePart,
                            uint256 distributed, uint256 totalStaked);
    event ProfitClaimed(address indexed account, uint256 amount);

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

    /// @notice 纯股本入账（不增发 GC、不动库存）；仅 proxy。新利润请走 contributeProfit。
    function contribute(uint256 equityAmount) external onlyProxy {
        require(equityAmount > 0, "amount");
        gcEquity += int256(equityAmount);
        _maybeRaiseQuote();
        emit Contributed(equityAmount);
    }

    /// @notice 利润净额入项：1/3 进股本池，2/3 按当前在押 GC 占比记入质押人链上可领分润；
    /// 没有质押人时 2/3 也进股本池。链上按 6 位精度向下取整，分配尾差计入股本池。
    function contributeProfit(uint256 profitAmount) external onlyProxy {
        require(profitAmount > 0, "amount");
        uint256 equityPart = (profitAmount / 3 / CENT) * CENT;
        uint256 stakePart = profitAmount - equityPart;
        gcEquity += int256(equityPart);
        uint256 distributed = 0;
        if (totalStaked == 0) {
            gcEquity += int256(stakePart);
        }
        else {
            uint256 n = _stakers.length;
            for (uint256 i = 0; i < n; i++) {
                address account = _stakers[i];
                uint256 stake = stakedOf[account];
                if (stake == 0) continue;
                uint256 share = (stakePart * stake) / totalStaked;
                if (share > 0) {
                    _claimableProfit[account] += share;
                    distributed += share;
                }
            }
            gcProfit += distributed;
            uint256 dust = stakePart - distributed;
            if (dust > 0) gcEquity += int256(dust);
        }
        totalProfit += profitAmount;
        _maybeRaiseQuote();
        emit ProfitContributed(profitAmount, equityPart, stakePart, distributed, totalStaked);
    }

    /// @notice 链上可领分润（份额 1e6 = 1 元）。
    function gcProfitOf(address account) external view returns (uint256) {
        return _claimableProfit[account];
    }

    /// @notice 领取自己的全部分润，铸成等额 RMB 到本人现金账户。
    function claimProfit() external returns (uint256 amount) {
        amount = _claimableProfit[msg.sender];
        require(amount > 0, "profit");
        _claimableProfit[msg.sender] = 0;
        gcProfit -= amount;
        totalProfitClaimed += amount;
        rmbToken.mint(msg.sender, amount);
        emit ProfitClaimed(msg.sender, amount);
    }

    /// @notice 质押 GC 份额（先 approve 本合约）：months 为 3 / 6 / 12 / 24 / 48 或 0=永久。
    function stake(uint256 amount, uint256 months) external returns (uint256 id) {
        require(amount > 0, "amount");
        require(months == 0 || months == 3 || months == 6 || months == 12
                || months == 24 || months == 48, "months");
        require(gcShare.transferFrom(msg.sender, address(this), amount), "gc");
        uint256 start = block.timestamp;
        uint256 end = months == 0 ? 0 : start + months * MONTH_SECONDS;
        id = nextStakeId++;
        _stakePositions[id] = StakePosition(msg.sender, amount, months, start, end, true);
        _stakeIds[msg.sender].push(id);
        if (!_stakerSeen[msg.sender]) {
            _stakerSeen[msg.sender] = true;
            _stakers.push(msg.sender);
        }
        stakedOf[msg.sender] += amount;
        totalStaked += amount;
        emit Staked(msg.sender, id, amount, months, start, end);
    }

    /// @notice 到期解押：把该仓位 GC 份额退回原地址；永久质押不可解押。
    function unstake(uint256 id) external {
        StakePosition storage position = _stakePositions[id];
        require(position.owner == msg.sender, "owner");
        require(position.active, "inactive");
        require(position.months != 0, "permanent");
        require(position.end <= block.timestamp, "locked");
        position.active = false;
        stakedOf[msg.sender] -= position.amount;
        totalStaked -= position.amount;
        require(gcShare.transfer(msg.sender, position.amount), "gc");
        emit Unstaked(msg.sender, id, position.amount);
    }

    function stakePositionCount(address owner) external view returns (uint256) {
        return _stakeIds[owner].length;
    }

    function stakePositionIdOf(address owner, uint256 index) external view returns (uint256) {
        return _stakeIds[owner][index];
    }

    function stakePosition(uint256 id) external view returns (address owner, uint256 amount,
            uint256 months, uint256 start, uint256 end, bool active) {
        StakePosition storage position = _stakePositions[id];
        return (position.owner, position.amount, position.months, position.start,
                position.end, position.active);
    }

    function stakerCount() external view returns (uint256) {
        return _stakers.length;
    }

    function stakerAt(uint256 index) external view returns (address) {
        return _stakers[index];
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
