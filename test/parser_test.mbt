///|
/// 与 cmd/main 演示相同的输入：两小节 1=C 4/4 示意片段。
fn demo_text() -> String {
  let s =
    #| 1=C 4/4
    #| 女高: 5 3 2 1 | 2 - - -
    #| 女低: 1 1 1 1 | 1 - - -
    #| 男高: 3 3 3 3 | 3 - - -
    #| 男低: 1 1 1 1 | 1 - - -
    #| 歌词: 橘子酸酸的
  s
}

///|
/// 从解析结果里取指定声部；取不到时返回一个空声部，
/// 后续对 notes.length() 的断言会让测试失败。
/// 这里不用 assert_true，因为普通 fn 里不能调用会 raise 的断言函数。
fn must_part(score : @lib.Score, voice : @lib.Voice) -> @lib.Part {
  match @lib.find_part(score, voice) {
    Some(p) => p
    None => @lib.Part::{ voice, notes: [], }
  }
}

///|
test "parse demo: four parts" {
  match @lib.parse_score(demo_text()) {
    Ok(score) => {
      assert_eq(score.parts.length(), 4)
      assert_eq(score.key.tonic_name, "C")
      assert_eq(score.beats_per_bar, 4)
      assert_eq(score.beat_unit, 4)
      assert_eq(must_part(score, @lib.Voice::Soprano).notes.length(), 5)
      assert_eq(must_part(score, @lib.Voice::Alto).notes.length(), 5)
      assert_eq(must_part(score, @lib.Voice::Tenor).notes.length(), 5)
      assert_eq(must_part(score, @lib.Voice::Bass).notes.length(), 5)
    }
    Err(_) => assert_true(false)
  }
}

///|
test "first soprano note is G4" {
  match @lib.parse_score(demo_text()) {
    Ok(score) => {
      let s = must_part(score, @lib.Voice::Soprano)
      assert_eq(s.notes[0].degree, 5)
      assert_eq(s.notes[0].midi, 67)
      assert_eq(s.notes[0].bar, 1)
      assert_eq(s.notes[0].lyric, "橘")
      assert_eq(s.notes[4].lyric, "的")
      assert_eq(s.notes[4].midi, 62)
    }
    Err(_) => assert_true(false)
  }
}

///|
test "rest and dash" {
  let text =
    #| 1=C 4/4
    #| 女高: 5 0 2 1 | 2 - - -
    #| 女低: 1 1 1 1 | 1 - - -
    #| 男高: 3 3 3 3 | 3 - - -
    #| 男低: 1 1 1 1 | 1 - - -
  match @lib.parse_score(text) {
    Ok(score) => {
      let s = must_part(score, @lib.Voice::Soprano)
      assert_eq(s.notes.length(), 5)
      assert_eq(s.notes[1].is_rest, true)
      assert_eq(s.notes[1].midi, 0)
      assert_eq(s.notes[1].beats_x4, 4)
      assert_eq(s.notes[4].beats_x4, 16)
      assert_eq(s.notes[4].bar, 2)
    }
    Err(_) => assert_true(false)
  }
}

///|
test "key 1=bE transposes" {
  let text =
    #| 1=bE 4/4
    #| 女高: 1 5 7 1' | 1 - - -
    #| 女低: 1 1 1 1 | 1 - - -
    #| 男高: 3 3 3 3 | 3 - - -
    #| 男低: 1 1 1 1 | 1 - - -
  match @lib.parse_score(text) {
    Ok(score) => {
      assert_eq(score.key.tonic_name, "Eb")
      assert_eq(score.key.tonic_midi, 63)
      let s = must_part(score, @lib.Voice::Soprano)
      assert_eq(s.notes[0].midi, 63)
      assert_eq(s.notes[1].midi, 70)
      assert_eq(s.notes[2].midi, 74)
      assert_eq(s.notes[3].midi, 75)
    }
    Err(_) => assert_true(false)
  }
}

///|
test "key 1=G sharp accidental" {
  let text =
    #| 1=G 4/4
    #| 女高: #4 5 6 1' | 1 - - -
    #| 女低: 1 1 1 1 | 1 - - -
    #| 男高: 3 3 3 3 | 3 - - -
    #| 男低: 1 1 1 1 | 1 - - -
  match @lib.parse_score(text) {
    Ok(score) => {
      let s = must_part(score, @lib.Voice::Soprano)
      assert_eq(s.notes[0].midi, 73)
      assert_eq(s.notes[0].accidental, 1)
    }
    Err(_) => assert_true(false)
  }
}

///|
test "octave marks" {
  let text =
    #| 1=C 4/4
    #| 女高: 1' 1, 1 1 | 1 - - -
  match @lib.parse_score(text) {
    Ok(score) => {
      let s = must_part(score, @lib.Voice::Soprano)
      assert_eq(s.notes[0].midi, 72)
      assert_eq(s.notes[1].midi, 48)
      assert_eq(s.notes[2].midi, 60)
    }
    Err(_) => assert_true(false)
  }
}

///|
test "dotted and eighth notes" {
  let text =
    #| 1=C 4/4
    #| 女高: 5. 5_ 5 5 | 5 - - -
  match @lib.parse_score(text) {
    Ok(score) => {
      let s = must_part(score, @lib.Voice::Soprano)
      assert_eq(s.notes[0].beats_x4, 6)
      assert_eq(s.notes[1].beats_x4, 2)
      assert_eq(s.notes[2].beats_x4, 4)
    }
    Err(_) => assert_true(false)
  }
}

///|
test "sixteenth notes" {
  let text =
    #| 1=C 4/4
    #| 女高: 5__ 5__ 5__ 5__ 5 5 5 | 5 - - -
  match @lib.parse_score(text) {
    Ok(score) => {
      let s = must_part(score, @lib.Voice::Soprano)
      assert_eq(s.notes[0].beats_x4, 1)
      assert_eq(s.notes[4].beats_x4, 4)
    }
    Err(_) => assert_true(false)
  }
}

///|
test "find_part returns None when voice is missing" {
  let text =
    #| 1=C 4/4
    #| 女高: 5 3 2 1 | 2 - - -
  match @lib.parse_score(text) {
    Ok(score) => assert_eq(@lib.find_part(score, @lib.Voice::Bass), None)
    Err(_) => assert_true(false)
  }
}

///|
test "range violation: soprano too high" {
  let text =
    #| 1=C 4/4
    #| 女高: 1'' 1 1 1 | 1 - - -
  match @lib.parse_score(text) {
    Ok(score) => {
      let bad = @lib.check_range(must_part(score, @lib.Voice::Soprano))
      assert_eq(bad.length(), 1)
      assert_eq(bad[0].midi, 84)
      assert_eq(bad[0].bar, 1)
      assert_eq(bad[0].index, 0)
    }
    Err(_) => assert_true(false)
  }
}

///|
test "range violation: bass too low" {
  let text =
    #| 1=C 4/4
    #| 男低: 1,, 1 1 1 | 1 - - -
  match @lib.parse_score(text) {
    Ok(score) => {
      let bad = @lib.check_range(must_part(score, @lib.Voice::Bass))
      assert_eq(bad.length(), 1)
      assert_eq(bad[0].midi, 36)
    }
    Err(_) => assert_true(false)
  }
}

///|
test "range ok for demo" {
  match @lib.parse_score(demo_text()) {
    Ok(score) => assert_eq(@lib.check_score_ranges(score).length(), 0)
    Err(_) => assert_true(false)
  }
}

///|
test "bar length error" {
  let text =
    #| 1=C 4/4
    #| 女高: 5 3 2 | 2 - - -
  match @lib.parse_score(text) {
    Ok(_) => assert_true(false)
    Err(e) => assert_true(e.contains("小节"))
  }
}

///|
test "unknown token error" {
  let text =
    #| 1=C 4/4
    #| 女高: 5 9 2 1 | 2 - - -
  match @lib.parse_score(text) {
    Ok(_) => assert_true(false)
    Err(e) => assert_true(e.contains("音级"))
  }
}

///|
test "lyrics mismatch error" {
  let text =
    #| 1=C 4/4
    #| 女高: 5 3 2 1 | 2 - - -
    #| 女低: 1 1 1 1 | 1 - - -
    #| 歌词: 橘子
  match @lib.parse_score(text) {
    Ok(_) => assert_true(false)
    Err(e) => assert_true(e.contains("歌词"))
  }
}

///|
test "note_name" {
  assert_eq(@lib.note_name(60), "C4")
  assert_eq(@lib.note_name(61), "C#4")
  assert_eq(@lib.note_name(63), "D#4")
  assert_eq(@lib.note_name(69), "A4")
}

///|
test "empty input error" {
  match @lib.parse_score("") {
    Ok(_) => assert_true(false)
    Err(_) => assert_true(true)
  }
}

///|
test "missing header error" {
  match @lib.parse_score("女高: 1 1 1 1 | 1 - - -") {
    Ok(_) => assert_true(false)
    Err(e) => assert_true(e.contains("表头"))
  }
}

///|
test "format_score mentions voices and range verdict" {
  match @lib.parse_score(demo_text()) {
    Ok(score) => {
      let out = @lib.format_score(score)
      assert_true(out.contains("女高"))
      assert_true(out.contains("音域检查：通过"))
    }
    Err(_) => assert_true(false)
  }
}
