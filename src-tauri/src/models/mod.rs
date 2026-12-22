use crate::storage::{err, Result};
use serde_json::{json, Value};
use uuid::Uuid;
fn id(v: &Value) -> Result<Uuid> {
    Uuid::parse_str(v.as_str().unwrap_or("")).map_err(err)
}
pub(crate) fn valid(board: &Value) -> Result<()> {
    for key in ["projects", "jobs", "history"] {
        if key == "history" && board[key].is_null() {
            continue;
        }
        let mut seen = std::collections::HashSet::new();
        for row in board[key]
            .as_array()
            .ok_or(format!("无效的数据列表 {key}"))?
        {
            if !seen.insert(id(&row["id"])?) {
                return Err(format!("{key} 中含有重复 ID"));
            }
            if key == "history" {
                if !row["date"].is_number()
                    || !row["subject"].is_string()
                    || !row["action"].is_string()
                    || !row["details"]
                        .as_array()
                        .is_some_and(|a| a.iter().all(Value::is_string))
                {
                    return Err("日志格式错误".into());
                }
                continue;
            }
            if !row["name"].is_string() || !row["sample"].is_boolean() {
                return Err("名称或示例标记无效".into());
            }
            if key == "projects" {
                if !matches!(row["hue"].as_u64(), Some(0..=5)) {
                    return Err("项目颜色无效".into());
                }
                let plan = &row["longTerm"];
                let month = &plan["month"];
                if (!plan.is_null() && !plan.is_object())
                    || (!month.is_null()
                        && !(matches!(month["year"].as_i64(), Some(1..=9999))
                            && matches!(month["month"].as_i64(), Some(1..=12))))
                {
                    return Err("长期项目月份无效".into());
                }
            } else {
                if !row["project"].is_null() {
                    id(&row["project"])?;
                }
                if !row["done"].is_boolean()
                    || !row["minutes"].is_u64()
                    || !row["lead"].is_i64()
                    || !row["note"].is_string()
                    || (!row["period"].is_null()
                        && !matches!(row["period"].as_i64(), Some(0 | 6 | 12 | 18)))
                    || (!row["start"].is_null() && !row["start"].is_number())
                    || (!row["extraStarts"].is_null()
                        && !row["extraStarts"]
                            .as_array()
                            .is_some_and(|a| a.iter().all(Value::is_number)))
                {
                    return Err("任务排期无效".into());
                }
            }
        }
    }
    Ok(())
}
pub(crate) fn decode(bytes: &[u8]) -> Result<Value> {
    let b = serde_json::from_slice(bytes).map_err(err)?;
    valid(&b)?;
    Ok(b)
}
pub(crate) fn schedule(b: &Value) -> Value {
    json!({"projects":b["projects"],"jobs":b["jobs"]})
}
