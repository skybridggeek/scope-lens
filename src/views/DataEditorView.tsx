import { useEffect, useMemo, useRef, useState, type ChangeEvent, type ReactNode } from "react";
import { SectionTitle } from "../components/controls";
import { cloneScopeData, DEFAULT_SCOPE_DATA, validateScopeData, type RawCase, type RawProduct, type RawWilaya, type ScopeDataFile } from "../data";
import { useI18n, type Lang } from "../i18n";
import { useScopeData } from "../state/ScopeDataContext";

type DataTab = "products" | "wilayas" | "cases";
type AdvancedKey = "alpha" | "beta" | "delta" | "kappa";
const LANGS: Lang[] = ["en", "fr", "ar"];

function uniqueId(prefix: string, ids: string[]): string {
  let suffix = 1;
  while (ids.includes(`${prefix}_${suffix}`)) suffix += 1;
  return `${prefix}_${suffix}`;
}

function freshProduct(id: string): RawProduct {
  return {
    id,
    name: { en: "", fr: "", ar: "" },
    price: 1,
    quantity: 1,
    cost: 1,
  };
}

function freshWilaya(id: string): RawWilaya {
  return { id, name: { en: "", fr: "", ar: "" }, deficit: 0 };
}

function freshCase(id: string, product: string): RawCase {
  return {
    id,
    product,
    date: { en: "", fr: "", ar: "" },
    title: { en: "", fr: "", ar: "" },
    body: { en: "", fr: "", ar: "" },
    facts: [],
    policy: {},
  };
}

export default function DataEditorView() {
  const { t, lang } = useI18n();
  const { data, saveData, loading, loadError } = useScopeData();
  const [draft, setDraft] = useState<ScopeDataFile>(() => cloneScopeData(data));
  const [tab, setTab] = useState<DataTab>("products");
  const [selected, setSelected] = useState(0);
  const [saving, setSaving] = useState(false);
  const [saved, setSaved] = useState(false);
  const [actionError, setActionError] = useState("");
  const fileInput = useRef<HTMLInputElement>(null);

  const errors = useMemo(() => validateScopeData(draft), [draft]);
  const dirty = JSON.stringify(draft) !== JSON.stringify(data);
  useEffect(() => setDraft(cloneScopeData(data)), [data]);
  useEffect(() => {
    if (!dirty) return;
    const warnBeforeUnload = (event: BeforeUnloadEvent) => {
      event.preventDefault();
      event.returnValue = "";
    };
    window.addEventListener("beforeunload", warnBeforeUnload);
    return () => window.removeEventListener("beforeunload", warnBeforeUnload);
  }, [dirty]);

  const rows = draft[tab];
  const selectedIndex = rows.length > 0 ? Math.min(selected, rows.length - 1) : -1;
  const selectedProduct = tab === "products" ? draft.products[selectedIndex] : undefined;
  const selectedWilaya = tab === "wilayas" ? draft.wilayas[selectedIndex] : undefined;
  const selectedCase = tab === "cases" ? draft.cases[selectedIndex] : undefined;

  const updateProduct = (patch: Partial<RawProduct>) => {
    setDraft((current) => ({
      ...current,
      products: current.products.map((item, index) => index === selectedIndex ? { ...item, ...patch } : item),
    }));
    setSaved(false);
  };
  const updateWilaya = (patch: Partial<RawWilaya>) => {
    setDraft((current) => ({
      ...current,
      wilayas: current.wilayas.map((item, index) => index === selectedIndex ? { ...item, ...patch } : item),
    }));
    setSaved(false);
  };
  const updateCase = (patch: Partial<RawCase>) => {
    setDraft((current) => ({
      ...current,
      cases: current.cases.map((item, index) => index === selectedIndex ? { ...item, ...patch } : item),
    }));
    setSaved(false);
  };

  const updateProductAdvanced = (key: AdvancedKey, value: number | undefined) => {
    if (!selectedProduct) return;
    const advanced = { ...selectedProduct.advanced };
    if (value === undefined) delete advanced[key];
    else advanced[key] = value;
    updateProduct({ advanced: Object.keys(advanced).length > 0 ? advanced : undefined });
  };
  const updateCaseCalibration = (patch: Partial<RawProduct>) => {
    if (!selectedCase) return;
    updateCase({ calibration: { ...selectedCase.calibration, ...patch } });
  };
  const updateCaseAdvanced = (key: AdvancedKey, value: number | undefined) => {
    if (!selectedCase) return;
    const advanced = { ...selectedCase.calibration?.advanced };
    if (value === undefined) delete advanced[key];
    else advanced[key] = value;
    const calibration = { ...selectedCase.calibration };
    if (Object.keys(advanced).length > 0) calibration.advanced = advanced;
    else delete calibration.advanced;
    updateCase({ calibration });
  };

  const addItem = () => {
    if (tab === "products") {
      const id = uniqueId("product", draft.products.map((item) => item.id));
      setDraft((current) => ({ ...current, products: [...current.products, freshProduct(id)] }));
      setSelected(draft.products.length);
    } else if (tab === "wilayas") {
      const id = uniqueId("wilaya", draft.wilayas.map((item) => item.id));
      setDraft((current) => ({ ...current, wilayas: [...current.wilayas, freshWilaya(id)] }));
      setSelected(draft.wilayas.length);
    } else {
      const id = uniqueId("case", draft.cases.map((item) => item.id));
      setDraft((current) => ({ ...current, cases: [...current.cases, freshCase(id, draft.products[0]?.id ?? "")] }));
      setSelected(draft.cases.length);
    }
    setSaved(false);
    setActionError("");
  };

  const removeItem = () => {
    if (selectedIndex < 0) return;
    if (tab === "products") {
      const item = draft.products[selectedIndex];
      if (draft.products.length <= 1 || draft.cases.some((study) => study.product === item.id)) return;
      setDraft((current) => ({ ...current, products: current.products.filter((_, index) => index !== selectedIndex) }));
    } else if (tab === "wilayas") {
      setDraft((current) => ({ ...current, wilayas: current.wilayas.filter((_, index) => index !== selectedIndex) }));
    } else {
      setDraft((current) => ({ ...current, cases: current.cases.filter((_, index) => index !== selectedIndex) }));
    }
    setSelected(Math.max(0, selectedIndex - 1));
    setSaved(false);
  };

  const handleSave = async () => {
    if (errors.length > 0 || !dirty) return;
    setSaving(true);
    setActionError("");
    try {
      await saveData(draft);
      setSaved(true);
    } catch (error) {
      setActionError(error instanceof Error ? error.message : String(error));
    } finally {
      setSaving(false);
    }
  };

  const exportJson = () => {
    const blob = new Blob([JSON.stringify(draft, null, 2)], { type: "application/json" });
    const url = URL.createObjectURL(blob);
    const link = document.createElement("a");
    link.href = url;
    link.download = "scope-data.json";
    link.click();
    URL.revokeObjectURL(url);
  };

  const importJson = async (event: ChangeEvent<HTMLInputElement>) => {
    const file = event.target.files?.[0];
    event.target.value = "";
    if (!file) return;
    try {
      const imported = JSON.parse(await file.text()) as ScopeDataFile;
      const importErrors = validateScopeData(imported);
      if (importErrors.length > 0) throw new Error(importErrors.join("\n"));
      setDraft(cloneScopeData(imported));
      setSelected(0);
      setSaved(false);
      setActionError("");
    } catch (error) {
      setActionError(error instanceof Error ? error.message : String(error));
    }
  };

  const addLabel = t(`dataEditor.add${tab[0].toUpperCase()}${tab.slice(1)}`);
  const canRemove =
    selectedIndex >= 0 &&
    (tab !== "products" ||
      (draft.products.length > 1 && !draft.cases.some((study) => study.product === draft.products[selectedIndex].id)));

  return (
    <div className="p-6 space-y-4 max-w-[1500px] mx-auto">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <SectionTitle>{t("dataEditor.title")}</SectionTitle>
          <p className="text-sm text-slate2 max-w-3xl">{t("dataEditor.description")}</p>
        </div>
        <div className="flex flex-wrap items-center gap-2">
          <input ref={fileInput} type="file" accept=".json,application/json" className="hidden" onChange={importJson} />
          <button className="btn-ghost border border-hairline" onClick={() => { setDraft(cloneScopeData(DEFAULT_SCOPE_DATA)); setSelected(0); setSaved(false); }}>
            {t("dataEditor.restoreDefaults")}
          </button>
          <button className="btn-ghost border border-hairline" onClick={() => fileInput.current?.click()}>{t("dataEditor.import")}</button>
          <button className="btn-ghost border border-hairline" onClick={exportJson}>{t("dataEditor.export")}</button>
          {dirty && <span className="text-xs font-medium text-amber">{t("dataEditor.unsaved")}</span>}
          <button className="btn-primary disabled:opacity-50 disabled:cursor-not-allowed" onClick={handleSave} disabled={!dirty || errors.length > 0 || saving || loading}>
            {saving ? t("dataEditor.saving") : saved ? t("dataEditor.saved") : t("dataEditor.save")}
          </button>
        </div>
      </div>

      {loading && <Notice>{t("dataEditor.loading")}</Notice>}
      {loadError && <Notice tone="error">{`${t("dataEditor.loadError")}: ${loadError}`}</Notice>}
      {actionError && <Notice tone="error">{actionError}</Notice>}
      {errors.length > 0 && (
        <Notice tone="error">
          <div className="font-semibold mb-1">{t("dataEditor.validation")}</div>
          <ul className="list-disc ps-5 space-y-0.5">
            {errors.slice(0, 5).map((error) => <li key={error}>{error}</li>)}
            {errors.length > 5 && <li>{t("dataEditor.moreErrors").replace("{count}", String(errors.length - 5))}</li>}
          </ul>
        </Notice>
      )}

      <div className="flex flex-wrap gap-2">
        {(["products", "wilayas", "cases"] as const).map((key) => (
          <button
            key={key}
            onClick={() => { setTab(key); setSelected(0); }}
            className={`rounded-card px-4 py-2 text-sm font-medium transition-colors ${tab === key ? "bg-navy text-white" : "bg-white border border-hairline text-slate2 hover:bg-hairline"}`}
          >
            {t(`dataEditor.${key}`)}
            <span className={`ms-2 text-xs ${tab === key ? "text-white/70" : "text-muted"}`}>{draft[key].length}</span>
          </button>
        ))}
      </div>

      <div className="grid grid-cols-12 gap-4 items-start">
        <aside className="col-span-12 lg:col-span-3 card p-3">
          <div className="flex items-center justify-between gap-2 mb-2">
            <h3 className="text-sm font-semibold text-navy">{t(`dataEditor.${tab}`)}</h3>
            <button className="btn-ghost border border-hairline text-xs" onClick={addItem}>{addLabel}</button>
          </div>
          <div className="space-y-1 max-h-[60vh] overflow-y-auto">
            {rows.map((item, index) => {
              const label = tab === "products"
                ? (item as RawProduct).name[lang] || (item as RawProduct).name.en || item.id
                : tab === "wilayas"
                  ? (item as RawWilaya).name[lang] || (item as RawWilaya).name.en || item.id
                  : (item as RawCase).title[lang] || (item as RawCase).title.en || item.id;
              return (
                <button
                  key={`${item.id}-${index}`}
                  onClick={() => setSelected(index)}
                  className={`w-full rounded-input px-3 py-2 text-start transition-colors ${selectedIndex === index ? "bg-navy/5 text-navy ring-1 ring-navy/15" : "text-slate2 hover:bg-canvas"}`}
                >
                  <span className="block text-sm font-medium truncate">{label}</span>
                  <span className="block text-[11px] text-muted truncate">{item.id}</span>
                </button>
              );
            })}
            {rows.length === 0 && <p className="px-2 py-4 text-xs text-muted">{t("dataEditor.empty")}</p>}
          </div>
          {selectedIndex >= 0 && (
            <button
              className="mt-3 w-full rounded-card border border-crimson/30 px-3 py-2 text-xs font-medium text-crimson disabled:opacity-40 disabled:cursor-not-allowed"
              onClick={removeItem}
              disabled={!canRemove}
              title={tab === "products" && !canRemove ? t("dataEditor.productInUse") : undefined}
            >
              {t("dataEditor.remove")}
            </button>
          )}
        </aside>

        <section className="col-span-12 lg:col-span-9 card p-4 md:p-5 space-y-5 min-w-0">
          {selectedProduct && (
            <ProductForm
              product={selectedProduct}
              t={t}
              onChange={updateProduct}
              onAdvancedChange={updateProductAdvanced}
            />
          )}
          {selectedWilaya && (
            <WilayaForm wilaya={selectedWilaya} t={t} onChange={updateWilaya} />
          )}
          {selectedCase && (
            <CaseForm
              study={selectedCase}
              products={draft.products}
              t={t}
              productName={(id) => draft.products.find((product) => product.id === id)?.name[lang] || id}
              onChange={updateCase}
              onCalibrationChange={updateCaseCalibration}
              onAdvancedChange={updateCaseAdvanced}
            />
          )}
          {selectedIndex < 0 && <p className="py-12 text-center text-sm text-muted">{t("dataEditor.selectRecord")}</p>}
        </section>
      </div>
    </div>
  );
}

function ProductForm({
  product,
  t,
  onChange,
  onAdvancedChange,
}: {
  product: RawProduct;
  t: (key: string) => string;
  onChange: (patch: Partial<RawProduct>) => void;
  onAdvancedChange: (key: AdvancedKey, value: number | undefined) => void;
}) {
  return (
    <>
      <SectionHeading title={t("dataEditor.productDetails")} />
      <div className="grid sm:grid-cols-2 gap-3">
        <TextField label={t("dataEditor.id")} value={product.id} onChange={(id) => onChange({ id })} />
        <div className="sm:col-span-2"><LocalizedFields label={t("dataEditor.name")} values={product.name} onChange={(name) => onChange({ name })} /></div>
      </div>
      <SectionHeading title={t("dataEditor.marketInputs")} />
      <div className="grid sm:grid-cols-2 xl:grid-cols-3 gap-3">
        <NumberField label={t("dataEditor.price")} value={product.price} onChange={(price) => onChange({ price: price ?? Number.NaN })} min={0.01} step="any" />
        <NumberField label={t("dataEditor.quantity")} value={product.quantity} onChange={(quantity) => onChange({ quantity: quantity ?? Number.NaN })} min={0} step="any" />
        <NumberField label={t("dataEditor.cost")} value={product.cost} onChange={(cost) => onChange({ cost: cost ?? Number.NaN })} min={0} step="any" />
        <NumberField label={t("dataEditor.demandSensitivity")} value={product.demand_sensitivity} onChange={(demand_sensitivity) => onChange({ demand_sensitivity })} step="any" />
        <NumberField label={t("dataEditor.supplySensitivity")} value={product.supply_sensitivity} onChange={(supply_sensitivity) => onChange({ supply_sensitivity })} step="any" />
        <NumberField label={t("dataEditor.markup")} value={product.markup} onChange={(markup) => onChange({ markup })} step="any" />
        <NumberField label={t("dataEditor.retailCeiling")} value={product.ceiling} onChange={(ceiling) => onChange({ ceiling })} step="any" />
        <NumberField label={t("dataEditor.producerCeiling")} value={product.producer_ceiling} onChange={(producer_ceiling) => onChange({ producer_ceiling })} step="any" />
        <NumberField label={t("dataEditor.subsidy")} value={product.subsidy} onChange={(subsidy) => onChange({ subsidy })} step="any" />
        <NumberField label={t("dataEditor.stockRelease")} value={product.stock_release} onChange={(stock_release) => onChange({ stock_release })} step="any" />
      </div>
      <AdvancedFields
        values={product.advanced}
        t={t}
        onChange={onAdvancedChange}
      />
    </>
  );
}

function WilayaForm({
  wilaya,
  t,
  onChange,
}: {
  wilaya: RawWilaya;
  t: (key: string) => string;
  onChange: (patch: Partial<RawWilaya>) => void;
}) {
  return (
    <>
      <SectionHeading title={t("dataEditor.wilayaDetails")} />
      <div className="grid sm:grid-cols-2 gap-3">
        <TextField label={t("dataEditor.id")} value={wilaya.id} onChange={(id) => onChange({ id })} />
        <div className="sm:col-span-2"><LocalizedFields label={t("dataEditor.name")} values={wilaya.name} onChange={(name) => onChange({ name })} /></div>
        <NumberField label={t("dataEditor.deficit")} value={wilaya.deficit} onChange={(deficit) => onChange({ deficit: deficit ?? Number.NaN })} min={0} step="any" />
        <NumberField label={t("dataEditor.transport")} value={wilaya.transport} onChange={(transport) => onChange({ transport })} min={0} step="any" />
        <NumberField label={t("dataEditor.priority")} value={wilaya.priority} onChange={(priority) => onChange({ priority })} min={0} max={1} step="any" />
      </div>
    </>
  );
}

function CaseForm({
  study,
  products,
  t,
  productName,
  onChange,
  onCalibrationChange,
  onAdvancedChange,
}: {
  study: RawCase;
  products: RawProduct[];
  t: (key: string) => string;
  productName: (id: string) => string;
  onChange: (patch: Partial<RawCase>) => void;
  onCalibrationChange: (patch: Partial<RawProduct>) => void;
  onAdvancedChange: (key: AdvancedKey, value: number | undefined) => void;
}) {
  const facts = study.facts ?? [];
  return (
    <>
      <SectionHeading title={t("dataEditor.caseDetails")} />
      <div className="grid sm:grid-cols-2 gap-3">
        <TextField label={t("dataEditor.caseId")} value={study.id} onChange={(id) => onChange({ id })} />
        <SelectField label={t("dataEditor.product")} value={study.product} onChange={(product) => onChange({ product })}>
          {products.map((product) => <option key={product.id} value={product.id}>{productName(product.id) || product.id}</option>)}
        </SelectField>
        <div className="sm:col-span-2"><LocalizedFields label={t("dataEditor.date")} values={study.date} onChange={(date) => onChange({ date })} /></div>
        <div className="sm:col-span-2"><LocalizedFields label={t("dataEditor.titleField")} values={study.title} onChange={(title) => onChange({ title })} /></div>
        <div className="sm:col-span-2"><LocalizedFields label={t("dataEditor.body")} values={study.body} multiline onChange={(body) => onChange({ body })} /></div>
        <div className="sm:col-span-2"><LocalizedFields label={t("dataEditor.focus")} values={study.focus ?? {}} onChange={(focus) => onChange({ focus })} /></div>
      </div>

      <div className="space-y-3">
        <div className="flex items-center justify-between gap-3">
          <SectionHeading title={t("dataEditor.facts")} />
          <button className="btn-ghost border border-hairline text-xs" onClick={() => onChange({ facts: [...facts, { text: { en: "", fr: "", ar: "" }, status: "verified" }] })}>
            {t("dataEditor.addFact")}
          </button>
        </div>
        {facts.map((fact, index) => (
          <div key={index} className="rounded-card border border-hairline/80 p-3 space-y-3">
            <div className="flex items-center justify-between gap-3">
              <span className="text-xs font-semibold text-slate2">{t("dataEditor.fact")} {index + 1}</span>
              <div className="flex items-center gap-2">
                <SelectField label={t("dataEditor.status")} value={fact.status} onChange={(status) => onChange({ facts: facts.map((item, i) => i === index ? { ...item, status } : item) })}>
                  <option value="verified">{t("dataEditor.verified")}</option>
                  <option value="press">{t("dataEditor.press")}</option>
                </SelectField>
                <button className="text-xs text-crimson hover:underline" onClick={() => onChange({ facts: facts.filter((_, i) => i !== index) })}>{t("dataEditor.remove")}</button>
              </div>
            </div>
            <LocalizedFields
              label={t("dataEditor.factText")}
              values={fact.text}
              onChange={(text) => onChange({ facts: facts.map((item, i) => i === index ? { ...item, text } : item) })}
            />
          </div>
        ))}
      </div>

      <SectionHeading title={t("dataEditor.caseCalibration")} />
      <p className="text-xs text-muted -mt-3">{t("dataEditor.optionalOverrides")}</p>
      <div className="grid sm:grid-cols-2 xl:grid-cols-3 gap-3">
        <NumberField label={t("dataEditor.price")} value={study.calibration?.price} onChange={(price) => onCalibrationChange({ price })} step="any" />
        <NumberField label={t("dataEditor.quantity")} value={study.calibration?.quantity} onChange={(quantity) => onCalibrationChange({ quantity })} step="any" />
        <NumberField label={t("dataEditor.cost")} value={study.calibration?.cost} onChange={(cost) => onCalibrationChange({ cost })} step="any" />
        <NumberField label={t("dataEditor.demandSensitivity")} value={study.calibration?.demand_sensitivity} onChange={(demand_sensitivity) => onCalibrationChange({ demand_sensitivity })} step="any" />
        <NumberField label={t("dataEditor.supplySensitivity")} value={study.calibration?.supply_sensitivity} onChange={(supply_sensitivity) => onCalibrationChange({ supply_sensitivity })} step="any" />
        <NumberField label={t("dataEditor.markup")} value={study.calibration?.markup} onChange={(markup) => onCalibrationChange({ markup })} step="any" />
        <NumberField label={t("dataEditor.retailCeiling")} value={study.calibration?.ceiling} onChange={(ceiling) => onCalibrationChange({ ceiling })} step="any" />
        <NumberField label={t("dataEditor.producerCeiling")} value={study.calibration?.producer_ceiling} onChange={(producer_ceiling) => onCalibrationChange({ producer_ceiling })} step="any" />
        <NumberField label={t("dataEditor.subsidy")} value={study.calibration?.subsidy} onChange={(subsidy) => onCalibrationChange({ subsidy })} step="any" />
        <NumberField label={t("dataEditor.stockRelease")} value={study.calibration?.stock_release} onChange={(stock_release) => onCalibrationChange({ stock_release })} step="any" />
      </div>
      <AdvancedFields values={study.calibration?.advanced} t={t} onChange={onAdvancedChange} />

      <SectionHeading title={t("dataEditor.casePolicy")} />
      <div className="grid sm:grid-cols-2 xl:grid-cols-3 gap-3">
        <NumberField label={t("dataEditor.retailCeiling")} value={study.policy?.ceiling ?? undefined} onChange={(ceiling) => onChange({ policy: { ...study.policy, ceiling } })} step="any" />
        <NumberField label={t("dataEditor.producerCeiling")} value={study.policy?.producer_ceiling ?? undefined} onChange={(producer_ceiling) => onChange({ policy: { ...study.policy, producer_ceiling } })} step="any" />
        <NumberField label={t("dataEditor.subsidy")} value={study.policy?.subsidy} onChange={(subsidy) => onChange({ policy: { ...study.policy, subsidy } })} step="any" />
        <NumberField label={t("dataEditor.stockRelease")} value={study.policy?.stock_release} onChange={(stock_release) => onChange({ policy: { ...study.policy, stock_release } })} step="any" />
        <NumberField label={t("dataEditor.monitoring")} value={study.policy?.monitoring} onChange={(monitoring) => onChange({ policy: { ...study.policy, monitoring } })} min={0} max={1} step="any" />
      </div>
    </>
  );
}

function AdvancedFields({
  values,
  t,
  onChange,
}: {
  values: RawProduct["advanced"];
  t: (key: string) => string;
  onChange: (key: AdvancedKey, value: number | undefined) => void;
}) {
  return (
    <>
      <SectionHeading title={t("dataEditor.advanced")} />
      <div className="grid sm:grid-cols-2 xl:grid-cols-4 gap-3">
        {(["alpha", "beta", "delta", "kappa"] as const).map((key) => (
          <NumberField key={key} label={t(`dataEditor.${key}`)} value={values?.[key]} onChange={(value) => onChange(key, value)} step="any" />
        ))}
      </div>
    </>
  );
}

function LocalizedFields({
  label,
  values,
  multiline = false,
  onChange,
}: {
  label: string;
  values: Partial<Record<Lang, string>>;
  multiline?: boolean;
  onChange: (values: Partial<Record<Lang, string>>) => void;
}) {
  return (
    <fieldset className="space-y-2 min-w-0">
      <legend className="text-xs font-medium text-slate2 mb-1">{label}</legend>
      <div className="grid md:grid-cols-3 gap-2">
        {LANGS.map((language) => {
          const fieldLabel = language === "en" ? "English" : language === "fr" ? "Français" : "العربية";
          const shared = {
            value: values[language] ?? "",
            className: inputClass,
            dir: language === "ar" ? "rtl" as const : "ltr" as const,
          };
          return (
            <label key={language} className="block min-w-0">
              <span className="block text-[11px] text-muted mb-1">{fieldLabel}</span>
              {multiline
                ? <textarea {...shared} rows={3} onChange={(event) => onChange({ ...values, [language]: event.target.value })} />
                : <input {...shared} type="text" onChange={(event) => onChange({ ...values, [language]: event.target.value })} />}
            </label>
          );
        })}
      </div>
    </fieldset>
  );
}

function TextField({ label, value, onChange }: { label: string; value: string; onChange: (value: string) => void }) {
  return (
    <label className="block min-w-0">
      <span className="block text-xs font-medium text-slate2 mb-1">{label}</span>
      <input className={inputClass} value={value} onChange={(event) => onChange(event.target.value)} />
    </label>
  );
}

function NumberField({
  label,
  value,
  onChange,
  min,
  max,
  step = "any",
}: {
  label: string;
  value: number | undefined;
  onChange: (value: number | undefined) => void;
  min?: number;
  max?: number;
  step?: number | "any";
}) {
  return (
    <label className="block min-w-0">
      <span className="block text-xs font-medium text-slate2 mb-1">{label}</span>
      <input
        className={inputClass}
        type="number"
        value={value !== undefined && Number.isFinite(value) ? value : ""}
        min={min}
        max={max}
        step={step}
        onChange={(event) => onChange(event.target.value === "" ? undefined : Number(event.target.value))}
      />
    </label>
  );
}

function SelectField({
  label,
  value,
  onChange,
  children,
}: {
  label: string;
  value: string;
  onChange: (value: string) => void;
  children: ReactNode;
}) {
  return (
    <label className="block min-w-0">
      <span className="block text-xs font-medium text-slate2 mb-1">{label}</span>
      <select className={inputClass} value={value} onChange={(event) => onChange(event.target.value)}>{children}</select>
    </label>
  );
}

function SectionHeading({ title }: { title: string }) {
  return <h3 className="border-b border-hairline pb-2 text-sm font-semibold text-navy">{title}</h3>;
}

function Notice({ children, tone = "info" }: { children: ReactNode; tone?: "info" | "error" }) {
  return (
    <div className={`rounded-card border px-3 py-2 text-xs ${tone === "error" ? "border-crimson/30 bg-crimson/5 text-crimson" : "border-hairline bg-white text-slate2"}`}>
      {children}
    </div>
  );
}

const inputClass = "w-full min-w-0 rounded-input border border-hairline bg-white px-2.5 py-2 text-sm text-ink outline-none focus:border-teal focus:ring-2 focus:ring-teal/10";
