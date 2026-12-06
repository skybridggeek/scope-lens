#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

mod model;
mod pdf;

use model::market::{Calibration, Outcome, Policy};
use model::optimizer::{self, OptimizationResult, WilayaInput};
use model::presets::{commodity_presets, CommodityPreset};
use model::scenarios::{self, ScenarioResult, SensitivityRow};
use serde_json::Value;
use std::path::PathBuf;
use tauri::Manager;

const LOGO_CANDIDATES: [&str; 3] = ["logo.png", "logo.svg", "logo.jpg"];

/// Returns the file name of the first logo found in `src-tauri/assets/logo/`
/// (checked in order: logo.png, logo.svg, logo.jpg), or None if the folder
/// is empty. Used by the PDF report header so it never shows a broken image.
#[tauri::command]
fn get_logo_asset() -> Option<String> {
    let dir = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("assets").join("logo");
    for name in LOGO_CANDIDATES {
        if dir.join(name).is_file() {
            return Some(name.to_string());
        }
    }
    None
}

/// Product presets defined in data/scope-data.json.
#[tauri::command]
fn get_commodities() -> Vec<CommodityPreset> {
    commodity_presets()
}

/// Run a single policy simulation.
#[tauri::command]
fn run_simulation(calibration: Calibration, policy: Policy) -> Outcome {
    model::market::simulate(&calibration, &policy)
}

/// Compute all four policy regimes from the current control values.
#[tauri::command]
fn compare_scenarios(calibration: Calibration, policy: Policy) -> Vec<ScenarioResult> {
    scenarios::compare_scenarios(&calibration, &policy)
}

/// Elasticity sensitivity ranges for the tornado chart.
#[tauri::command]
fn sensitivity(calibration: Calibration, policy: Policy) -> Vec<SensitivityRow> {
    scenarios::sensitivity(&calibration, &policy)
}

/// Wilayas defined in data/scope-data.json (illustrative deficits/costs).
#[tauri::command]
fn get_wilayas() -> Vec<WilayaInput> {
    optimizer::default_wilayas()
}

fn scope_data_path(app: &tauri::AppHandle) -> Result<PathBuf, String> {
    app.path()
        .app_data_dir()
        .map(|dir| dir.join("scope-data.json"))
        .map_err(|error| error.to_string())
}

/// Read the user's saved data, or fall back to the bundled starter dataset.
#[tauri::command]
fn load_scope_data(app: tauri::AppHandle) -> Result<String, String> {
    match std::fs::read_to_string(scope_data_path(&app)?) {
        Ok(contents) => Ok(contents),
        Err(error) if error.kind() == std::io::ErrorKind::NotFound => {
            Ok(include_str!("../../data/scope-data.json").to_string())
        }
        Err(error) => Err(error.to_string()),
    }
}

/// Persist validated JSON in the app's writable data directory.
#[tauri::command]
fn save_scope_data(app: tauri::AppHandle, contents: String) -> Result<(), String> {
    let parsed: Value = serde_json::from_str(&contents).map_err(|error| error.to_string())?;
    for section in ["products", "wilayas", "cases"] {
        if !parsed.get(section).map(Value::is_array).unwrap_or(false) {
            return Err(format!("scope-data.json must contain a {section} array"));
        }
    }

    let path = scope_data_path(&app)?;
    let dir = path.parent().ok_or("Unable to resolve app data directory")?;
    std::fs::create_dir_all(dir).map_err(|error| error.to_string())?;
    std::fs::write(path, contents).map_err(|error| error.to_string())
}

/// Solve the wilaya allocation LP for a given national stock budget.
#[tauri::command]
fn optimize_wilayas(total_stock: f64, wilayas: Vec<WilayaInput>) -> OptimizationResult {
    optimizer::optimize(total_stock, &wilayas)
}

/// Build a Policy Brief PDF (all strings pre-localized by the frontend).
#[tauri::command]
fn export_pdf(report: pdf::PdfReport) -> Result<Vec<u8>, String> {
    pdf::build_pdf(&report)
}

/// Write the exported PDF bytes to the user-chosen path.
#[tauri::command]
fn write_pdf(path: String, bytes: Vec<u8>) -> Result<(), String> {
    std::fs::write(&path, bytes).map_err(|e| e.to_string())
}

fn main() {
    tauri::Builder::default()
        .plugin(tauri_plugin_dialog::init())
        .invoke_handler(tauri::generate_handler![
            get_logo_asset,
            get_commodities,
            run_simulation,
            compare_scenarios,
            sensitivity,
            get_wilayas,
            load_scope_data,
            save_scope_data,
            optimize_wilayas,
            export_pdf,
            write_pdf,
        ])
        .run(tauri::generate_context!())
        .expect("error while running SCOPE Lens");
}
