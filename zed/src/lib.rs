use zed_extension_api::{self as zed, Os, Result};

struct AbyssExtension;

impl AbyssExtension {
    fn resolve_binary(worktree: &zed::Worktree) -> String {
        let (os, _) = zed::current_platform();
        let binary = match os {
            Os::Windows => "abyssls.exe",
            _ => "abyssls",
        };
        if let Some(found) = worktree.which(binary) {
            return found;
        }
        let env = worktree.shell_env();
        let sep = match os {
            Os::Windows => "\\",
            _ => "/",
        };
        if let Some((_, dir)) = env.iter().find(|(k, _)| k == "ABYSS_INSTALL_DIR") {
            if !dir.is_empty() {
                return format!("{dir}{sep}bin{sep}{binary}");
            }
        }
        let home_key = match os {
            Os::Windows => "USERPROFILE",
            _ => "HOME",
        };
        if let Some((_, home)) = env.iter().find(|(k, _)| k == home_key) {
            if !home.is_empty() {
                return format!("{home}{sep}.abyss{sep}bin{sep}{binary}");
            }
        }
        binary.to_string()
    }
}

impl zed::Extension for AbyssExtension {
    fn new() -> Self {
        Self
    }

    fn language_server_command(
        &mut self,
        language_server_id: &zed::LanguageServerId,
        worktree: &zed::Worktree,
    ) -> Result<zed::Command> {
        if language_server_id.as_ref() != "abyssls" {
            return Err(format!("unknown language server: {}", language_server_id.as_ref()));
        }
        Ok(zed::Command {
            command: Self::resolve_binary(worktree),
            args: vec!["--stdio".to_string()],
            env: worktree.shell_env(),
        })
    }
}

zed::register_extension!(AbyssExtension);
