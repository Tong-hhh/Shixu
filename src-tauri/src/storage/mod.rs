use crate::models::{decode, valid};
use serde_json::{json, Value};
use std::{
    fs::{self, File},
    io::Write,
    path::{Path, PathBuf},
};
use tempfile::NamedTempFile;

pub type Result<T> = std::result::Result<T, String>;
pub(crate) fn err(e: impl std::fmt::Display) -> String {
    e.to_string()
}
pub(crate) fn atomic(path: &Path, data: &[u8]) -> Result<()> {
    let mut tmp = NamedTempFile::new_in(path.parent().unwrap()).map_err(err)?;
    tmp.write_all(data).map_err(err)?;
    tmp.as_file().sync_all().map_err(err)?;
    tmp.persist(path).map_err(err)?;
    Ok(())
}
pub struct Store {
    pub(crate) dir: PathBuf,
    _lock: File,
    bytes: Option<Vec<u8>>,
    pub(crate) board: Option<Value>,
    pub(crate) frequency: i64,
    pub(crate) pending: bool,
}
impl Store {
    pub fn open(dir: PathBuf) -> Result<Self> {
        fs::create_dir_all(dir.join("Snapshots")).map_err(err)?;
        let lock = File::create(dir.join("desktop.lock")).map_err(err)?;
        lock.try_lock()
            .map_err(|_| "时序已经在运行，请勿重复打开。")?;
        let bytes = match fs::read(dir.join("tasks.json")) {
            Ok(data) => Some(data),
            Err(e) if e.kind() == std::io::ErrorKind::NotFound => None,
            Err(e) => return Err(err(e)),
        };
        let board = bytes.as_deref().map(decode).transpose()?;
        let frequency = fs::read(dir.join("frequency.json"))
            .ok()
            .and_then(|v| serde_json::from_slice(&v).ok())
            .unwrap_or(3600);
        if let Some(data) = &bytes {
            let backup = dir.join("tasks.json.before-tauri");
            if !backup.try_exists().map_err(err)? {
                atomic(&backup, data)?
            }
        }
        Ok(Self {
            dir,
            _lock: lock,
            bytes,
            board,
            frequency,
            pending: true,
        })
    }
    pub(crate) fn save(&mut self, data: Value) -> Result<()> {
        valid(&data)?;
        let path = self.dir.join("tasks.json");
        let changed = match fs::read(&path) {
            Ok(current) => Some(&current) != self.bytes.as_ref(),
            Err(e) if e.kind() == std::io::ErrorKind::NotFound => self.bytes.is_some(),
            Err(e) => return Err(err(e)),
        };
        if changed {
            return Err("任务文件已被其他程序修改。请退出并重新打开，避免覆盖。".into());
        }
        let bytes = serde_json::to_vec(&data).map_err(err)?;
        atomic(&path, &bytes)?;
        self.board = Some(data);
        self.bytes = Some(bytes);
        self.pending = true;
        Ok(())
    }
    pub fn run(&mut self, op: &str, data: Value) -> Result<Value> {
        let name = data.as_str().unwrap_or("");
        match op {
            "load" => return Ok(json!({"board":self.board,"frequency":self.frequency})),
            "save" => self.save(data)?,
            "backup" => self.backup()?,
            "list" => return Ok(json!(self.list()?)),
            "manual" => return Ok(json!(self.snapshot("manual")?)),
            "preview" => return self.preview(name),

            "delete" => self.delete_snapshot(name)?,
            "restore" => return self.restore(name),
            "frequency" => {
                let freq = data.as_i64().ok_or("无效备份间隔")?;
                if !matches!(freq, -1 | 0 | 300 | 900 | 3600 | 86400) {
                    return Err("无效备份间隔".into());
                }
                atomic(
                    &self.dir.join("frequency.json"),
                    freq.to_string().as_bytes(),
                )?;
                self.frequency = freq;
                self.pending = true;
            }
            _ => return Err("未知操作".into()),
        }
        Ok(Value::Null)
    }
}
