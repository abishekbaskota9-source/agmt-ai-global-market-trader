/**
 * Dependency-free market analytics.
 * Input candles must already be validated and ordered oldest-to-newest.
 * This module does not fetch or invent market prices.
 */
export type OHLCV = {
  time: number; // Unix milliseconds
  open: number;
  high: number;
  low: number;
  close: number;
  volume: number;
};

export function validateOHLCV(rows: OHLCV[]): { valid: OHLCV[]; errors: string[] } {
  const errors: string[] = [];
  const valid: OHLCV[] = [];
  let previousTime = -Infinity;
  rows.forEach((c, i) => {
    const values = [c.time, c.open, c.high, c.low, c.close, c.volume];
    if (!values.every(Number.isFinite)) { errors.push(`row ${i}: non-finite field`); return; }
    if (c.time <= previousTime) { errors.push(`row ${i}: timestamps must be strictly increasing`); return; }
    if (c.volume < 0) { errors.push(`row ${i}: negative volume`); return; }
    if (c.high < Math.max(c.open, c.close, c.low) || c.low > Math.min(c.open, c.close, c.high)) {
      errors.push(`row ${i}: invalid OHLC range`); return;
    }
    previousTime = c.time;
    valid.push(c);
  });
  return { valid, errors };
}

export function sma(values: number[], period: number): Array<number | null> {
  if (!Number.isInteger(period) || period < 1) throw new Error("period must be a positive integer");
  return values.map((_, i) => {
    if (i + 1 < period) return null;
    const window = values.slice(i + 1 - period, i + 1);
    if (!window.every(Number.isFinite)) return null;
    return window.reduce((a, b) => a + b, 0) / period;
  });
}

export function ema(values: number[], period: number): Array<number | null> {
  if (!Number.isInteger(period) || period < 1) throw new Error("period must be a positive integer");
  const out: Array<number | null> = Array(values.length).fill(null);
  const alpha = 2 / (period + 1);
  let seed: number[] = [];
  let previous: number | null = null;
  for (let i = 0; i < values.length; i++) {
    const value = values[i];
    if (!Number.isFinite(value)) { seed = []; previous = null; continue; }
    if (previous === null) {
      seed.push(value);
      if (seed.length === period) {
        previous = seed.reduce((a, b) => a + b, 0) / period;
        out[i] = previous;
      }
    } else {
      previous = value * alpha + previous * (1 - alpha);
      out[i] = previous;
    }
  }
  return out;
}

export function rsi(values: number[], period = 14): Array<number | null> {
  if (!Number.isInteger(period) || period < 1) throw new Error("period must be a positive integer");
  const out: Array<number | null> = Array(values.length).fill(null);
  if (values.length <= period) return out;
  let gains = 0, losses = 0;
  for (let i = 1; i <= period; i++) {
    const d = values[i] - values[i - 1];
    gains += Math.max(d, 0); losses += Math.max(-d, 0);
  }
  let avgGain = gains / period, avgLoss = losses / period;
  const score = () => avgLoss === 0 ? (avgGain === 0 ? 50 : 100) : 100 - 100 / (1 + avgGain / avgLoss);
  out[period] = score();
  for (let i = period + 1; i < values.length; i++) {
    const d = values[i] - values[i - 1];
    avgGain = (avgGain * (period - 1) + Math.max(d, 0)) / period;
    avgLoss = (avgLoss * (period - 1) + Math.max(-d, 0)) / period;
    out[i] = score();
  }
  return out;
}

export function macd(values: number[], fast = 12, slow = 26, signal = 9) {
  if (fast >= slow) throw new Error("fast period must be less than slow period");
  const fastEma = ema(values, fast), slowEma = ema(values, slow);
  const line = values.map((_, i) => fastEma[i] === null || slowEma[i] === null ? null : fastEma[i]! - slowEma[i]!);
  const compact = line.map(v => v ?? NaN);
  const signalLine = ema(compact, signal);
  const histogram = line.map((v, i) => v === null || signalLine[i] === null ? null : v - signalLine[i]!);
  return { line, signal: signalLine, histogram };
}

export function bollinger(values: number[], period = 20, deviations = 2) {
  if (deviations <= 0) throw new Error("deviations must be positive");
  const middle = sma(values, period);
  const upper: Array<number | null> = [], lower: Array<number | null> = [];
  values.forEach((_, i) => {
    const m = middle[i];
    if (m === null) { upper.push(null); lower.push(null); return; }
    const w = values.slice(i + 1 - period, i + 1);
    const variance = w.reduce((s, x) => s + (x - m) ** 2, 0) / period;
    const sd = Math.sqrt(variance);
    upper.push(m + deviations * sd); lower.push(m - deviations * sd);
  });
  return { middle, upper, lower };
}

export function atr(candles: OHLCV[], period = 14): Array<number | null> {
  if (!Number.isInteger(period) || period < 1) throw new Error("period must be a positive integer");
  const tr = candles.map((c, i) => i === 0 ? c.high - c.low : Math.max(
    c.high - c.low,
    Math.abs(c.high - candles[i - 1].close),
    Math.abs(c.low - candles[i - 1].close)
  ));
  return ema(tr, period).map((v, i) => i < period - 1 ? null : v);
}
