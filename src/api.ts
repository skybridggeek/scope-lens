// IPC layer: uses the Rust backend inside Tauri, and the mirrored
// TypeScript engine when running in a plain browser (dev preview).

import { invoke } from "@tauri-apps/api/core";
import * as local from "./engine";
import type {
  Calibration,
  CommodityPreset,
  OptimizationResult,
  Outcome,
  Policy,
  ScenarioResult,
  SensitivityRow,
  WilayaInput,
} from "./types";
import { DEFAULT_SCOPE_DATA, type ScopeDataFile } from "./data";

const inTauri = typeof window !== "undefined" && "__TAURI_INTERNALS__" in window;

async function ipc<T>(cmd: string, args?: Record<string, unknown>, fallback?: () => T | Promise<T>): Promise<T> {
  if (inTauri) return invoke<T>(cmd, args);
  if (fallback) return fallback();
  throw new Error(`No fallback for ${cmd} outside Tauri`);
}

export const api = {
  loadScopeData: async (): Promise<ScopeDataFile> => {
    const contents = await ipc<string>("load_scope_data", undefined, () => {
      const saved = window.localStorage.getItem("scope-lens.scope-data");
      return saved ?? JSON.stringify(DEFAULT_SCOPE_DATA);
    });
    return JSON.parse(contents) as ScopeDataFile;
  },
  saveScopeData: (data: ScopeDataFile) =>
    ipc<void>("save_scope_data", { contents: JSON.stringify(data, null, 2) }, () => {
      window.localStorage.setItem("scope-lens.scope-data", JSON.stringify(data));
    }),
  getCommodities: () =>
    ipc<CommodityPreset[]>("get_commodities", undefined, () => local.COMMODITY_PRESETS),
  runSimulation: (calibration: Calibration, policy: Policy) =>
    ipc<Outcome>("run_simulation", { calibration, policy }, () => local.simulate(calibration, policy)),
  compareScenarios: (calibration: Calibration, policy: Policy) =>
    ipc<ScenarioResult[]>("compare_scenarios", { calibration, policy }, () =>
      local.compareScenarios(calibration, policy),
    ),
  sensitivity: (calibration: Calibration, policy: Policy) =>
    ipc<SensitivityRow[]>("sensitivity", { calibration, policy }, () =>
      local.sensitivity(calibration, policy),
    ),
  getWilayas: () => ipc<WilayaInput[]>("get_wilayas", undefined, () => local.DEFAULT_WILAYAS),
  optimizeWilayas: (totalStock: number, wilayas: WilayaInput[]) =>
    ipc<OptimizationResult>("optimize_wilayas", { totalStock, wilayas }, () =>
      local.optimize(totalStock, wilayas),
    ),
};
