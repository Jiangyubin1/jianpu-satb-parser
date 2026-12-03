///|
/// 大调音阶的半音级：1、2、3、4、5、6、7 度相对主音的半音数。
/// 与 Music-Score-Converter 等项目使用的 scaleDegrees 一致，
/// 这是十二平均律大调的通用事实，不是复制代码。
pub fn scale_steps() -> Array[Int32] {
  [0, 2, 4, 5, 7, 9, 11]
}

///|
/// 字母音名的半音基数（以 C 为 0）。
/// 找不到的字母返回 None。
pub fn letter_base(letter : Char) -> Int32? {
  match letter {
    'C' => Some(0)
    'D' => Some(2)
    'E' => Some(4)
    'F' => Some(5)
    'G' => Some(7)
    'A' => Some(9)
    'B' => Some(11)
    _ => None
  }
}

///|
/// 把单个字符拼成单字符字符串（StringBuilder 的定式写法）。
pub fn char_string(c : Char) -> String {
  let buf = StringBuilder()
  buf.write_char(c)
  buf.to_string()
}

///|
/// 解析调号文本，例如 "C"、"bE"、"Eb"、"F#"。
/// 升号写在字母后（F#），降号可写在字母前（bE，简谱常用）
/// 或字母后（Eb），两种都接受。返回的调名统一为后置形式，
/// 例如输入 "bE" 得到 "Eb"。
pub fn parse_key(text : String) -> Result[Key, String] {
  let chars = text.to_array()
  if chars.length() == 0 {
    return Err("调号为空")
  }
  let mut i = 0
  let mut acc = 0
  if chars[0] == 'b' {
    acc = -1
    i = 1
  }
  if i >= chars.length() {
    return Err("调号缺少音名：\{text}")
  }
  let letter = chars[i]
  let base = match letter_base(letter) {
    Some(v) => v
    None => -1
  }
  if base == -1 {
    return Err("调号音名必须是 C D E F G A B 之一：\{text}")
  }
  i += 1
  if i < chars.length() {
    if chars[i] == '#' {
      acc = 1
      i += 1
    } else if chars[i] == 'b' {
      acc = -1
      i += 1
    } else {
      return Err("调号有多余字符：\{text}")
    }
  }
  if i != chars.length() {
    return Err("调号格式错误：\{text}")
  }
  let mut pc = base + acc
  if pc < 0 {
    pc += 12
  } else if pc >= 12 {
    pc -= 12
  }
  let name = if acc == -1 {
    char_string(letter) + "b"
  } else if acc == 1 {
    char_string(letter) + "#"
  } else {
    char_string(letter)
  }
  Ok(Key::{ tonic_name: name, tonic_pc: pc, tonic_midi: 60 + pc, })
}

///|
/// 把简谱音级换算成 MIDI 号。
/// `degree` 为 1–7，`accidental` 为 -1、0 或 1，
/// `octave` 为高音点数减去低音点数（`1'` 为 1，`1,` 为 -1）。
/// 主音定在中央 C 附近的八度：1=C 时 1 音为 C4（60）。
pub fn degree_to_midi(
  key : Key,
  degree : Int32,
  accidental : Int32,
  octave : Int32,
) -> Int32 {
  key.tonic_midi + scale_steps()[degree - 1] + accidental + octave * 12
}

///|
/// MIDI 号对应的音名，例如 60 -> "C4"，61 -> "C#4"。
/// 黑键统一用升号拼写（v1 的约定，见 GRAMMAR.md）。
pub fn note_name(midi : Int32) -> String {
  let names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
  let mut pc = midi % 12
  if pc < 0 {
    pc += 12
  }
  let octave = (midi - pc) / 12 - 1
  names[pc] + octave.to_string()
}
