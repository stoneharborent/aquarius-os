// What arrives when somebody presses keys, by the real keyboard program.
//
// tests/test-keys-arrive.sh puts this file into the folder where xremap keeps its own tests and
// runs it there. So the rules are read, and the keys are traded, by exactly the code that does
// it on the computer. Nothing here knows how a rule works.
use super::parse_config_for_test;
use crate::action::Action;
use crate::client::{Client, WMClient, WindowInfo};
use crate::config::Config;
use crate::device::InputDeviceInfo;
use crate::event::{Event, KeyEvent, KeyValue};
use crate::event_handler::EventHandler;
use evdev::KeyCode as Key;
use nix::sys::timerfd::{ClockId, TimerFd, TimerFlags};
use std::{env, fs, path::PathBuf, rc::Rc, str::FromStr, time::Duration};

// The keys that have another name in the table than in Linux.
const NAMES: [(&str, &str); 12] = [
    ("[", "LEFTBRACE"), ("]", "RIGHTBRACE"), ("\\", "BACKSLASH"), ("/", "SLASH"),
    (",", "COMMA"), (".", "DOT"), ("=", "EQUAL"), ("-", "MINUS"),
    ("`", "GRAVE"), ("Return", "ENTER"), ("Escape", "ESC"), ("Print", "SYSRQ"),
];
// The ones that are held, in the order in which they are written down.
const HELD: [(&str, [Key; 2]); 4] = [
    ("Control", [Key::KEY_LEFTCTRL, Key::KEY_RIGHTCTRL]),
    ("Alt", [Key::KEY_LEFTALT, Key::KEY_RIGHTALT]),
    ("Shift", [Key::KEY_LEFTSHIFT, Key::KEY_RIGHTSHIFT]),
    ("Super", [Key::KEY_LEFTMETA, Key::KEY_RIGHTMETA]),
];

// The window in front.
struct InFront(String);
impl Client for InFront {
    fn supported(&mut self) -> bool { true }
    fn current_application(&mut self) -> Option<String> { Some(self.0.clone()) }
    fn current_window(&mut self) -> Option<String> { None }
    fn window_list(&mut self) -> anyhow::Result<Vec<WindowInfo>> { Ok(vec![]) }
    fn close_windows_by_app_class(&mut self, _: &str) -> anyhow::Result<()> { Ok(()) }
}

// Beside the space bar an Apple keyboard has Command, and a PC keyboard has Alt in its place.
struct Keyboard { name: &'static str, command: [Key; 2], option: Key }
const KEYBOARDS: [Keyboard; 2] = [
    Keyboard { name: "Apple Internal Keyboard", command: [Key::KEY_LEFTMETA, Key::KEY_RIGHTMETA], option: Key::KEY_LEFTALT },
    Keyboard { name: "Logitech K780", command: [Key::KEY_LEFTALT, Key::KEY_RIGHTALT], option: Key::KEY_LEFTMETA },
];

fn pressed(name: &str, keyboard: &Keyboard) -> Key {
    match name {
        "Command" => keyboard.command[0],
        "Right-Command" => keyboard.command[1],
        "Option" => keyboard.option,
        "Control" => Key::KEY_LEFTCTRL,
        "Shift" => Key::KEY_LEFTSHIFT,
        _ => {
            let linux = NAMES.iter().find(|(ours, _)| *ours == name).map_or(name.to_uppercase(), |(_, linux)| linux.to_string());
            Key::from_str(&format!("KEY_{linux}")).unwrap_or_else(|_| panic!("there is no key {name}"))
        }
    }
}

fn written(key: Key, held: &[Key]) -> String {
    let linux = format!("{key:?}").replace("KEY_", "");
    let name = NAMES.iter().find(|(_, theirs)| *theirs == linux).map_or(linux.as_str(), |(ours, _)| ours);
    let mut words: Vec<&str> = HELD.iter().filter(|(_, keys)| keys.iter().any(|key| held.contains(key))).map(|(word, _)| *word).collect();
    words.push(name);
    words.join(" ")
}

// Everything goes down one after the other, and up again the other way round.
fn arrives(rules: &Config, app: &str, chord: &str, keyboard: &Keyboard) -> String {
    let device = Rc::new(InputDeviceInfo { name: keyboard.name.into(), path: PathBuf::from("/dev/input/event0"), vendor: 0, product: 0 });
    let event = |key: Key, value| Event::KeyEvent(device.clone(), KeyEvent::new(key, value));
    let keys: Vec<Key> = chord.split_whitespace().map(|name| pressed(name, keyboard)).collect();
    let down = keys.iter().map(|key| event(*key, KeyValue::Press));
    let events: Vec<Event> = down.chain(keys.iter().rev().map(|key| event(*key, KeyValue::Release))).collect();

    let timer = TimerFd::new(ClockId::CLOCK_MONOTONIC, TimerFlags::empty()).unwrap();
    let mut program = EventHandler::new(timer, &rules.default_mode, Duration::ZERO, None);
    let mut window = WMClient::new("in front", Box::new(InFront(app.into())), false);
    let (mut held, mut heard) = (vec![], vec![]);
    for action in program.on_events(events, rules, &mut window).unwrap() {
        let Action::KeyEvent(KeyEvent { key, value }) = action else { continue };
        let is_held = HELD.iter().any(|(_, keys)| keys.contains(&key));
        match value {
            KeyValue::Press if is_held => held.push(key),
            KeyValue::Press => heard.push(written(key, &held)),
            KeyValue::Release => held.retain(|other| *other != key),
            KeyValue::Repeat => {}
        }
    }
    assert!(held.is_empty(), "{chord} in {app}: {held:?} stays down on {}", keyboard.name);
    heard.join(", ")
}

// Capitals don't matter in the table, and neither does the order of the keys that are held.
fn alike(text: &str) -> Vec<String> {
    let mut words: Vec<String> = text.split_whitespace().map(str::to_uppercase).collect();
    words.sort();
    words
}

#[test]
fn keys_arrive() {
    let read = |name: &str| fs::read_to_string(env::var(name).unwrap()).unwrap();
    let (rules, table) = (parse_config_for_test(&read("AQ_RULES")), read("AQ_TABLE"));
    let (mut asked, mut wrong) = (0, 0);
    for line in table.lines().filter(|line| !line.trim().is_empty() && !line.starts_with('#')) {
        let [app, chord, wanted] = line.split('|').map(str::trim).collect::<Vec<_>>()[..] else {
            panic!("this line doesn't have three parts: {line}")
        };
        for keyboard in &KEYBOARDS {
            asked += 1;
            let got = arrives(&rules, app, chord, keyboard);
            if alike(&got) != alike(wanted) {
                wrong += 1;
                println!("  FAIL {chord} in {app}: {got} arrives, not {wanted} ({})", keyboard.name);
            }
        }
    }
    println!("  {asked} key presses, {wrong} of them wrong");
    assert!(asked > 0 && wrong == 0);
}
