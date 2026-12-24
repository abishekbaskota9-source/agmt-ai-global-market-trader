# agmt-ai-global-market-trader
## Finance & market analytics (free-first)

- `lib/finance/analytics.ts`: pure TypeScript OHLCV validation, SMA, EMA, RSI, MACD, Bollinger Bands and ATR helpers.
- `lib/finance/risk.ts`: position sizing from explicitly supplied broker-verified contract/volume specifications.
- `docs/FINANCE_FINTECH_EXPANSION_PLAN.md`: data-source policy, manual approval controls and implementation sequence.

These are reusable calculation modules, not a live market-data connection. They do not fetch prices, provide trading signals or place orders. Validate inputs and broker specifications before use. Live execution remains out of scope until a separately reviewed, user-approved integration exists.
