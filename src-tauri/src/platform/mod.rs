#[cfg(windows)]
mod windows;
#[cfg(windows)]
pub use windows::sync;
#[cfg(target_os = "macos")]
mod macos;
#[cfg(target_os = "macos")]
pub use macos::sync;
