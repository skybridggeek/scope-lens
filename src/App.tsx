import { lazy, Suspense, useState } from "react";
import TopBar from "./components/TopBar";
import Sidebar from "./components/Sidebar";
import CaseStudiesView from "./views/CaseStudiesView";
import ComparisonView from "./views/ComparisonView";
import MethodologyView from "./views/MethodologyView";
import OptimizerView from "./views/OptimizerView";
import SimulatorView from "./views/SimulatorView";
import { SimProvider } from "./state/SimContext";
import { ScopeDataProvider } from "./state/ScopeDataContext";
import type { ViewKey } from "./views";

const DataEditorView = lazy(() => import("./views/DataEditorView"));

export default function App() {
  return (
    <ScopeDataProvider>
      <AppShell />
    </ScopeDataProvider>
  );
}

function AppShell() {
  const [view, setView] = useState<ViewKey>("simulator");
  const [dataEditorMounted, setDataEditorMounted] = useState(false);
  const selectView = (next: ViewKey) => {
    if (next === "data") setDataEditorMounted(true);
    setView(next);
  };

  return (
    <SimProvider navigate={(v) => setView(v as ViewKey)}>
      <div className="flex flex-col h-screen overflow-hidden">
        <TopBar />
        <div className="flex flex-1 min-h-0">
          <Sidebar active={view} onSelect={selectView} />
          <main className="flex-1 overflow-y-auto bg-canvas">
            {view === "simulator" && <SimulatorView />}
            {view === "comparison" && <ComparisonView />}
            {view === "optimizer" && <OptimizerView />}
            {view === "cases" && <CaseStudiesView />}
            {view === "methodology" && <MethodologyView />}
            {dataEditorMounted && (
              <div className={view === "data" ? "" : "hidden"}>
                <Suspense fallback={<div className="p-6 text-sm text-muted" aria-busy="true">…</div>}>
                  <DataEditorView />
                </Suspense>
              </div>
            )}
          </main>
        </div>
      </div>
    </SimProvider>
  );
}
