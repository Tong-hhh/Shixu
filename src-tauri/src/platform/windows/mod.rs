use crate::notification::Alarm;
pub fn sync(items: Vec<Alarm>) -> Result<(), String> {
    use ::windows::{
        core::HSTRING,
        Data::Xml::Dom::XmlDocument,
        Foundation::DateTime,
        UI::Notifications::{ScheduledToastNotification, ToastNotificationManager},
    };
    fn escape(s: &str) -> String {
        s.replace('&', "&amp;")
            .replace('<', "&lt;")
            .replace('>', "&gt;")
    }

    let schedule = || -> ::windows::core::Result<()> {
        let notifier = ToastNotificationManager::CreateToastNotifierWithId(&HSTRING::from(
            "org.shixuapp.Shixu",
        ))?;
        let old = notifier.GetScheduledToastNotifications()?;
        for i in 0..old.Size()? {
            notifier.RemoveFromSchedule(&old.GetAt(i)?)?;
        }
        for item in items {
            if item.at <= chrono::Utc::now().timestamp_millis() {
                continue;
            }
            let doc = XmlDocument::new()?;
            doc.LoadXml(&HSTRING::from(format!(r#"<toast><visual><binding template="ToastGeneric"><text>{}</text><text>{}</text></binding></visual></toast>"#,escape(&item.title),escape(&item.body))))?;
            let due = DateTime {
                UniversalTime: item
                    .at
                    .saturating_mul(10000)
                    .saturating_add(116444736000000000),
            };
            let toast = ScheduledToastNotification::CreateScheduledToastNotification(&doc, due)?;
            notifier.AddToSchedule(&toast)?;
        }
        Ok(())
    };

    schedule().map_err(|e| format!("无法安排系统提醒，请安装时序并检查通知权限。{e}"))
}
