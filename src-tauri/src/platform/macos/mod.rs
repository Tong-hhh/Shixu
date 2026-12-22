use crate::notification::Alarm;
pub fn sync(items: Vec<Alarm>) -> Result<(), String> {
    extern "C" {
        fn shixu_schedule(data: *const u8, len: usize) -> bool;
    }
    let data = serde_json::to_vec(&items).map_err(|e| e.to_string())?;
    // Native bridge copies the JSON before requesting notification access.
    if unsafe { shixu_schedule(data.as_ptr(), data.len()) } {
        Ok(())
    } else {
        Err("请在系统设置中允许时序通知。".into())
    }
}
