// Loads data/scope-data.json — the single place to add or edit products,
// wilayas, and study cases. Friendly field names are normalized here into
// the engine's Calibration/Policy shapes; omitted fields get defaults.

import raw from "../data/scope-data.json";
import type { Lang } from "./i18n";
import type { Calibration, CommodityPreset, Policy, WilayaInput } from "./types";

export type LocalizedText = Partial<Record<Lang, string>>;

export function pickText(text: LocalizedText, lang: Lang): string {
  return text[lang] || text.en || text.fr || text.ar || "";
}

export interface RawAdvanced {
  alpha?: number;
  beta?: number;
  delta?: number;
  kappa?: number;
}

export interface RawProduct {
  id: string;
  name: LocalizedText;
  price: number;
  quantity: number;
  cost: number;
  demand_sensitivity?: number;
  supply_sensitivity?: number;
  markup?: number;
  ceiling?: number;
  producer_ceiling?: number;
  subsidy?: number;
  stock_release?: number;
  advanced?: RawAdvanced;
}

export interface RawWilaya {
  id: string;
  name: LocalizedText;
  deficit: number;
  transport?: number;
  priority?: number;
}

export interface RawCase {
  id: string;
  product: string;
  date: LocalizedText;
  title: LocalizedText;
  body: LocalizedText;
  focus?: LocalizedText;
  facts?: { text: LocalizedText; status: string }[];
  calibration?: Partial<RawProduct>;
  policy?: {
    ceiling?: number | null;
    producer_ceiling?: number | null;
    subsidy?: number;
    stock_release?: number;
    monitoring?: number;
  };
}

export interface ScopeDataFile {
  _README: string[];
  products: RawProduct[];
  wilayas: RawWilaya[];
  cases: RawCase[];
}

export const DEFAULT_SCOPE_DATA = raw as ScopeDataFile;

function requireFields(entry: Record<string, unknown>, fields: string[], kind: string): void {
  for (const f of fields) {
    if (entry[f] === undefined || entry[f] === null || entry[f] === "") {
      throw new Error(`scope-data.json: ${kind} "${entry.id ?? "?"}" is missing required field "${f}"`);
    }
  }
}

function toCalibration(p: Partial<RawProduct>): Calibration {
  const adv = p.advanced ?? {};
  return {
    p0: p.price ?? 0,
    q0: p.quantity ?? 0,
    eps_d: p.demand_sensitivity ?? -0.4,
    eps_s: p.supply_sensitivity ?? 0.6,
    c0: p.cost ?? 0,
    m0: p.markup ?? 0.2,
    alpha: adv.alpha ?? 3,
    beta: adv.beta ?? 2,
    delta: adv.delta ?? 100,
    kappa: adv.kappa ?? 0.1,
  };
}

export interface StudyCase {
  id: string;
  productId: string;
  date: LocalizedText;
  title: LocalizedText;
  body: LocalizedText;
  focus?: LocalizedText;
  facts: { text: LocalizedText; status: string }[];
  calibration: Calibration;
  policy: Policy;
}

export function normalizeScopeData(data: ScopeDataFile): {
  commodities: CommodityPreset[];
  wilayas: WilayaInput[];
  cases: StudyCase[];
} {
  const commodities = data.products.map((p) => {
    requireFields(p as unknown as Record<string, unknown>, ["id", "name", "price", "quantity", "cost"], "product");
    return {
      id: p.id,
      calibration: toCalibration(p),
      suggested_retail_ceiling: p.ceiling ?? Math.round((p.price * 2) / 3),
      suggested_producer_ceiling: p.producer_ceiling ?? 0,
      suggested_subsidy: p.subsidy ?? 0,
      suggested_stock_release: p.stock_release ?? 0,
    };
  });
  const wilayas = data.wilayas.map((w) => {
    requireFields(w as unknown as Record<string, unknown>, ["id", "name", "deficit"], "wilaya");
    return { id: w.id, deficit: w.deficit, transport: w.transport ?? 10, priority: w.priority ?? 0.8 };
  });
  const cases = data.cases.map((c) => {
    requireFields(c as unknown as Record<string, unknown>, ["id", "product", "title", "date", "body"], "case");
    const product = data.products.find((p) => p.id === c.product);
    if (!product) {
      throw new Error(`scope-data.json: case "${c.id}" references unknown product "${c.product}"`);
    }
    const merged: RawProduct = { ...product, ...c.calibration, id: product.id, name: product.name };
    if (c.calibration?.advanced) {
      merged.advanced = { ...product.advanced, ...c.calibration.advanced };
    }
    const pol = c.policy ?? {};
    return {
      id: c.id,
      productId: c.product,
      date: c.date,
      title: c.title,
      body: c.body,
      focus: c.focus,
      facts: c.facts ?? [],
      calibration: toCalibration(merged),
      policy: {
        p_c_retail: pol.ceiling ?? null,
        p_c_producer: pol.producer_ceiling ?? null,
        subsidy: pol.subsidy ?? 0,
        stock_release: pol.stock_release ?? 0,
        mu: pol.monitoring ?? 0.5,
        c_stock: 0.05,
        c_enf: 200,
      },
    };
  });
  return { commodities, wilayas, cases };
}

export function validateScopeData(value: unknown): string[] {
  if (!value || typeof value !== "object") return ["Data must be a JSON object."];
  const data = value as Partial<ScopeDataFile>;
  const errors: string[] = [];
  if (!Array.isArray(data.products) || data.products.length === 0) errors.push("At least one product is required.");
  if (!Array.isArray(data.wilayas)) errors.push("Wilayas must be a list.");
  if (!Array.isArray(data.cases)) errors.push("Cases must be a list.");
  if (errors.length > 0) return errors;

  const checkUniqueIds = (items: Array<{ id?: unknown }>, label: string, allowHyphen = false) => {
    const ids = new Set<string>();
    items.forEach((item, index) => {
      const id = typeof item?.id === "string" ? item.id.trim() : "";
      const validId = allowHyphen ? /^[a-zA-Z0-9_-]+$/.test(id) : /^[a-zA-Z0-9_]+$/.test(id);
      if (!validId) errors.push(`${label} ${index + 1}: ID must use letters, numbers${allowHyphen ? ", hyphens," : ","} or underscores.`);
      else if (ids.has(id)) errors.push(`${label} ID "${id}" is duplicated.`);
      ids.add(id);
    });
  };
  checkUniqueIds(data.products!, "Product");
  checkUniqueIds(data.wilayas!, "Wilaya");
  checkUniqueIds(data.cases!, "Case", true);

  const finite = (value: unknown): value is number => typeof value === "number" && Number.isFinite(value);
  const requiredNumbers = (record: Record<string, unknown>, fields: string[], label: string) => {
    for (const field of fields) {
      if (!finite(record[field])) errors.push(`${label}: ${field} must be a valid number.`);
    }
  };
  const optionalNumbers = (record: Record<string, unknown>, fields: string[], label: string) => {
    for (const field of fields) {
      if (record[field] !== undefined && record[field] !== null && !finite(record[field])) {
        errors.push(`${label}: ${field} must be a valid number.`);
      }
    }
  };
  const checkRange = (record: Record<string, unknown>, field: string, label: string, min: number, max = Infinity) => {
    const number = record[field];
    if (finite(number) && (number < min || number > max)) {
      errors.push(`${label}: ${field} must be between ${min} and ${max === Infinity ? "∞" : max}.`);
    }
  };
  const localizedText = (value: unknown) =>
    !!value && typeof value === "object" && ["en", "fr", "ar"].some((key) => {
      const text = (value as Record<string, unknown>)[key];
      return typeof text === "string" && text.trim().length > 0;
    });
  const productIds = new Set(data.products!.map((p) => p.id));

  data.products!.forEach((product, index) => {
    const label = `Product ${index + 1}`;
    if (!localizedText(product.name)) errors.push(`${label}: add a name in at least one language.`);
    requiredNumbers(product as unknown as Record<string, unknown>, ["price", "quantity", "cost"], label);
    const values = product as unknown as Record<string, unknown>;
    optionalNumbers(values, [
      "demand_sensitivity", "supply_sensitivity", "markup", "ceiling", "producer_ceiling", "subsidy", "stock_release",
    ], label);
    checkRange(values, "price", label, Number.MIN_VALUE);
    checkRange(values, "quantity", label, Number.MIN_VALUE);
    checkRange(values, "cost", label, 0);
    if (values.demand_sensitivity !== undefined) checkRange(values, "demand_sensitivity", label, -Infinity, -Number.MIN_VALUE);
    if (values.supply_sensitivity !== undefined) checkRange(values, "supply_sensitivity", label, Number.MIN_VALUE);
    for (const field of ["markup", "ceiling", "producer_ceiling", "subsidy", "stock_release"]) {
      checkRange(values, field, label, 0);
    }
    if (product.advanced) {
      const advanced = product.advanced as unknown as Record<string, unknown>;
      optionalNumbers(advanced, ["alpha", "beta", "delta", "kappa"], label);
      for (const field of ["alpha", "beta", "delta", "kappa"]) checkRange(advanced, field, label, 0);
    }
  });
  data.wilayas!.forEach((wilaya, index) => {
    const label = `Wilaya ${index + 1}`;
    if (!localizedText(wilaya.name)) errors.push(`${label}: add a name in at least one language.`);
    const values = wilaya as unknown as Record<string, unknown>;
    requiredNumbers(values, ["deficit"], label);
    optionalNumbers(values, ["transport", "priority"], label);
    checkRange(values, "deficit", label, 0);
    checkRange(values, "transport", label, 0);
    checkRange(values, "priority", label, 0, 1);
  });
  data.cases!.forEach((study, index) => {
    const label = `Case ${index + 1}`;
    if (!productIds.has(study.product)) errors.push(`${label}: select an existing product.`);
    for (const field of ["date", "title", "body"] as const) {
      if (!localizedText(study[field])) errors.push(`${label}: add ${field} in at least one language.`);
    }
    study.facts?.forEach((fact, factIndex) => {
      if (!localizedText(fact.text)) errors.push(`${label}, fact ${factIndex + 1}: add text in at least one language.`);
      if (fact.status !== "verified" && fact.status !== "press") {
        errors.push(`${label}, fact ${factIndex + 1}: status must be verified or press.`);
      }
    });
    const calibration = study.calibration as Record<string, unknown> | undefined;
    if (calibration) {
      optionalNumbers(calibration, [
        "price", "quantity", "cost", "demand_sensitivity", "supply_sensitivity", "markup",
        "ceiling", "producer_ceiling", "subsidy", "stock_release",
      ], label);
      checkRange(calibration, "price", label, Number.MIN_VALUE);
      checkRange(calibration, "quantity", label, Number.MIN_VALUE);
      checkRange(calibration, "cost", label, 0);
      if (calibration.demand_sensitivity !== undefined) checkRange(calibration, "demand_sensitivity", label, -Infinity, -Number.MIN_VALUE);
      if (calibration.supply_sensitivity !== undefined) checkRange(calibration, "supply_sensitivity", label, Number.MIN_VALUE);
      for (const field of ["markup", "ceiling", "producer_ceiling", "subsidy", "stock_release"]) {
        checkRange(calibration, field, label, 0);
      }
      if (calibration.advanced && typeof calibration.advanced === "object") {
        const advanced = calibration.advanced as Record<string, unknown>;
        optionalNumbers(advanced, ["alpha", "beta", "delta", "kappa"], label);
        for (const field of ["alpha", "beta", "delta", "kappa"]) checkRange(advanced, field, label, 0);
      }
    }
    const policy = study.policy as Record<string, unknown> | undefined;
    if (policy) {
      optionalNumbers(policy, ["ceiling", "producer_ceiling", "subsidy", "stock_release", "monitoring"], label);
      for (const field of ["ceiling", "producer_ceiling", "subsidy", "stock_release"]) checkRange(policy, field, label, 0);
      checkRange(policy, "monitoring", label, 0, 1);
    }
  });
  return errors;
}

export function cloneScopeData(data: ScopeDataFile): ScopeDataFile {
  return JSON.parse(JSON.stringify(data)) as ScopeDataFile;
}

export function productName(id: string, lang: Lang, data: ScopeDataFile = DEFAULT_SCOPE_DATA): string {
  const p = data.products.find((x) => x.id === id);
  return p ? pickText(p.name, lang) || id : id;
}

export function wilayaName(id: string, lang: Lang, data: ScopeDataFile = DEFAULT_SCOPE_DATA): string {
  const w = data.wilayas.find((x) => x.id === id);
  return w ? pickText(w.name, lang) || id : id;
}

const defaults = normalizeScopeData(DEFAULT_SCOPE_DATA);
export const COMMODITY_PRESETS: CommodityPreset[] = defaults.commodities;
export const DEFAULT_WILAYAS: WilayaInput[] = defaults.wilayas;
export const CASES: StudyCase[] = defaults.cases;