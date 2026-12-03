///|
/// 按行切分文本（分隔符为换行，不保留换行符本身）。
/// 不用标准库的 split，改用 to_array + StringBuilder 的定式写法，
/// 与已发布的 MoonBit 项目中常见的文本处理方式一致。
pub fn split_lines(text : String) -> Array[String] {
  let chars = text.to_array()
  let out : Array[String] = []
  let buf = StringBuilder()
  for c in chars {
    if c == '\n' {
      out.push(buf.to_string())
      buf.reset()
    } else if c != '\r' {
      buf.write_char(c)
    }
  }
  out.push(buf.to_string())
  out
}

///|
/// 按空白切分文本（空格、制表符、换行都算分隔符），丢弃空字段。
pub fn split_whitespace(text : String) -> Array[String] {
  let chars = text.to_array()
  let out : Array[String] = []
  let buf = StringBuilder()
  let mut has = false
  for c in chars {
    if c == ' ' || c == '\t' || c == '\n' || c == '\r' {
      if has {
        out.push(buf.to_string())
        buf.reset()
        has = false
      }
    } else {
      buf.write_char(c)
      has = true
    }
  }
  if has {
    out.push(buf.to_string())
  }
  out
}

///|
/// 去掉首尾的 ASCII 空白（空格、制表符、回车、换行）。
pub fn trim_ascii(s : String) -> String {
  let chars = s.to_array()
  let buf = StringBuilder()
  let mut i = 0
  while i < chars.length() &&
        (
          chars[i] == ' ' ||
          chars[i] == '\t' ||
          chars[i] == '\r' ||
          chars[i] == '\n'
        ) {
    i += 1
  }
  let mut j = chars.length()
  while j > i &&
        (
          chars[j - 1] == ' ' ||
          chars[j - 1] == '\t' ||
          chars[j - 1] == '\r' ||
          chars[j - 1] == '\n'
        ) {
    j -= 1
  }
  while i < j {
    buf.write_char(chars[i])
    i += 1
  }
  buf.to_string()
}

///|
/// 只含十进制数字的字符串转整数，否则返回 None。
fn parse_int(s : String) -> Int32? {
  let chars = s.to_array()
  if chars.length() == 0 {
    return None
  }
  let mut v = 0
  for c in chars {
    if c < '0' || c > '9' {
      return None
    }
    v = v * 10 + (c.to_int() - '0'.to_int())
  }
  Some(v)
}

///|
/// 解析拍号，例如 "4/4" -> (4, 4)。
/// 拍数只接受 1–12，单位只接受 2、4、8。
fn parse_time_signature(tok : String) -> Result[(Int32, Int32), String] {
  let chars = tok.to_array()
  let top_buf = StringBuilder()
  let bottom_buf = StringBuilder()
  let mut seen_slash = false
  let mut has_slash = false
  for c in chars {
    if c == '/' {
      if has_slash {
        return Err("拍号只能有一个斜线：\{tok}")
      }
      has_slash = true
      seen_slash = true
    } else if seen_slash {
      bottom_buf.write_char(c)
    } else {
      top_buf.write_char(c)
    }
  }
  if !has_slash {
    return Err("拍号应为 4/4 的形式：\{tok}")
  }
  let beats = match parse_int(top_buf.to_string()) {
    Some(v) => v
    None => -1
  }
  let unit = match parse_int(bottom_buf.to_string()) {
    Some(v) => v
    None => -1
  }
  if beats == -1 || unit == -1 {
    return Err("拍号的拍数和单位都必须是数字：\{tok}")
  }
  if beats < 1 || beats > 12 {
    return Err("拍号的拍数应在 1–12 之间：\{tok}")
  }
  if unit != 2 && unit != 4 && unit != 8 {
    return Err("拍号的单位只支持 2、4、8：\{tok}")
  }
  Ok((beats, unit))
}

///|
/// 解析表头行，例如 "1=C 4/4" 或 "1=bE"。
/// 返回（调号，每小节拍数，每拍单位）。不写拍号时默认为 4/4。
pub fn parse_header(line : String) -> Result[(Key, Int32, Int32), String] {
  let tokens = split_whitespace(line)
  if tokens.length() == 0 {
    return Err("表头为空")
  }
  let first = tokens[0]
  let chars = first.to_array()
  if chars.length() < 3 || chars[0] != '1' || chars[1] != '=' {
    return Err(
      "第一行应为调号表头，例如 1=C 4/4，实际是：\{first}",
    )
  }
  let buf = StringBuilder()
  let mut i = 2
  while i < chars.length() {
    buf.write_char(chars[i])
    i += 1
  }
  let key = match parse_key(buf.to_string()) {
    Ok(k) => k
    Err(e) => return Err(e)
  }
  let mut beats = 4
  let mut unit = 4
  if tokens.length() >= 2 {
    let (b, u) = match parse_time_signature(tokens[1]) {
      Ok(t) => t
      Err(e) => return Err(e)
    }
    beats = b
    unit = u
  }
  if tokens.length() > 2 {
    return Err("表头有多余内容：\{line}")
  }
  Ok((key, beats, unit))
}

///|
/// 声部名转声部。中文和英文都接受：
/// 女高/Soprano、女低/Alto、男高/Tenor、男低/Bass。
fn voice_of_label(label : String) -> Voice? {
  match label {
    "女高" => Some(Soprano)
    "Soprano" => Some(Soprano)
    "女低" => Some(Alto)
    "Alto" => Some(Alto)
    "男高" => Some(Tenor)
    "Tenor" => Some(Tenor)
    "男低" => Some(Bass)
    "Bass" => Some(Bass)
    _ => None
  }
}

///|
/// 解析单个记谱 token，例如 "5"、"#4'"、"b7,"、"5."、"5_"、"0"。
/// `bar` 是该 token 所在的小节号（从 1 开始）。
/// 不支持的写法一律返回 Err，并带上 token 原文。
pub fn parse_note_token(
  tok : String,
  key : Key,
  bar : Int32,
) -> Result[Note, String] {
  let chars = tok.to_array()
  if chars.length() == 0 {
    return Err("空 token")
  }
  let mut i = 0
  let mut acc = 0
  if chars[0] == '#' {
    acc = 1
    i = 1
  } else if chars[0] == 'b' {
    acc = -1
    i = 1
  }
  if i >= chars.length() {
    return Err("音符缺少音级：\{tok}")
  }
  let d = chars[i]
  let mut is_rest = false
  let mut degree = 0
  if d == '0' {
    is_rest = true
    i += 1
  } else if d >= '1' && d <= '7' {
    degree = d.to_int() - '0'.to_int()
    i += 1
  } else {
    return Err("音级必须是 0–7：\{tok}")
  }
  if is_rest && acc != 0 {
    return Err("休止符不能带升降号：\{tok}")
  }
  let mut octave = 0
  while i < chars.length() && (chars[i] == '\'' || chars[i] == ',') {
    if chars[i] == '\'' {
      octave += 1
    } else {
      octave -= 1
    }
    i += 1
  }
  if is_rest && octave != 0 {
    return Err("休止符不能带高低音点：\{tok}")
  }
  let mut beats_x4 = 4
  if i < chars.length() && chars[i] == '.' {
    beats_x4 = 6
    i += 1
  } else {
    let mut under = 0
    while i < chars.length() && chars[i] == '_' {
      under += 1
      i += 1
    }
    if under == 1 {
      beats_x4 = 2
    } else if under == 2 {
      beats_x4 = 1
    } else if under > 2 {
      return Err("下划线最多两条：\{tok}")
    }
  }
  if i != chars.length() {
    return Err("音符有多余字符：\{tok}")
  }
  let midi = if is_rest { 0 } else { degree_to_midi(key, degree, acc, octave) }
  Ok(Note::{
    degree,
    accidental: acc,
    octave,
    midi,
    beats_x4,
    bar,
    is_rest,
    display: tok,
    lyric: "",
  })
}

///|
/// 解析一行声部，例如 "女高: 5 3 2 1 | 2 - - -"。
/// 逐小节校验拍数：每小节的时值之和必须等于拍号规定的拍数，
/// 否则返回 Err 并指出小节号。延音线 "-" 必须单独成 token，
/// 表示把前一个音延长一拍。
pub fn parse_voice_line(
  label : String,
  content : String,
  key : Key,
  beats_per_bar : Int32,
) -> Result[Part, String] {
  let voice = match voice_of_label(label) {
    Some(v) => v
    None =>
      return Err(
        "不认识的声部名：\{label}，请用 女高/女低/男高/男低",
      )
  }
  let tokens = split_whitespace(content)
  if tokens.length() == 0 {
    return Err("声部 \{label} 没有音符")
  }
  let notes : Array[Note] = []
  let mut bar = 1
  let mut bar_units = 0
  let need_units = beats_per_bar * 4
  for tok in tokens {
    if tok == "|" {
      if bar_units != need_units {
        return Err(
          "声部 \{label} 第 \{bar} 小节共 \{bar_units} 个四分之一拍，应为 \{need_units} 个",
        )
      }
      bar += 1
      bar_units = 0
    } else if tok == "-" {
      match notes.pop() {
        None =>
          return Err(
            "声部 \{label} 第 \{bar} 小节：延音线 - 前面没有音符",
          )
        Some(prev) => {
          let ext = Note::{
            degree: prev.degree,
            accidental: prev.accidental,
            octave: prev.octave,
            midi: prev.midi,
            beats_x4: prev.beats_x4 + 4,
            bar: prev.bar,
            is_rest: prev.is_rest,
            display: prev.display,
            lyric: prev.lyric,
          }
          notes.push(ext)
          bar_units += 4
        }
      }
    } else {
      let note = match parse_note_token(tok, key, bar) {
        Ok(n) => n
        Err(e) => return Err(e)
      }
      bar_units += note.beats_x4
      notes.push(note)
    }
  }
  if bar_units != need_units {
    return Err(
      "声部 \{label} 第 \{bar} 小节共 \{bar_units} 个四分之一拍，应为 \{need_units} 个",
    )
  }
  Ok(Part::{ voice, notes, })
}

///|
/// 把歌词文本切成音节。
/// 规则：连续的 ASCII 字母/数字算一个音节（例如 "la"），
/// 每个非 ASCII 字符（汉字等）单独算一个音节，
/// 空白和 ASCII 标点只起分隔作用。
/// 例如 "橘子酸酸的" -> ["橘", "子", "酸", "酸", "的"]。
pub fn split_lyrics(text : String) -> Array[String] {
  let chars = text.to_array()
  let out : Array[String] = []
  let buf = StringBuilder()
  let mut has_ascii = false
  for c in chars {
    if (c >= 'a' && c <= 'z') ||
      (c >= 'A' && c <= 'Z') ||
      (c >= '0' && c <= '9') {
      buf.write_char(c)
      has_ascii = true
    } else if c == ' ' || c == '\t' {
      if has_ascii {
        out.push(buf.to_string())
        buf.reset()
        has_ascii = false
      }
    } else if c.to_int() > 127 {
      if has_ascii {
        out.push(buf.to_string())
        buf.reset()
        has_ascii = false
      }
      out.push(char_string(c))
    } else if has_ascii {
      out.push(buf.to_string())
      buf.reset()
      has_ascii = false
    }
  }
  if has_ascii {
    out.push(buf.to_string())
  }
  out
}

///|
/// 在一行里找第一个冒号（半角 : 或全角 ：），
/// 返回（冒号前的标签，冒号后的内容），都已去掉首尾空白。
/// 找不到冒号返回 None。
fn split_label(line : String) -> (String, String)? {
  let chars = line.to_array()
  let mut i = 0
  while i < chars.length() {
    if chars[i] == ':' || chars[i] == '：' {
      let left_buf = StringBuilder()
      let mut a = 0
      while a < i {
        left_buf.write_char(chars[a])
        a += 1
      }
      let right_buf = StringBuilder()
      let mut b = i + 1
      while b < chars.length() {
        right_buf.write_char(chars[b])
        b += 1
      }
      return Some(
        (trim_ascii(left_buf.to_string()), trim_ascii(right_buf.to_string())),
      )
    }
    i += 1
  }
  None
}

///|
/// 解析整首乐谱文本（格式见 GRAMMAR.md）。
/// 第一行（非空、非注释行）必须是调号表头，例如 "1=C 4/4"；
/// 其后每行是一个声部（"女高: ..."）或一行歌词（"歌词: ..."）。
/// 歌词按顺序对到女高声部非休止的音符上，数量必须一致，
/// 否则返回 Err。所有错误都带行号或声部名，便于定位。
pub fn parse_score(text : String) -> Result[Score, String] {
  let lines = split_lines(text)
  // 第一遍：找表头（第一行非空、非注释行）。
  let mut header_line = -1
  let mut line_no = 0
  for raw in lines {
    line_no += 1
    let line = trim_ascii(raw)
    if line.is_empty() {
      continue
    }
    let first = line.to_array()[0]
    if first == '#' {
      continue
    }
    header_line = line_no
    break
  }
  if header_line == -1 {
    return Err("输入为空：第一行应为调号表头，例如 1=C 4/4")
  }
  let (key, beats_per_bar, beat_unit) = match
    parse_header(trim_ascii(lines[header_line - 1])) {
    Ok(h) => h
    Err(e) => return Err(e)
  }
  // 第二遍：解析声部和歌词。
  let mut parts : Array[Part] = []
  let mut lyrics_text : String? = None
  line_no = 0
  for raw in lines {
    line_no += 1
    if line_no <= header_line {
      continue
    }
    let line = trim_ascii(raw)
    if line.is_empty() {
      continue
    }
    let first = line.to_array()[0]
    if first == '#' {
      continue
    }
    let split = split_label(line)
    match split {
      None =>
        return Err(
          "第 \{line_no} 行缺少冒号，应为“声部名: 音符 ...”：\{line}",
        )
      Some((label, content)) =>
        if label == "歌词" || label == "Lyrics" {
          match lyrics_text {
            Some(_) => return Err("第 \{line_no} 行：歌词只能写一行")
            None => lyrics_text = Some(content)
          }
        } else {
          let part = match
            parse_voice_line(label, content, key, beats_per_bar) {
            Ok(p) => p
            Err(e) => return Err(e)
          }
          for p in parts {
            if p.voice == part.voice {
              return Err("第 \{line_no} 行：声部 \{label} 重复出现")
            }
          }
          parts.push(part)
        }
    }
  }
  if parts.length() == 0 {
    return Err(
      "没有找到任何声部：表头之后应至少有一行“声部名: 音符 ...”）",
    )
  }
  // 歌词对位：只对女高声部，数量必须与非休止音符一致。
  match lyrics_text {
    None => ()
    Some(lyrics) => {
      let mut soprano_idx = -1
      let mut i = 0
      while i < parts.length() {
        if parts[i].voice == Soprano {
          soprano_idx = i
        }
        i += 1
      }
      if soprano_idx == -1 {
        return Err("写了歌词，但没有女高声部可以对歌词")
      }
      let syllables = split_lyrics(lyrics)
      let soprano = parts[soprano_idx]
      let mut need = 0
      for n in soprano.notes {
        if !n.is_rest {
          need += 1
        }
      }
      if syllables.length() != need {
        return Err(
          "歌词有 \{syllables.length()} 个音节，但女高声部有 \{need} 个非休止音符，数量不一致",
        )
      }
      let new_notes : Array[Note] = []
      let mut k = 0
      for n in soprano.notes {
        if n.is_rest {
          new_notes.push(n)
        } else {
          new_notes.push(Note::{
            degree: n.degree,
            accidental: n.accidental,
            octave: n.octave,
            midi: n.midi,
            beats_x4: n.beats_x4,
            bar: n.bar,
            is_rest: n.is_rest,
            display: n.display,
            lyric: syllables[k],
          })
          k += 1
        }
      }
      let new_parts : Array[Part] = []
      let mut j = 0
      while j < parts.length() {
        if j == soprano_idx {
          new_parts.push(Part::{ voice: Soprano, notes: new_notes, })
        } else {
          new_parts.push(parts[j])
        }
        j += 1
      }
      parts = new_parts
    }
  }
  Ok(Score::{ key, beats_per_bar, beat_unit, parts, })
}
