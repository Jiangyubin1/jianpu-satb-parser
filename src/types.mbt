///|
/// 声部：混声合唱的四个声部。
#derive(Eq, Debug)
pub(all) enum Voice {
  Soprano
  Alto
  Tenor
  Bass
}

///|
/// 调号：`1=C` 中的 C、`1=bE` 中的 bE。
/// `tonic_midi` 是 1 音（do）在中央 C 附近八度的 MIDI 号，
/// 例如 1=C 时为 60（C4），1=bE 时为 63（Eb4）。
#derive(Eq, Debug)
pub(all) struct Key {
  tonic_name : String
  tonic_pc : Int32
  tonic_midi : Int32
}

///|
/// 一个音符或休止符。
/// `beats_x4` 是时值，以四分之一拍为单位：四分音符为 4，
/// 附点四分音符为 6，八分音符为 2，十六分音符为 1。
/// `display` 是原始记谱 token，例如 "5"、"#4'"、"0"，用于回显。
/// `lyric` 仅女高声部的音符有值，其余为空字符串。
#derive(Eq, Debug)
pub(all) struct Note {
  degree : Int32
  accidental : Int32
  octave : Int32
  midi : Int32
  beats_x4 : Int32
  bar : Int32
  is_rest : Bool
  display : String
  lyric : String
}

///|
/// 一个声部的全部音符。
#derive(Eq, Debug)
pub(all) struct Part {
  voice : Voice
  notes : Array[Note]
}

///|
/// 一首乐谱的解析结果。
#derive(Eq, Debug)
pub(all) struct Score {
  key : Key
  beats_per_bar : Int32
  beat_unit : Int32
  parts : Array[Part]
}

///|
/// 一处音域越界：某声部的某个音超出了该声部的常规音域。
/// `index` 是该音在声部内的序号，从 0 开始。
#derive(Eq, Debug)
pub(all) struct RangeViolation {
  voice : Voice
  bar : Int32
  index : Int32
  midi : Int32
  low : Int32
  high : Int32
}

///|
/// 声部的中文名。
pub fn voice_name(voice : Voice) -> String {
  match voice {
    Soprano => "女高"
    Alto => "女低"
    Tenor => "男高"
    Bass => "男低"
  }
}

///|
/// 声部的英文名。
pub fn voice_english(voice : Voice) -> String {
  match voice {
    Soprano => "Soprano"
    Alto => "Alto"
    Tenor => "Tenor"
    Bass => "Bass"
  }
}

///|
/// 声部的常规音域（MIDI 号，含端点）。
/// 取值采用合唱写作中常用的 SATB 音域，
/// 与 satb-harmonizer 等同类工具一致：
/// 女高 C4–A5，女低 G3–D5，男高 C3–A4，男低 E2–E4。
pub fn voice_range(voice : Voice) -> (Int32, Int32) {
  match voice {
    Soprano => (60, 81)
    Alto => (55, 74)
    Tenor => (48, 69)
    Bass => (40, 64)
  }
}
