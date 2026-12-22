use serde_json::{json, Value};
use shixu::storage::Store;
use std::fs;
use uuid::Uuid;
fn decode(data: &[u8]) -> serde_json::Result<Value> {
    serde_json::from_slice(data)
}
fn list(s: &mut Store) -> Vec<String> {
    serde_json::from_value(s.run("list", Value::Null).unwrap()).unwrap()
}
const DATA: &[u8] = include_bytes!("../fixtures/board.json");
#[test]
fn failed_restore_is_non_destructive() {
    let dir = tempfile::tempdir().unwrap();
    let mut s = Store::open(dir.path().into()).unwrap();
    let b = decode(DATA).unwrap();
    s.run("save", b.clone()).unwrap();
    let name = s
        .run("manual", Value::Null)
        .unwrap()
        .as_str()
        .unwrap()
        .to_owned();
    let mut invalid = b.clone();
    invalid["projects"][0]["hue"] = json!(12);
    fs::write(
        dir.path().join("Snapshots").join(&name),
        invalid.to_string(),
    )
    .unwrap();
    assert!(s.run("restore", json!(name)).is_err());
    assert_eq!(s.run("load", Value::Null).unwrap()["board"], b);
    assert_eq!(list(&mut s).len(), 1);
    assert!(s.run("delete", json!("../tasks.json")).is_err());
    s.run("delete", json!(name)).unwrap();
    assert!(list(&mut s).is_empty());
}
#[test]
fn retention_preserves_non_automatic_snapshots() {
    let dir = tempfile::tempdir().unwrap();
    let mut s = Store::open(dir.path().into()).unwrap();
    s.run("save", decode(DATA).unwrap()).unwrap();
    let manual = s
        .run("manual", Value::Null)
        .unwrap()
        .as_str()
        .unwrap()
        .to_owned();
    s.run("restore", json!(manual)).unwrap();
    let safety = list(&mut s)
        .into_iter()
        .find(|n| n.contains("_safety_"))
        .unwrap();
    for i in 0..100 {
        fs::write(
            dir.path()
                .join("Snapshots")
                .join(format!("{}_auto_{}.json", i, Uuid::new_v4())),
            br#"{"jobs":[],"projects":[]}"#,
        )
        .unwrap();
    }
    s.run("backup", Value::Null).unwrap();
    let names = list(&mut s);
    assert_eq!(names.len(), 102);
    assert!(names.contains(&manual) && names.contains(&safety));
    assert!(!names.iter().any(|name| name.starts_with("0_auto_")));
}
#[test]
fn round_trip() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path();
    fs::write(dir.join("tasks.json"), DATA).unwrap();
    let mut s = Store::open(dir.into()).unwrap();
    assert!(Store::open(dir.into()).is_err());
    assert_eq!(fs::read(dir.join("tasks.json.before-tauri")).unwrap(), DATA);
    let name = s.run("manual", Value::Null).unwrap();
    assert!(s.run("preview", json!("../tasks.json")).is_err());
    s.run("frequency", json!(0)).unwrap();
    s.run("backup", Value::Null).unwrap();
    s.run("backup", Value::Null).unwrap();
    assert_eq!(list(&mut s).len(), 2);
    s.run("save", json!({"projects":[],"jobs":[]})).unwrap();
    let b = s.run("restore", name).unwrap();
    assert_eq!(b["jobs"], decode(DATA).unwrap()["jobs"]);
    assert_eq!(b["history"][0]["action"], "恢复快照");
    assert_eq!(list(&mut s).len(), 3);
    fs::write(dir.join("tasks.json"), b"bad").unwrap();
    assert!(s.run("save", b).is_err());
    drop(s);
    assert!(Store::open(dir.into()).is_err());
    assert_eq!(fs::read(dir.join("tasks.json")).unwrap(), b"bad");
}
