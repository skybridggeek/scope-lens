import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from "react";
import { api } from "../api";
import {
  cloneScopeData,
  DEFAULT_SCOPE_DATA,
  normalizeScopeData,
  validateScopeData,
  type ScopeDataFile,
} from "../data";
import type { Lang } from "../i18n";

interface ScopeDataContextValue {
  data: ScopeDataFile;
  commodities: ReturnType<typeof normalizeScopeData>["commodities"];
  wilayas: ReturnType<typeof normalizeScopeData>["wilayas"];
  cases: ReturnType<typeof normalizeScopeData>["cases"];
  loading: boolean;
  loadError: string | null;
  saveData: (data: ScopeDataFile) => Promise<void>;
  productName: (id: string, lang: Lang) => string;
  wilayaName: (id: string, lang: Lang) => string;
}

const ScopeDataContext = createContext<ScopeDataContextValue | null>(null);

export function ScopeDataProvider({ children }: { children: ReactNode }) {
  const [data, setData] = useState<ScopeDataFile>(DEFAULT_SCOPE_DATA);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    api.loadScopeData().then((loaded) => {
      const errors = validateScopeData(loaded);
      if (errors.length > 0) throw new Error(errors.join("\n"));
      if (active) setData(loaded);
    }).catch((error: unknown) => {
      if (active) setLoadError(error instanceof Error ? error.message : String(error));
    }).finally(() => {
      if (active) setLoading(false);
    });
    return () => {
      active = false;
    };
  }, []);

  const saveData = useCallback(async (next: ScopeDataFile) => {
    const errors = validateScopeData(next);
    if (errors.length > 0) throw new Error(errors.join("\n"));
    await api.saveScopeData(next);
    setData(cloneScopeData(next));
    setLoadError(null);
  }, []);

  const normalized = useMemo(() => normalizeScopeData(data), [data]);
  const value = useMemo<ScopeDataContextValue>(() => ({
    data,
    commodities: normalized.commodities,
    wilayas: normalized.wilayas,
    cases: normalized.cases,
    loading,
    loadError,
    saveData,
    productName: (id, lang) => {
      const product = data.products.find((item) => item.id === id);
      return product ? product.name[lang] || product.name.en || product.name.fr || product.name.ar || id : id;
    },
    wilayaName: (id, lang) => {
      const wilaya = data.wilayas.find((item) => item.id === id);
      return wilaya ? wilaya.name[lang] || wilaya.name.en || wilaya.name.fr || wilaya.name.ar || id : id;
    },
  }), [data, normalized, loading, loadError, saveData]);

  return <ScopeDataContext.Provider value={value}>{children}</ScopeDataContext.Provider>;
}

export function useScopeData(): ScopeDataContextValue {
  const context = useContext(ScopeDataContext);
  if (!context) throw new Error("useScopeData must be used within ScopeDataProvider");
  return context;
}
