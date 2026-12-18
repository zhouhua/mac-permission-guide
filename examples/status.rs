use mac_permission_guide::{Error, Permission};

fn main() -> Result<(), Error> {
    // Read only. Opening Settings belongs in the host's button handler.
    println!("{}", Permission::ScreenRecording.status()?.as_str());
    Ok(())
}
