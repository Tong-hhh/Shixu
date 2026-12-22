use crate::models::{decode, schedule};
use crate::storage::{atomic, err, Result, Store};
use serde_json::{json, Value};
use std::{
    fs,
    path::PathBuf,
    time::{SystemTime, UNIX_EPOCH},
};
use uuid::Uuid;
fn now() -> u128 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_micros()
}
fn snapshot_id(name: &str) -> Option<(u128, &str)> {
    let mut p = name.strip_suffix(".json")?.split('_');
    let t = p.next()?.parse().ok()?;
    let kind = p.next()?;
    if !matches!(kind, "manual" | "auto" | "safety")
        || Uuid::parse_str(p.next()?).is_err()
        || p.next().is_some()
    {
        return None;
    }
    Some((t, kind))
}

impl Store {
    fn archive(&self) -> PathBuf {
        self.dir.join("Snapshots")
    }
    pub(crate) fn list(&self) -> Result<Vec<String>> {
        let mut names = vec![];
        for file in fs::read_dir(self.archive()).map_err(err)? {
            let file = file.map_err(err)?;
            let name = file.file_name().to_string_lossy().to_string();
            if snapshot_id(&name).is_some() && file.file_type().map_err(err)?.is_file() {
                names.push(name)
            }
        }
        names.sort_by_key(|s| std::cmp::Reverse(snapshot_id(s).unwrap().0));
        Ok(names)
    }
    pub(crate) fn snapshot(&self, kind: &str) -> Result<String> {
        let name = format!("{}_{}_{}.json", now(), kind, Uuid::new_v4());
        let data = schedule(self.board.as_ref().ok_or("尚未载入数据")?);
        atomic(
            &self.archive().join(&name),
            &serde_json::to_vec(&data).map_err(err)?,
        )?;
        Ok(name)
    }
    pub(crate) fn backup(&mut self) -> Result<()> {
        if self.frequency < 0 || !self.pending || self.board.is_none() {
            return Ok(());
        }
        let autos: Vec<_> = self
            .list()?
            .into_iter()
            .filter(|s| s.contains("_auto_"))
            .collect();
        if let Some(last) = autos.first() {
            if now().saturating_sub(snapshot_id(last).unwrap().0)
                < self.frequency as u128 * 1_000_000
            {
                return Ok(());
            }
            if self.preview(last).ok().as_ref() == self.board.as_ref().map(schedule).as_ref() {
                self.pending = false;
                return Ok(());
            }
        }
        self.snapshot("auto")?;
        for old in autos.iter().skip(99) {
            fs::remove_file(self.archive().join(old)).map_err(err)?
        }
        self.pending = false;
        Ok(())
    }
    pub(crate) fn preview(&self, name: &str) -> Result<Value> {
        decode(&fs::read(self.checked_path(name)?).map_err(err)?)
    }

    fn checked_path(&self, name: &str) -> Result<PathBuf> {
        if !self.list()?.iter().any(|s| s == name) {
            return Err("快照不存在".into());
        }
        Ok(self.archive().join(name))
    }
    pub(crate) fn delete_snapshot(&self, name: &str) -> Result<()> {
        fs::remove_file(self.checked_path(name)?).map_err(err)
    }
    pub(crate) fn restore(&mut self, name: &str) -> Result<Value> {
        let mut b = schedule(&self.preview(name)?);
        self.snapshot("safety")?;
        let mut history = self
            .board
            .as_ref()
            .and_then(|b| b["history"].as_array())
            .cloned()
            .unwrap_or_default();
        let when = snapshot_id(name)
            .and_then(|(micros, _)| {
                chrono::DateTime::from_timestamp_micros(i64::try_from(micros).ok()?)
            })
            .map(|date| {
                date.with_timezone(&chrono::Local)
                    .format("%Y-%m-%d %H:%M:%S")
                    .to_string()
            });
        let summary = format!(
            "{} 个项目 · {} 个任务",
            b["projects"].as_array().unwrap().len(),
            b["jobs"].as_array().unwrap().len()
        );
        history.insert(
            0,
            json!({
                "id":Uuid::new_v4(), "date":now() as f64/1e6-978307200.0,
                "subject":when.unwrap_or_else(||name.to_owned()), "action":"恢复快照",
                "details":[summary,"已保存恢复前快照"]
            }),
        );
        history.truncate(500);
        b["history"] = json!(history);
        self.save(b)?;
        return Ok(json!(self.board));
    }
}
