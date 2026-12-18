//! Native permission guidance for an AppKit host. Permission methods run on the main thread.
//! Only call `request` or `open_settings` in response to an explicit user action.

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum Permission {
    ScreenRecording = 0,
    #[cfg(feature = "accessibility")]
    Accessibility = 1,
    #[cfg(feature = "settings")]
    InputMonitoring = 2,
    #[cfg(feature = "settings")]
    FullDiskAccess = 3,
    #[cfg(feature = "settings")]
    FilesAndFolders = 4,
    #[cfg(feature = "settings")]
    Documents = 5,
    #[cfg(feature = "settings")]
    Desktop = 6,
    #[cfg(feature = "settings")]
    Downloads = 7,
    #[cfg(feature = "settings")]
    NetworkVolumes = 8,
    #[cfg(feature = "settings")]
    RemovableVolumes = 9,
    #[cfg(feature = "settings")]
    Automation = 10,
    #[cfg(feature = "settings")]
    LocalNetwork = 11,
    #[cfg(feature = "settings")]
    SystemAudio = 12,
    #[cfg(feature = "settings")]
    HomeKit = 13,
    #[cfg(feature = "settings")]
    AppManagement = 14,
    #[cfg(feature = "settings")]
    DeveloperTools = 15,
    #[cfg(feature = "settings")]
    Motion = 16,
    #[cfg(feature = "settings")]
    Passkeys = 17,
    #[cfg(feature = "settings")]
    RemoteDesktop = 18,
    #[cfg(feature = "settings")]
    Pasteboard = 19,
    #[cfg(feature = "settings")]
    AppData = 20,
    #[cfg(feature = "settings")]
    SensitiveContent = 21,
    #[cfg(feature = "settings")]
    PrivacySecurity = 22,
    #[cfg(feature = "settings")]
    LoginItems = 23,
    #[cfg(feature = "camera")]
    Camera = 24,
    #[cfg(feature = "microphone")]
    Microphone = 25,
    #[cfg(feature = "contacts")]
    Contacts = 26,
    #[cfg(feature = "photos")]
    Photos = 27,
    #[cfg(feature = "photos")]
    PhotosAddOnly = 28,
    #[cfg(feature = "calendars")]
    Calendars = 29,
    #[cfg(feature = "calendars")]
    CalendarsWriteOnly = 30,
    #[cfg(feature = "reminders")]
    Reminders = 31,
    #[cfg(feature = "speech-recognition")]
    SpeechRecognition = 32,
    #[cfg(feature = "location")]
    Location = 33,
    #[cfg(feature = "bluetooth")]
    Bluetooth = 34,
    #[cfg(feature = "notifications")]
    Notifications = 35,
    #[cfg(feature = "focus")]
    Focus = 36,
    #[cfg(feature = "media-library")]
    MediaLibrary = 37,
    #[cfg(feature = "personal-voice")]
    PersonalVoice = 38,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Status {
    Unsupported,
    Required,
    Guiding,
    Granted,
    /// The OS has a pending prompt or asynchronous status read.
    Requesting,
    Denied,
    Restricted,
    /// Only a subset of the requested scope is available.
    Limited,
    /// The host must verify the operation. No generic authorization result exists.
    Manual,
}

impl Status {
    /// Stable values for frontend adapters, independent of the display language.
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Unsupported => "unsupported",
            Self::Required => "required",
            Self::Guiding => "guiding",
            Self::Granted => "granted",
            Self::Requesting => "requesting",
            Self::Denied => "denied",
            Self::Restricted => "restricted",
            Self::Limited => "limited",
            Self::Manual => "manual",
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Error {
    WrongThread,
    OpenFailed,
    UnexpectedStatus,
    MissingUsageDescription,
    InvalidHost,
    RequestFailed,
    InvalidTarget,
}

#[cfg(target_os = "macos")]
extern "C" {
    #[cfg(feature = "settings")]
    fn MPGAutomationAccess(
        target: *const std::ffi::c_char,
        class: u32,
        event: u32,
        ask: i32,
    ) -> i32;
    fn MPGRequest(permission: Permission) -> i32;
    fn MPGReadStatus(permission: Permission) -> i32;
    fn MPGOpenSettings(permission: Permission) -> i32;
    fn MPGDismiss(permission: Permission) -> i32;
}

#[cfg(any(target_os = "macos", test))]
fn decode(value: i32) -> Result<Status, Error> {
    match value {
        -2 => Err(Error::WrongThread),
        -1 => Err(Error::OpenFailed),
        0 => Ok(Status::Unsupported),
        1 => Ok(Status::Required),
        2 => Ok(Status::Guiding),
        3 => Ok(Status::Granted),
        4 => Ok(Status::Requesting),
        5 => Ok(Status::Denied),
        6 => Ok(Status::Restricted),
        7 => Ok(Status::Limited),
        8 => Ok(Status::Manual),
        -3 => Err(Error::MissingUsageDescription),
        -4 => Err(Error::InvalidHost),
        -5 => Err(Error::RequestFailed),
        -6 => Err(Error::InvalidTarget),
        _ => Err(Error::UnexpectedStatus),
    }
}

/// Check or request Apple Events access for a running target. Call on a worker
/// thread with a host-selected bundle identifier and exact four-byte codes.
/// Set `ask` only on a user action. No event is sent and no app is launched.
#[cfg(feature = "settings")]
pub fn automation_access(
    target: &str,
    class: [u8; 4],
    event: [u8; 4],
    ask: bool,
) -> Result<Status, Error> {
    #[cfg(target_os = "macos")]
    {
        let target = std::ffi::CString::new(target).map_err(|_| Error::InvalidTarget)?;
        // SAFETY: the synchronous call borrows the string only until it returns.
        decode(unsafe {
            MPGAutomationAccess(
                target.as_ptr(),
                u32::from_be_bytes(class),
                u32::from_be_bytes(event),
                ask.into(),
            )
        })
    }
    #[cfg(not(target_os = "macos"))]
    {
        let _ = (target, class, event, ask);
        Ok(Status::Unsupported)
    }
}

impl Permission {
    /// Request one permission after a user action. A first request may prompt.
    /// For manual permissions this opens Settings. Only Granted confirms access.
    /// Poll status() while Requesting or Guiding, without blocking the main thread.
    pub fn request(self) -> Result<Status, Error> {
        #[cfg(target_os = "macos")]
        return decode(unsafe { MPGRequest(self) });
        #[cfg(not(target_os = "macos"))]
        Ok(Status::Unsupported)
    }

    /// Check permission without prompting or opening Settings.
    pub fn status(self) -> Result<Status, Error> {
        #[cfg(target_os = "macos")]
        return decode(unsafe { MPGReadStatus(self) });
        #[cfg(not(target_os = "macos"))]
        Ok(Status::Unsupported)
    }

    /// Open the matching Settings pane. Only supported drag targets show a panel.
    pub fn open_settings(self) -> Result<Status, Error> {
        #[cfg(target_os = "macos")]
        return decode(unsafe { MPGOpenSettings(self) });
        #[cfg(not(target_os = "macos"))]
        Ok(Status::Unsupported)
    }

    /// Dismiss this permission's panel without changing the system setting.
    pub fn dismiss(self) -> Result<Status, Error> {
        #[cfg(target_os = "macos")]
        return decode(unsafe { MPGDismiss(self) });
        #[cfg(not(target_os = "macos"))]
        Ok(Status::Unsupported)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn status_is_not_a_boolean_success_code() {
        assert_eq!(decode(0), Ok(Status::Unsupported));
        assert_eq!(decode(1), Ok(Status::Required));
        assert_eq!(decode(2), Ok(Status::Guiding));
        assert_eq!(decode(3), Ok(Status::Granted));
        assert_eq!(decode(-1), Err(Error::OpenFailed));
        assert_eq!(decode(-2), Err(Error::WrongThread));
        for (i, name) in ["requesting", "denied", "restricted", "limited", "manual"]
            .iter()
            .enumerate()
        {
            assert_eq!(decode(4 + i as i32).unwrap().as_str(), *name);
        }
        assert_eq!(decode(-3), Err(Error::MissingUsageDescription));
        assert_eq!(decode(-4), Err(Error::InvalidHost));
        assert_eq!(decode(-5), Err(Error::RequestFailed));
        assert_eq!(decode(-6), Err(Error::InvalidTarget));
        assert_eq!(decode(9), Err(Error::UnexpectedStatus));
    }

    #[cfg(target_os = "macos")]
    #[test]
    fn rejects_background_calls_before_touching_system_ui() {
        std::thread::spawn(|| {
            let p = Permission::ScreenRecording;
            assert_eq!(p.request(), Err(Error::WrongThread));
            assert_eq!(p.status(), Err(Error::WrongThread));
            assert_eq!(p.open_settings(), Err(Error::WrongThread));
            assert_eq!(p.dismiss(), Err(Error::WrongThread));
        })
        .join()
        .unwrap();
    }
}
