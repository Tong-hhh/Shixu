mod backup;
mod commands;
mod models;
mod notification;
mod platform;
pub mod storage;
use std::sync::Mutex;
use storage::Store;
pub fn run() {
    let smoke = std::env::args().any(|s| s == "--smoke-test");
    let tmp = smoke.then(|| tempfile::tempdir().expect("temporary directory"));
    let dir = if let Some(d) = &tmp {
        Some(d.path().to_owned())
    } else {
        dirs::data_local_dir().map(|d| d.join("Shixu"))
    };
    let store = dir.ok_or("无法定位数据目录".into()).and_then(Store::open);
    tauri::Builder::default()
        .manage(Mutex::new(store))
        .invoke_handler(tauri::generate_handler![
            commands::storage,
            commands::reminders,
            commands::ready
        ])
        .run(tauri::generate_context!())
        .expect("无法启动时序");
}
