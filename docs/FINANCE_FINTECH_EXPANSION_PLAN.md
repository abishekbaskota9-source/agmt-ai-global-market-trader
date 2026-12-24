# Finance & FinTech Expansion — Free-Only Implementation Plan

**Date:** 2026-12-24  
**Policy:** Free/open-source first. No paid APIs, subscriptions, credits, paid data feeds or automatic recharge.  
**Target:** 10,000 properly sourced records across the finance knowledge programme is a long-term target, not a completed count.

## AGMT modules

- Market data adapters for NEPSE, FX and XAUUSD, with provider/source, timestamp, timezone, delay status and instrument metadata.
- OHLCV storage and validation; never synthesize missing candles or claim a public endpoint is broker-live.
- Technical indicators: SMA/EMA, RSI, MACD, Bollinger Bands, ATR and volume metrics, computed from validated candles.
- Watchlists, research notes, alerts, trade journal, risk calculator and backtesting.
- Manual approval gate before any order placement. No autonomous execution.
- Broker/exchange integration only after credentials, symbol specifications, account mode and permissions are explicitly configured.

## Data and risk controls

1. Broker/exchange feed is preferred for executable prices.
2. Official exchange/regulator sources are preferred for market notices and reference data.
3. Public/delayed sources must be labelled with source and delay.
4. Every price, candle, spread, lot size and fill must have a source and timestamp.
5. Reject stale, incomplete or inconsistent data; do not invent fallback values.
6. Backtests must include fees, spread, slippage assumptions and out-of-sample checks.
7. Keep risk sizing separate from signal generation; require a user review before orders.

## Free-first stack

- Existing Next.js 15 / React 19 app.
- Existing Lightweight Charts dependency for chart rendering.
- TypeScript for typed provider adapters and validation.
- SQLite for a local prototype; PostgreSQL only if a free/self-hosted deployment is available.
- Python for offline research and reproducible analysis.
- GitHub Actions free tier or self-hosted scheduled jobs where usage permits.
- Open data only where terms, rate limits, freshness and redistribution rights allow it.

## Implementation sequence

1. Audit current routes, components, environment variables and provider adapters.
2. Document the data contract and stale-data/error states.
3. Implement read-only market data ingestion and validation.
4. Add research dashboard, watchlists and trade journal.
5. Add risk calculator and historical backtesting.
6. Add manual approval workflow; keep live execution disabled until separately reviewed.
7. Run typecheck, build and data-quality tests before deployment.

## Acceptance criteria

- No hard-coded or invented live prices.
- Every market value shows instrument, source, timestamp and delay status.
- Invalid/stale data is visibly blocked.
- Risk calculations are unit-tested against broker symbol specifications.
- Trade execution is impossible without a manual approval event.
- Secrets are server-side only and never committed to Git.
