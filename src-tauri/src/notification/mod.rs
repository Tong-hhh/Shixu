#[derive(serde::Deserialize, serde::Serialize)]
pub struct Alarm {
    pub(crate) at: i64,
    pub(crate) title: String,
    pub(crate) body: String,
}

pub fn sync(items: Vec<Alarm>) -> Result<(), String> {
    if items.len() > 60 {
        return Err("提醒数量超限".into());
    }
    crate::platform::sync(items)
}
