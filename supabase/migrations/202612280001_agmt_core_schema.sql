-- AGMT isolated trading database. Apply only to the dedicated AGMT Supabase project.
create extension if not exists pgcrypto;

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create type public.market_side as enum ('buy','sell');
create type public.signal_status as enum ('draft','pending_approval','approved','rejected','expired','cancelled','executed');
create type public.approval_status as enum ('pending','approved','rejected','expired','cancelled');
create type public.order_status as enum ('proposed','queued','submitted','accepted','partially_filled','filled','cancelled','rejected','failed');
create type public.agent_status as enum ('started','completed','failed');

create table public.agent_runs (
  id uuid primary key default gen_random_uuid(),
  agent_name text not null,
  run_status public.agent_status not null default 'started',
  symbol text not null default 'XAUUSD',
  timeframe text,
  input_ref jsonb not null default '{}'::jsonb,
  output_summary jsonb not null default '{}'::jsonb,
  error_text text,
  started_at timestamptz not null default now(),
  finished_at timestamptz
);

create table public.market_ticks (
  id bigint generated always as identity primary key,
  source text not null,
  symbol text not null,
  bid numeric(20,8),
  ask numeric(20,8),
  last_price numeric(20,8),
  source_time timestamptz not null,
  received_at timestamptz not null default now(),
  raw jsonb not null default '{}'::jsonb,
  unique(source, symbol, source_time)
);
create index market_ticks_symbol_time_idx on public.market_ticks(symbol, source_time desc);

create table public.market_candles (
  id bigint generated always as identity primary key,
  source text not null,
  symbol text not null,
  timeframe text not null,
  candle_time timestamptz not null,
  open numeric(20,8) not null,
  high numeric(20,8) not null,
  low numeric(20,8) not null,
  close numeric(20,8) not null,
  volume numeric(24,8),
  complete boolean not null default false,
  received_at timestamptz not null default now(),
  unique(source, symbol, timeframe, candle_time),
  check (high >= greatest(open, close, low)),
  check (low <= least(open, close, high))
);
create index market_candles_lookup_idx on public.market_candles(symbol, timeframe, candle_time desc);

create table public.order_blocks (
  id uuid primary key default gen_random_uuid(),
  symbol text not null,
  timeframe text not null,
  side public.market_side not null,
  zone_low numeric(20,8) not null,
  zone_high numeric(20,8) not null,
  detected_at timestamptz not null,
  source_candle_time timestamptz,
  detection_method text not null,
  strength_score numeric(6,3),
  mitigated_at timestamptz,
  invalidated_at timestamptz,
  status text not null default 'active' check (status in ('active','mitigated','invalidated')),
  evidence jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  check (zone_high > zone_low)
);
create index order_blocks_active_idx on public.order_blocks(symbol, timeframe, status, detected_at desc);

-- Broker-reported DOM only. No synthetic or inferred depth levels are permitted.
create table public.order_book_snapshots (
  id bigint generated always as identity primary key,
  broker text not null,
  account_environment text not null check (account_environment in ('demo','live','unknown')),
  symbol text not null,
  available boolean not null,
  unavailable_reason text,
  source_time timestamptz,
  received_at timestamptz not null default now(),
  bids jsonb not null default '[]'::jsonb,
  asks jsonb not null default '[]'::jsonb,
  raw jsonb not null default '{}'::jsonb,
  check (available or (jsonb_array_length(bids) = 0 and jsonb_array_length(asks) = 0))
);
create index order_book_symbol_time_idx on public.order_book_snapshots(symbol, received_at desc);

create table public.agent_findings (
  id uuid primary key default gen_random_uuid(),
  run_id uuid not null references public.agent_runs(id) on delete cascade,
  agent_name text not null,
  finding_type text not null,
  symbol text not null,
  timeframe text,
  confidence numeric(6,3),
  finding jsonb not null,
  created_at timestamptz not null default now()
);
create index agent_findings_run_idx on public.agent_findings(run_id, created_at);

create table public.trading_signals (
  id uuid primary key default gen_random_uuid(),
  run_id uuid references public.agent_runs(id),
  symbol text not null,
  side public.market_side not null,
  entry_price numeric(20,8),
  stop_loss numeric(20,8),
  take_profit jsonb not null default '[]'::jsonb,
  risk_reward numeric(12,4),
  confidence numeric(6,3),
  rationale jsonb not null default '{}'::jsonb,
  status public.signal_status not null default 'draft',
  created_at timestamptz not null default now(),
  expires_at timestamptz
);
create index trading_signals_status_idx on public.trading_signals(status, created_at desc);

create table public.trade_approvals (
  id uuid primary key default gen_random_uuid(),
  signal_id uuid not null references public.trading_signals(id),
  status public.approval_status not null default 'pending',
  requested_at timestamptz not null default now(),
  expires_at timestamptz not null,
  decided_at timestamptz,
  decided_by uuid references auth.users(id),
  decision_note text,
  idempotency_key text not null unique
);
create index trade_approvals_pending_idx on public.trade_approvals(status, expires_at);

create table public.trade_orders (
  id uuid primary key default gen_random_uuid(),
  signal_id uuid references public.trading_signals(id),
  approval_id uuid references public.trade_approvals(id),
  broker text not null default 'Exness',
  platform text not null default 'MT5',
  environment text not null check (environment in ('paper','demo','live')),
  symbol text not null,
  side public.market_side not null,
  order_type text not null,
  volume numeric(20,8) not null check (volume > 0),
  requested_price numeric(20,8),
  stop_loss numeric(20,8),
  take_profit jsonb not null default '[]'::jsonb,
  status public.order_status not null default 'proposed',
  broker_ticket text,
  broker_response jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (environment <> 'live' or approval_id is not null)
);
create index trade_orders_status_idx on public.trade_orders(status, created_at desc);

create table public.positions (
  id uuid primary key default gen_random_uuid(),
  broker text not null,
  environment text not null check (environment in ('paper','demo','live')),
  broker_ticket text not null,
  symbol text not null,
  side public.market_side not null,
  volume numeric(20,8) not null,
  open_price numeric(20,8) not null,
  current_price numeric(20,8),
  stop_loss numeric(20,8),
  take_profit jsonb not null default '[]'::jsonb,
  unrealized_pnl numeric(20,8),
  opened_at timestamptz not null,
  closed_at timestamptz,
  raw jsonb not null default '{}'::jsonb,
  unique(broker, environment, broker_ticket)
);

create table public.risk_limits (
  id uuid primary key default gen_random_uuid(),
  scope text not null check (scope in ('global','account','symbol','strategy')),
  scope_key text not null default 'default',
  max_risk_per_trade numeric(12,6),
  max_daily_loss numeric(20,8),
  max_open_positions integer,
  max_lot_size numeric(20,8),
  enabled boolean not null default true,
  updated_at timestamptz not null default now(),
  unique(scope, scope_key)
);

create table public.risk_events (
  id uuid primary key default gen_random_uuid(),
  order_id uuid references public.trade_orders(id),
  event_type text not null,
  severity text not null check (severity in ('info','warning','critical')),
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table public.audit_logs (
  id bigint generated always as identity primary key,
  actor_type text not null,
  actor_id text,
  action text not null,
  resource_type text not null,
  resource_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- User-facing access is read-only by default; all writes flow through trusted server services.
alter table public.agent_runs enable row level security;
alter table public.market_ticks enable row level security;
alter table public.market_candles enable row level security;
alter table public.order_blocks enable row level security;
alter table public.order_book_snapshots enable row level security;
alter table public.agent_findings enable row level security;
alter table public.trading_signals enable row level security;
alter table public.trade_approvals enable row level security;
alter table public.trade_orders enable row level security;
alter table public.positions enable row level security;
alter table public.risk_limits enable row level security;
alter table public.risk_events enable row level security;
alter table public.audit_logs enable row level security;

-- Authenticated users may inspect market analysis and signals. No client write policies.
create policy "authenticated read agent runs" on public.agent_runs for select to authenticated using (true);
create policy "authenticated read market ticks" on public.market_ticks for select to authenticated using (true);
create policy "authenticated read market candles" on public.market_candles for select to authenticated using (true);
create policy "authenticated read order blocks" on public.order_blocks for select to authenticated using (true);
create policy "authenticated read order book snapshots" on public.order_book_snapshots for select to authenticated using (true);
create policy "authenticated read agent findings" on public.agent_findings for select to authenticated using (true);
create policy "authenticated read signals" on public.trading_signals for select to authenticated using (true);

-- No anon access. Explicit grants are required for Data API exposure.
revoke all on all tables in schema public from anon;
revoke all on all sequences in schema public from anon;
grant usage on schema public to authenticated;
grant select on public.agent_runs, public.market_ticks, public.market_candles,
  public.order_blocks, public.order_book_snapshots, public.agent_findings,
  public.trading_signals to authenticated;
