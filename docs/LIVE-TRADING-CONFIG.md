# AGMT Live Trading Configuration

Status: configured, but LIVE EXECUTION DISABLED.

- Mode: AI signals + manual approval + execution after approval.
- Initial instrument: XAUUSD only.
- Proposed risk per trade: 1% of account equity, subject to independent risk validation and user confirmation on each trade.
- Broker/platform target: Exness MT5.
- Execution environment sequence: Paper Trading -> MT5 Demo -> Live.
- Live activation gate: secure infrastructure and secret handling verified; authentication and RLS verified; risk engine and kill switch tested; MT5 Demo order lifecycle tested; audit trail verified; user explicitly activates Live mode.
- Approval gate: each live order requires a fresh, authenticated, unexpired, single-use human approval linked to the exact order intent. No approval means no order.
- Agent permissions: agents may analyze and propose; they may not directly place, modify, or close real-money orders.
- Data integrity: use timestamped broker/provider data with source provenance. Never fabricate XAUUSD order-book depth; if broker DOM is unavailable, mark it unavailable.
- Risk controls: enforce max per-trade risk, daily loss cap, max exposure, lot-size cap, stale-data rejection, duplicate-order protection, and emergency kill switch. The 1% figure is a proposed ceiling, not an instruction to risk 1% on every trade.
- Project isolation: AGMT uses its own Supabase project and secrets. Never connect JAWAAF Global Mobility's database, credentials, tables, or deployment.

Do not enable live execution or claim it is operational until all activation gates are completed and the user gives explicit activation approval.
