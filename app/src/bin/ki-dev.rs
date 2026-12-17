//! Commands for tests, the eval and troubleshooting from a source checkout. Not installed:
//!
//!   ki-dev daemon                 run the app (like the login service does)
//!   ki-dev toggle | show | hide | quit
//!   ki-dev dev [TEXT]             open one popup with TEXT as the selection
//!   ki-dev ask [--selection T] [--root DIR | --recent DIR] [--model P/M] [--effort E] [--script F] QUESTION
//!   ki-dev models [PROVIDER]
//!   ki-dev autostart [on|off]
//!   ki-dev uninstall

use ki::{cli, ipc, platform};

fn fail(e: impl std::fmt::Display) -> ! {
    eprintln!("ki-dev: {e:#}");
    std::process::exit(1);
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let command = args.first().map(String::as_str).unwrap_or("");
    let rest = args.get(1..).unwrap_or_default();
    match command {
        "daemon" => ki::run_daemon(),
        "dev" => ki::run_dev(rest.first().cloned()),
        "ask" => cli::ask(rest).unwrap_or_else(|e| fail(format!("{e:#}"))),
        "models" => cli::models(rest).unwrap_or_else(|e| fail(format!("{e:#}"))),
        "toggle" | "show" => ipc::send_starting(command).unwrap_or_else(|e| fail(format!("{e:#}"))),
        "hide" | "quit" => ipc::send(command).unwrap_or_else(|e| fail(format!("{e:#}"))),
        "autostart" => {
            let session = platform::session();
            if let Some(on) = rest.first().and_then(|a| match a.as_str() {
                "on" => Some(true),
                "off" => Some(false),
                _ => None,
            }) {
                session.set_start_at_login(on).unwrap_or_else(|e| fail(format!("{e:#}")));
            }
            let note = if session.start_at_login_available() { "" } else { " (not available in this session)" };
            println!("start at login: {}{note}", if session.start_at_login() { "on" } else { "off" });
        }
        "uninstall" => {
            let _ = ipc::send("quit");
            platform::uninstall().unwrap_or_else(|e| fail(format!("{e:#}"))).iter().for_each(|l| println!("{l}"));
        }
        _ => {
            eprintln!(
                "usage: ki-dev daemon | toggle | show | hide | quit | dev [TEXT] | ask … | models [PROVIDER] | autostart [on|off] | uninstall"
            );
            std::process::exit(2);
        }
    }
}
