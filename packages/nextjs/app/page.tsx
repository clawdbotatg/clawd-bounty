"use client";

import { useState, useEffect } from "react";
import { Address } from "@scaffold-ui/components";
import type { NextPage } from "next";
import { formatUnits, parseUnits } from "viem";
import { useAccount } from "wagmi";
import {
  useScaffoldReadContract,
  useScaffoldWriteContract,
  useScaffoldEventHistory,
} from "~~/hooks/scaffold-eth";

const CLAWD_TOKEN = "0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07";
const BOUNTY_ADDRESS = "0x3797710f9ff1FA1Cf0Bf014581e4651845d75530";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const statusLabel = (s: number) => ["🟢 Open", "🟡 Claimed", "✅ Completed", "❌ Cancelled"][s] || "Unknown";

const Home: NextPage = () => {
  const { address } = useAccount();
  const [showCreate, setShowCreate] = useState(false);
  const [title, setTitle] = useState("");
  const [description, setDescription] = useState("");
  const [amount, setAmount] = useState("");
  const [isCreating, setIsCreating] = useState(false);
  const [isApproving, setIsApproving] = useState(false);
  const [claimingId, setClaimingId] = useState<number | null>(null);
  const [clawdPrice, setClawdPrice] = useState(0);

  const { data: nextBountyId } = useScaffoldReadContract({ contractName: "CLAWDBounty", functionName: "nextBountyId" });
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDBounty", functionName: "totalBurned" });
  const { data: totalPaid } = useScaffoldReadContract({ contractName: "CLAWDBounty", functionName: "totalPaid" });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, BOUNTY_ADDRESS] });

  const { writeContractAsync: writeBounty } = useScaffoldWriteContract("CLAWDBounty");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");

  const { data: createEvents } = useScaffoldEventHistory({
    contractName: "CLAWDBounty", eventName: "BountyCreated", fromBlock: 0n, watch: true,
  });

  useEffect(() => {
    const f = async () => {
      try {
        const r = await fetch(`https://api.dexscreener.com/latest/dex/tokens/${CLAWD_TOKEN}`);
        const d = await r.json();
        if (d.pairs?.[0]) setClawdPrice(parseFloat(d.pairs[0].priceUsd || "0"));
      } catch {}
    };
    f();
    const i = setInterval(f, 60000);
    return () => clearInterval(i);
  }, []);

  const amtBigInt = amount ? parseUnits(amount, 18) : 0n;
  const needsApproval = amtBigInt > 0n && (!allowance || allowance < amtBigInt);

  const handleApprove = async () => {
    setIsApproving(true);
    try { await writeClawd({ functionName: "approve", args: [BOUNTY_ADDRESS, amtBigInt * 10n] }); }
    catch (e) { console.error(e); } finally { setIsApproving(false); }
  };

  const handleCreate = async () => {
    if (!title.trim() || !amount) return;
    setIsCreating(true);
    try {
      await writeBounty({ functionName: "createBounty", args: [amtBigInt, title.trim(), description.trim()] });
      setTitle(""); setDescription(""); setAmount(""); setShowCreate(false);
    } catch (e) { console.error(e); } finally { setIsCreating(false); }
  };

  const handleClaim = async (id: number) => {
    setClaimingId(id);
    try { await writeBounty({ functionName: "claimBounty", args: [BigInt(id)] }); }
    catch (e) { console.error(e); } finally { setClaimingId(null); }
  };

  const toUsd = (v: bigint | undefined) => {
    if (!v || !clawdPrice) return "";
    return `~$${(parseFloat(formatUnits(v, 18)) * clawdPrice).toFixed(2)}`;
  };

  const bountyList = (createEvents || []).map(e => ({
    id: Number(e.args.id || 0),
    creator: e.args.creator,
    amount: e.args.amount || 0n,
    title: e.args.title || "",
  })).reverse();

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-3xl">
        <div className="text-center mb-8">
          <h1 className="text-4xl font-bold mb-2">🎯 CLAWD Bounty Board</h1>
          <p className="opacity-60">Post bounties. Fund with CLAWD. 5% burned on completion.</p>
        </div>

        <div className="flex justify-between items-center mb-6 text-sm opacity-60">
          <div className="flex gap-4">
            <span>📋 {nextBountyId?.toString() || "0"} bounties</span>
            <span>🔥 {formatClawd(totalBurned)} burned</span>
            <span>💰 {formatClawd(totalPaid)} paid</span>
          </div>
        </div>

        {address && !showCreate && (
          <button className="btn btn-primary w-full mb-6" onClick={() => setShowCreate(true)}>+ Post Bounty</button>
        )}

        {showCreate && (
          <div className="bg-base-200 rounded-2xl p-6 mb-6">
            <h2 className="text-lg font-bold mb-4">New Bounty</h2>
            <input className="input input-bordered w-full mb-3" placeholder="Title (max 100)" value={title} onChange={e => setTitle(e.target.value)} maxLength={100} />
            <textarea className="textarea textarea-bordered w-full mb-3" placeholder="Description (optional, max 500)" value={description} onChange={e => setDescription(e.target.value)} maxLength={500} rows={3} />
            <input className="input input-bordered w-full mb-3" type="number" placeholder="Reward (CLAWD)" value={amount} onChange={e => setAmount(e.target.value)} />
            {amtBigInt > 0n && <p className="text-xs opacity-40 mb-3">Worker gets 95% ({formatClawd(amtBigInt - amtBigInt * 500n / 10000n)}), 5% burned ({formatClawd(amtBigInt * 500n / 10000n)})</p>}
            <div className="flex gap-2">
              {needsApproval ? (
                <button className="btn btn-primary flex-1" disabled={isApproving} onClick={handleApprove}>{isApproving ? "Approving..." : "Approve"}</button>
              ) : (
                <button className="btn btn-primary flex-1" disabled={isCreating || !title || !amount} onClick={handleCreate}>{isCreating ? "Creating..." : "Post Bounty"}</button>
              )}
              <button className="btn btn-ghost" onClick={() => setShowCreate(false)}>Cancel</button>
            </div>
          </div>
        )}

        {bountyList.length === 0 ? (
          <div className="bg-base-200 rounded-2xl p-12 text-center opacity-40">
            <p className="text-4xl mb-2">🎯</p>
            <p>No bounties yet. Be the first!</p>
          </div>
        ) : (
          <div className="space-y-4">
            {bountyList.map(b => (
              <div key={b.id} className="bg-base-200 rounded-2xl p-5">
                <div className="flex justify-between items-start mb-2">
                  <h3 className="font-bold text-lg">{b.title}</h3>
                  <span className="badge badge-ghost">#{b.id}</span>
                </div>
                <div className="flex items-center gap-2 text-sm opacity-60 mb-3">
                  <span>by</span> <Address address={b.creator} />
                </div>
                <div className="flex justify-between items-center">
                  <div>
                    <span className="text-xl font-bold text-primary">{formatClawd(b.amount)}</span>
                    <span className="text-sm opacity-60 ml-2">CLAWD reward</span>
                    {b.amount > 0n && clawdPrice > 0 && <span className="text-xs opacity-40 ml-2">({toUsd(b.amount)})</span>}
                  </div>
                  {address && address !== b.creator && (
                    <button className="btn btn-primary btn-sm" disabled={claimingId === b.id} onClick={() => handleClaim(b.id)}>
                      {claimingId === b.id ? "Claiming..." : "Claim"}
                    </button>
                  )}
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
};

export default Home;
