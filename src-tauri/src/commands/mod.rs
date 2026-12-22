use crate::{notification, storage::Store};
use serde_json::Value;
use std::sync::Mutex;

type State = Mutex<Result<Store, String>>;

#[tauri::command]
pub(crate) fn storage(
    state: tauri::State<'_, State>,
    op: String,
    data: Value,
) -> Result<Value, String> {
    let mut guard = state.lock().map_err(|_| "数据已锁定")?;
    let store = guard.as_mut().map_err(|e| e.clone())?;
    store.run(&op, data)
}

#[tauri::command]
pub(crate) async fn reminders(
    state: tauri::State<'_, State>,
    items: Vec<notification::Alarm>,
) -> Result<(), String> {
    if state.lock().map_err(|_| "数据已锁定")?.is_err() {
        return Err("未载入数据".into());
    }
    if std::env::args().any(|s| s == "--smoke-test") {
        return Ok(());
    }
    tauri::async_runtime::spawn_blocking(move || notification::sync(items))
        .await
        .map_err(|e| e.to_string())?
}

#[tauri::command]
pub(crate) fn ready(app: tauri::AppHandle, state: tauri::State<'_, State>) {
    if std::env::args().any(|s| s == "--smoke-test") {
        let ok = state
            .lock()
            .ok()
            .is_some_and(|s| s.as_ref().is_ok_and(|v| v.board.is_some()));
        app.exit(if ok { 0 } else { 1 });
    }
}
