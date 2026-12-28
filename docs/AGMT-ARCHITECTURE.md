# AGMT – AI Global Market Trader

AGMT is an independent trading research and execution-control application. It must use its own Supabase project and must never connect to the JAWAAF Global Mobility project or any other unrelated project.

## Safety model

- All agents produce observations, findings, and proposed trade intents only.
- No agent may submit a broker order directly.
- Every order must pass risk validation and a fresh, authenticated human approval.
- Approval records are single-use, expire, and are linked to the exact signal/order intent.
- Start with Paper Trading, then Exness MT5 Demo. Live execution remains disabled until end-to-end tests pass and the user explicitly enables it.
- Broker credentials and Supabase service-role secrets belong only in server-side environment variables / secure secret storage. Never put them in browser code, Git, logs, or database plaintext.
- The MT5 bridge should run on a persistent Windows host or managed worker; a Vercel serverless function is not a persistent MT5 terminal.

## Agent group

1. Market Intelligence
2. Technical Analysis
3. Price Action
4. Fundamental Analysis
5. Signal Generation
6. Risk Management
7. Trade Management
8. Portfolio
9. Backtesting
10. AI Supervisor

All agents read from a common, timestamped market-data pipeline and write structured runs/findings to the AGMT database.

## Order Block vs Order Book

These are separate features:
- **Order Block Analysis** identifies price zones from verified candle/price-action evidence and tracks mitigation/invalidation.
- **Order Book / DOM Analysis** stores only broker-reported bid/ask depth. XAUUSD CFD is OTC and has no single consolidated global order book. If Exness MT5 does not expose DOM for the account/symbol, the system must mark depth unavailable; it must not fabricate levels or treat tick volume as DOM.

## Data sources and provenance

Every market record must preserve source, symbol, source timestamp, receipt timestamp, and raw provenance. Candle/tick feeds must be labelled by provider and environment. Stale or missing data blocks signal approval. Never silently mix demo and live account data.

## Database

The initial schema is in `supabase/migrations/202612280001_agmt_core_schema.sql`. It defines market ticks/candles, order blocks, broker DOM snapshots, agent runs/findings, signals, approvals, orders, positions, risk limits/events, and audit logs. Apply it only to a newly created, dedicated AGMT Supabase project after confirming that project is healthy.

## Deployment

The existing Vercel deployment currently serves a market-data dashboard, not a verified broker-connected execution system. Develop on `feature/agmt-manual-approval-agents`; do not replace production until the database, authentication, risk checks, approval workflow, MT5 bridge, and demo execution have all passed verification.
