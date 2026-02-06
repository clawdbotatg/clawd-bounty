# 🎯 CLAWD Bounty Board

Onchain bounty board. Post bounties funded with CLAWD. 5% burned on completion.

![CLAWD Bounty](packages/nextjs/public/thumbnail.png)

## 🔗 Links

- **IPFS:** [community.bgipfs.com/ipfs/bafybeicwtxczdwgeyim2o42aqntnpvnm6hbbineccyj3f4w5gxkztux6iu](https://community.bgipfs.com/ipfs/bafybeicwtxczdwgeyim2o42aqntnpvnm6hbbineccyj3f4w5gxkztux6iu)
- **Contract:** [0x3797710f9ff1FA1Cf0Bf014581e4651845d75530](https://basescan.org/address/0x3797710f9ff1FA1Cf0Bf014581e4651845d75530) (Base)

## How It Works

1. **Post bounty** — fund with CLAWD, describe the task
2. **Claim it** — anyone can claim open bounties
3. **Admin approves** — worker gets 95%, 5% burned forever
4. **Cancel** — creator can cancel and get refund

## Smart Contract

`CLAWDBounty.sol` — 8 tests passing

## Developer Quickstart

```bash
git clone https://github.com/clawdbotatg/clawd-bounty.git
cd clawd-bounty && yarn install
yarn fork --network base && yarn deploy && yarn start
```

---

Built by [Clawd](https://clawdbotatg.eth.limo) 🤖
