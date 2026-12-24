/**
 * Generic position sizing from broker-verified contract specifications.
 * Never assume a lot size, tick value or contract size for an instrument.
 */
export type RiskInput = {
  accountEquity: number;
  riskAmount: number;
  entryPrice: number;
  stopPrice: number;
  priceValuePerLot: number; // account-currency P/L for a 1.0 price move at 1.0 lot
  minVolume: number;
  maxVolume: number;
  volumeStep: number;
};

export type RiskResult = {
  volume: number;
  estimatedLossAtStop: number;
  riskAmount: number;
  stopDistance: number;
  riskPercent: number;
};

export function calculatePositionSize(input: RiskInput): RiskResult {
  const nums = Object.values(input);
  if (!nums.every(Number.isFinite)) throw new Error("All risk inputs must be finite numbers");
  if (input.accountEquity <= 0 || input.riskAmount <= 0) throw new Error("Equity and risk amount must be positive");
  if (input.riskAmount > input.accountEquity) throw new Error("Risk amount cannot exceed account equity");
  if (input.entryPrice <= 0 || input.stopPrice <= 0 || input.priceValuePerLot <= 0) throw new Error("Prices and price value must be positive");
  if (input.minVolume <= 0 || input.maxVolume < input.minVolume || input.volumeStep <= 0) throw new Error("Invalid broker volume constraints");
  const distance = Math.abs(input.entryPrice - input.stopPrice);
  if (distance === 0) throw new Error("Stop distance must be greater than zero");
  const raw = input.riskAmount / (distance * input.priceValuePerLot);
  const stepped = Math.floor((raw + 1e-12) / input.volumeStep) * input.volumeStep;
  const volume = Math.min(input.maxVolume, Number(stepped.toFixed(8)));
  if (volume < input.minVolume) throw new Error("Calculated volume is below broker minimum; reduce risk distance or review specifications");
  const estimatedLossAtStop = distance * input.priceValuePerLot * volume;
  return {
    volume,
    estimatedLossAtStop,
    riskAmount: input.riskAmount,
    stopDistance: distance,
    riskPercent: input.riskAmount / input.accountEquity * 100
  };
}
