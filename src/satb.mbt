///|
/// 按声部查找分谱。找不到返回 None。
pub fn find_part(score : Score, voice : Voice) -> Part? {
  for p in score.parts {
    if p.voice == voice {
      return Some(p)
    }
  }
  None
}

///|
/// 检查一个声部的全部音符是否在常规音域内，
/// 返回所有越界记录。没有越界返回空数组。
pub fn check_range(part : Part) -> Array[RangeViolation] {
  let (low, high) = voice_range(part.voice)
  let out : Array[RangeViolation] = []
  let mut idx = 0
  for note in part.notes {
    if !note.is_rest && (note.midi < low || note.midi > high) {
      out.push(RangeViolation::{
        voice: part.voice,
        bar: note.bar,
        index: idx,
        midi: note.midi,
        low,
        high,
      })
    }
    idx += 1
  }
  out
}

///|
/// 检查整首乐谱所有声部的音域，返回所有越界记录。
pub fn check_score_ranges(score : Score) -> Array[RangeViolation] {
  let out : Array[RangeViolation] = []
  for p in score.parts {
    for v in check_range(p) {
      out.push(v)
    }
  }
  out
}

///|
/// 一个音符的可读写法，例如 5(G4)、#4'(C#5)、0(休止)。
/// 时值不是四分音符时，在后面注明四分之一拍数，
/// 例如附点音符写作 5.(G4)x6/4。
pub fn format_note(note : Note) -> String {
  if note.is_rest {
    "0(休止)"
  } else {
    let mut s = note.display + "(" + note_name(note.midi) + ")"
    if note.beats_x4 != 4 {
      s = s + "x" + note.beats_x4.to_string() + "/4"
    }
    s
  }
}

///|
/// 一个声部的可读写法，例如：
/// 女高 Soprano: 5(G4) 3(E4) 2(D4) 1(C4) | 2(D4)x16/4
pub fn format_part(part : Part) -> String {
  let pieces : Array[String] = []
  let mut bar = 0
  for note in part.notes {
    if note.bar != bar {
      if bar != 0 {
        pieces.push("|")
      }
      bar = note.bar
    }
    pieces.push(format_note(note))
  }
  voice_name(part.voice) +
  " " +
  voice_english(part.voice) +
  ": " +
  pieces.join(" ")
}

///|
/// 整首乐谱的可读摘要：调号、拍号、各声部分谱、音域检查结果。
/// 越界的音会逐条列出声部、小节、序号和音名。
pub fn format_score(score : Score) -> String {
  let buf = StringBuilder()
  buf.write_string("调号 1=")
  buf.write_string(score.key.tonic_name)
  buf.write_string("  拍号 ")
  buf.write_string(score.beats_per_bar.to_string())
  buf.write_string("/")
  buf.write_string(score.beat_unit.to_string())
  buf.write_string("\n")
  for p in score.parts {
    buf.write_string(format_part(p))
    buf.write_string("\n")
  }
  let bad = check_score_ranges(score)
  if bad.length() == 0 {
    buf.write_string("音域检查：通过，共 0 处越界")
  } else {
    buf.write_string("音域检查：发现 ")
    buf.write_string(bad.length().to_string())
    buf.write_string(" 处越界\n")
    for v in bad {
      buf.write_string("  ")
      buf.write_string(voice_name(v.voice))
      buf.write_string(" 第")
      buf.write_string(v.bar.to_string())
      buf.write_string("小节 第")
      buf.write_string((v.index + 1).to_string())
      buf.write_string("个音 ")
      buf.write_string(note_name(v.midi))
      buf.write_string(" 超出 ")
      buf.write_string(v.low.to_string())
      buf.write_string("-")
      buf.write_string(v.high.to_string())
      buf.write_string("\n")
    }
  }
  buf.to_string()
}
