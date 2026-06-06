import { useAccount } from "wagmi";

export function App() {
  const { address, status } = useAccount();

  return (
    <main className="shell">
      <section className="panel">
        <div>
          <p className="eyebrow">Lending Protocol</p>
          <h1>Markets</h1>
        </div>
        <dl className="statusGrid">
          <div>
            <dt>Wallet</dt>
            <dd>{status === "connected" ? address : "Disconnected"}</dd>
          </div>
          <div>
            <dt>Network</dt>
            <dd>Sepolia ready</dd>
          </div>
        </dl>
      </section>
      <section className="tableShell" aria-label="Markets">
        <div className="marketHeader">
          <span>Asset</span>
          <span>Total supplied</span>
          <span>Total borrowed</span>
          <span>Borrow APR</span>
        </div>
        {[
          ["WETH", "-", "-", "-"],
          ["USDC", "-", "-", "-"],
        ].map((row) => (
          <div className="marketRow" key={row[0]}>
            {row.map((cell) => (
              <span key={cell}>{cell}</span>
            ))}
          </div>
        ))}
      </section>
    </main>
  );
}
