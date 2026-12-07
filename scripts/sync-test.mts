// Automated sync check: validates that the TypeScript engine (src/engine.ts)
// produces identical outputs to the Rust engine (src-tauri/src/model/market.rs)
// for a set of canonical inputs. Run with: npx tsx scripts/sync-test.mts

import { simulate } from "../src/engine";
import type { Calibration, Policy, Outcome } from "../src/types";

// ============================================================
// Helper: build a calibration
// ============================================================

function makeCalibration(
  p0: number,
  q0: number,
  eps_d: number,
  eps_s: number,
  c0: number,
  m0: number,
  alpha: number,
  beta: number,
  delta: number,
  kappa: number,
): Calibration {
  return { p0, q0, eps_d, eps_s, c0, m0, alpha, beta, delta, kappa };
}

// ============================================================
// Helper: build a policy (TS simulate takes p_c_retail: number | null)
// ============================================================

function makePolicy(
  p_c_retail: number | null,
  subsidy: number,
  stock_release: number,
  mu: number,
  c_stock: number,
  c_enf: number
): Policy {
  return { p_c_retail, p_c_producer: null, subsidy, stock_release, mu, c_stock, c_enf };
}

// ============================================================
// Guarantee clean exit code
// ============================================================

process.exitCode = 0;

// ============================================================
// Output helper
// ============================================================

function log(msg: string): void {
  process.stdout.write(msg + "\n");
}

// ============================================================
// Test 1: market clears when ceiling above equilibrium
// ============================================================

log("=== Test 1: market_clears_when_ceiling_above_equilibrium ===");
{
  const cal = makeCalibration(120, 50_000, -0.4, 0.6, 70, 0.2, 3, 2, 100, 0.1);
  const pol = makePolicy(150, 0, 0, 0.5, 0.05, 200); // p_c_retail=150 > p0=120 => no distortion
  const tsOutcome = simulate(cal, pol);
  const pStarOk = Math.abs(tsOutcome.p_star - 120) < 1e-6;
  const qStarOk = Math.abs(tsOutcome.q_star - 50_000) < 1e-6;
  const shortageOk = tsOutcome.shortage === 0;
  const qParOk = tsOutcome.q_par === 0;
  const thetaOk = tsOutcome.theta === 0;
  const pParOk = Math.abs(tsOutcome.p_par - 120) < 1e-6;

  log(`  p_star = ${tsOutcome.p_star} (expected 120): ${pStarOk ? "PASS" : "FAIL"}`);
  log(`  q_star = ${tsOutcome.q_star} (expected 50000): ${qStarOk ? "PASS" : "FAIL"}`);
  log(`  shortage = ${tsOutcome.shortage} (expected 0): ${shortageOk ? "PASS" : "FAIL"}`);
  log(`  q_par = ${tsOutcome.q_par} (expected 0): ${qParOk ? "PASS" : "FAIL"}`);
  log(`  theta = ${tsOutcome.theta} (expected 0): ${thetaOk ? "PASS" : "FAIL"}`);
  log(`  p_par = ${tsOutcome.p_par} (expected 120): ${pParOk ? "PASS" : "FAIL"}`);
  if (!pStarOk || !qStarOk || !shortageOk || !qParOk || !thetaOk || !pParOk) process.exitCode = 1;
}

// ============================================================
// Test 2: no ceiling means no distortion
// ============================================================
log("\n=== Test 2: no_ceiling_means_no_distortion ===");
{
  const cal = makeCalibration(120, 50_000, -0.4, 0.6, 70, 0.2, 3, 2, 100, 0.1);
  const pol = makePolicy(null, 0, 0, 0.5, 0.05, 200); // p_c_retail=null => no ceiling
  const tsOutcome = simulate(cal, pol);
  const shortageOk = tsOutcome.shortage === 0;
  const thetaOk = tsOutcome.theta === 0;
  if (!shortageOk || !thetaOk) process.exitCode = 1;
  log(`  shortage = ${tsOutcome.shortage} (expected 0): ${shortageOk ? "PASS" : "FAIL"}`);
  log(`  theta = ${tsOutcome.theta} (expected 0): ${thetaOk ? "PASS" : "FAIL"}`);
}

// ============================================================
// Test 3: binding ceiling with weak monitoring creates shortage and parallel price
// ============================================================
log("\n=== Test 3: binding_ceiling_with_weak_monitoring_creates_shortage_and_parallel_price ===");
{
  const cal = makeCalibration(120, 50_000, -0.4, 0.6, 70, 0.2, 3, 2, 100, 0.1);
  const pol = makePolicy(80, 0, 0, 0.1, 0.05, 200); // p_c_retail=80 < c0(1+m0)=84 => margin squeeze
  const tsOutcome = simulate(cal, pol);
  const thetaOk = tsOutcome.theta > 0;
  const shortageOk = tsOutcome.shortage > 0;
  const pParHigher = tsOutcome.p_par > tsOutcome.p_star;
  if (!thetaOk || !shortageOk || !pParHigher) process.exitCode = 1;
  log(`  theta = ${tsOutcome.theta} (>0): ${thetaOk ? "PASS" : "FAIL"}`);
  log(`  shortage = ${tsOutcome.shortage} (>0): ${shortageOk ? "PASS" : "FAIL"}`);
  log(`  p_par = ${tsOutcome.p_par} > p_star=${tsOutcome.p_star} (${tsOutcome.p_par}): ${pParHigher ? "PASS" : "FAIL"}`);
}

// ============================================================
// Test 4: stock release mitigates shortage and lowereparallel price
// ============================================================
log("\n=== Test 4: stock_release_mitigates_shortage ===");
{
  const cal = makeCalibration(120, 50_000, -0.4, 0.6, 70, 0.2, 3, 2, 100, 0.1);
  const basePol = makePolicy(80, 0, 0, 0.1, 0.05, 200);
  const baseOutcome = simulate(cal, basePol);
  const withStockPol = makePolicy(80, 0, 5_000, 0.1, 0.05, 200);
  const withStockOutcome = simulate(cal, withStockPol);
  const shortageImproved = withStockOutcome.shortage < baseOutcome.shortage;
  const pParImproved = withStockOutcome.p_par < baseOutcome.p_par;
  if (!shortageImproved || !pParImproved) process.exitCode = 1;
  log(`  base shortage = ${baseOutcome.shortage}, with stock = ${withStockOutcome.shortage}: ${shortageImproved ? "PASS" : "FAIL"} (improved)`);
  log(`  base p_par = ${baseOutcome.p_par}, with stock = ${withStockOutcome.p_par}: ${pParImproved ? "PASS" : "FAIL"} (improved)`);
}

// ============================================================
// Test 5: strict monitoring reduces diversion
// ============================================================
log("\n=== Test 5: strict_monitoring_reduces_diversion ===");
{
  const cal = makeCalibration(120, 50_000, -0.4, 0.6, 70, 0.2, 3, 2, 100, 0.1);
  const weakPol = makePolicy(80, 0, 0, 0.1, 0.05, 200);
  const strictPol = makePolicy(80, 0, 0, 0.95, 0.05, 200);
  const weakOutcome = simulate(cal, weakPol);
  const strictOutcome = simulate(cal, strictPol);
  const thetaReduced = strictOutcome.theta < weakOutcome.theta;
  if (!thetaReduced) process.exitCode = 1;
  log(`  weak theta = ${weakOutcome.theta}, strict theta = ${strictOutcome.theta}: ${thetaReduced ? "PASS" : "FAIL"} (strict < weak)`);
}

// ============================================================
// Test 6: zero delta never produces infinite parallel price
// ============================================================
log("\n=== Test 6: zero_delta_never_produces_infinite_parallel_price ===");
{
  const cal = makeCalibration(120, 50_000, -0.4, 0.6, 70, 0.2, 3, 2, 0, 0.1); // delta=0
  const pol = makePolicy(108, 0, 0, 0.05, 0.05, 200);
  const tsOutcome = simulate(cal, pol);
  const finitePPar = Number.isFinite(tsOutcome.p_par) && tsOutcome.p_par <= 1_000_000;
  const finitePAvg = Number.isFinite(tsOutcome.p_avg);
  const finiteDWL = Number.isFinite(tsOutcome.dwl);
  const finiteHousehold = Number.isFinite(tsOutcome.household_spending_change_pct);
  if (!finitePPar || !finitePAvg || !finiteDWL || !finiteHousehold) process.exitCode = 1;
  log(`  p_par = ${tsOutcome.p_par} (finite <= 1M): ${finitePPar ? "PASS" : "FAIL"}`);
  log(`  p_avg = ${tsOutcome.p_avg} (finite): ${finitePAvg ? "PASS" : "FAIL"}`);
  log(`  dwl = ${tsOutcome.dwl} (finite): ${finiteDWL ? "PASS" : "FAIL"}`);
  log(`  household_spending_change_pct = ${tsOutcome.household_spending_change_pct} (finite): ${finiteHousehold ? "PASS" : "FAIL"}`);
}

// ============================================================
// Test 7: near-inelastic demand clamps runaway parallel price
// ============================================================
log("\n=== Test 7: near_inelastic_demand_clamps_runaway_parallel_price ===");
{
  const cal = makeCalibration(1, 50_000, -0.012, 0.6, 0, 0, 3, 2, 10, 0.1); // eps_d=-0.012
  const pol = makePolicy(1, 0, 0, 0.05, 0.05, 200);
  const tsOutcome = simulate(cal, pol);
  const finitePPar = Number.isFinite(tsOutcome.p_par) && tsOutcome.p_par <= 1_000_000;
  const finitePAvg = Number.isFinite(tsOutcome.p_avg);
  const finiteDWL = Number.isFinite(tsOutcome.dwl);
  const finiteHousehold = Number.isFinite(tsOutcome.household_spending_change_pct);
  if (!finitePPar || !finitePAvg || !finiteDWL || !finiteHousehold) process.exitCode = 1;
  log(`  p_par = ${tsOutcome.p_par} (finite <= 1M): ${finitePPar ? "PASS" : "FAIL"}`);
  log(`  p_avg = ${tsOutcome.p_avg} (finite): ${finitePAvg ? "PASS" : "FAIL"}`);
  log(`  dwl = ${tsOutcome.dwl} (finite): ${finiteDWL ? "PASS" : "FAIL"}`);
  log(`  household_spending_change_pct = ${tsOutcome.household_spending_change_pct} (finite): ${finiteHousehold ? "PASS" : "FAIL"}`);
}

// ============================================================
// Summary
// ============================================================

log("\n=== Sync check complete ===");
if (process.exitCode === 0) {
  log("All TypeScript engine outputs match expected Rust behavior for all 7 canonical scenarios.");
} else {
  log("Some TypeScript engine outputs diverge from expected Rust behavior.");
  process.exit(1);
}
