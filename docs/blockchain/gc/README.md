# GC 合约（共识份额）

> 本目录是 GC 合约的**唯一源码副本**。部署工程 `D:\workspace\trc\contracts` 只读这里编译，不再保留 `src/GC*.sol` 的副本；换机器/换目录时以本文件记录的路径为准。

## 1. 文件

| 文件 | 作用 |
|---|---|
| `contracts/GCShare.sol` | GC份额，固定总量 2 亿枚，6 位小数，TRC20，无增发 |
| `contracts/GCExchange.sol` | GC库存、有符号总股本、单价、平台激活、股本入账、GC 兑出为 RMB |

**GCUSDT 已删除**。本目录不再有 `GCUSDT.sol`，也没有 `GCProjectCatalog/GCDocument/GCLedger` 的旧全量合约；新部署只有 `GCShare + GCExchange` 两个合约。

## 2. 充值激活：无任何第三方币

```solidity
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
```

- 平台把用户支付的金额（人民币，或 USDT × 7 折算成人民币）按当前 `quote` 换成 `gcAmount = 金额 / quote`；
- 合约直接从 **GC 总库存**转出 `gcAmount` 给用户；
- 同时 `gcEquity += gcAmount × quote`，即按当前单价冲入股本；
- 全程没有 GCUSDT、USDT 或任何第三方币的链上转账；
- `GCExchange` 不再有 `usdt` 字段，也没有 `deposit` / `onUsdtReceived` / 买卖 / 质押 / 分润 等旧函数；当前对外函数是 `activate`、`contribute`、`mintRmb`、`redeem`。

### 单价增长策略

`quote` 由构造函数传入，部署时传 `1e6`（1 GC份额 = 1 元）。`_maybeRaiseQuote()` 仅在 `outstandingGcc > 0` 且 `gcEquity > 0` 时计算：

```text
backing = uint256(gcEquity) * ONE / outstandingGcc
if backing > quote: quote = backing
```

`outstandingGcc = TOTAL_SUPPLY - inventory`。平台激活时 `gcEquity` 与 `outstandingGcc` 同比例增加，不会凭空抬高单价；需要抬价时调 `contribute(equityAmount)`（仅 proxy，纯股本入账，不动库存、不转账任何币）。

### 兑出

`gcEquity` 为 `int256`，允许为负。持币用户先 `GCShare.approve(GCExchange, gcAmount)`，再调用 `GCExchange.redeem(gcAmount)`：

- GC份额从用户转回交易所库存，`inventory += gcAmount`；
- `rmbAmount = gcAmount * quote / 1e6`，`gcEquity -= int256(rmbAmount)`（不检查余额是否充足）；
- 同一笔交易内调用现金账户 RMB 合约 `mint(msg.sender, rmbAmount)`；RMB 合约 owner 为 GCExchange，精度 6 位；
- 平台仍可通过 `mintRmb(to, value)`（仅 proxy）发放 RMB。

### 部署

- 节点：TRC v4.4，`http://127.0.0.1:8790`，`chain_id=7001`。
- 部署脚本：`D:\workspace\trc\contracts\deploy_v4.py`。
- 产物：`D:\workspace\trc\contracts\build\deployments-v4.json`。
- 顺序：`GCShare` → `GCExchange(gc, founder, rmb, inventory, equity, quote)` → `GCShare.transfer(exchange, TOTAL)`。
- 构造参数 `rmb` 为现金账户 RMB 合约（6 位小数），其 owner 须为 GCExchange；`mintRmb` 与 `redeem` 都调用它的 `mint`。
- 不再部署 GCUSDT，不再调用 `setExchange`。

当前开发部署：

| 合约 | DID | 别名 |
|---|---|---|
| GCShare | `did:trc:zQmVeErDVoc5Mro4GTEGL7oQYNFgZxyD7HBqpseRvi9r2aA` | `0x1191204290eec5434871a4a89827a8a6d061eb4a` |
| GCExchange | `did:trc:zQmetqSb7srZ2psp1wURsMfnky3ePZvV8KsfCnD3fDNn2Z2` | `0x2ac78d769eef094a49bad70c899bb62effdcc83b` |

## 3. 贡献点（Contribution Point）

> 状态：**规格已定，合约待更新**。产业内消费暂不实现；本文是后续合约与账本实现的依据。

### 3.1 产生

1. **质押时长**：按 GC 质押的月数/周期累计；质押越久，贡献点越多。
2. **产业内消费**：用户在产业内消费后产生贡献点；**暂不实现**，后续接入消费订单/发票/回执后按消费金额和类别发放。

贡献点不是 GC 份额，不是可自由转让的结算币；它是行为贡献的计量对象。

### 3.2 使用：转给社区资产，物不可再用

贡献点每次使用时：

- 把对应贡献点**转给社区资产**地址；
- 通用共识社区资产也**上链**，作为接收方；
- 接收的是“物”（对象/条目），该物在转移后标记为 **used**，不能再次使用；
- 效果类似销毁：贡献点离开用户账户，进入社区资产后不再流通，只能在社区资产账本中作为已使用对象留痕。

建议的链上模型（待实现）：

```text
GCContribution (对象型)
  mint(user, objectId, amount, reason)
  use(objectId, communityAsset)
    require(owner == user)
    require(!used[objectId])
    transfer object -> communityAsset
    used[objectId] = true
    emit ContributionUsed(objectId, user, communityAsset)
```

- `reason` 可以是 `STAKING_DURATION` / `INDUSTRY_CONSUMPTION`；
- `communityAsset` 是社区资产地址；通用共识社区资产必须在链上登记；
- `used=true` 后不可再 `use`，满足“转给物、物不能再使用”；
- 贡献点产生与使用都要进入平台账本，便于和 GC 分润账本对账。

### 3.3 合约更新清单

当前 `GCExchange`/`GCShare` **没有**贡献点实现。后续更新：

- [ ] 新增 `GCContribution`（对象型贡献点，含 `mint/use/used`）；
- [ ] 或在平台账本增加贡献点条目类型、社区资产接收字段、`used` 状态；
- [ ] 增加社区资产地址注册/校验（通用共识社区资产上链）；
- [ ] 质押时长产生贡献点：与平台质押记录联动；
- [ ] 产业内消费产生贡献点：消费订单回调（暂不实现）；
- [ ] 前后端账本展示、结算与对账。

## 4. GC 分润

GC 分润不走结算币，按 `pm_demand_partner_dividend` 账本条目结算：

- 条目状态 `pending` / `settled`；
- 账户“待结算分红”= 该用户 pending 金额合计；
- 点击结算：该用户当前所有 pending 条目一次性置 `settled`，生成结算单号和系统代签；
- 结算后待结算余额为 0；已结算条目仍保留在总账。

## 5. 目录约定

- 合约源码：`D:\workspace\modulepub.github.io\docs\blockchain\gc\contracts`
- 编译/部署：`D:\workspace\trc\contracts`（`compile.mjs` 已指向本目录，`deploy_v4.py` 使用 `build/` 产物）
- 换机器/换目录：先确认本路径；找不到时问询，不要另建副本。
