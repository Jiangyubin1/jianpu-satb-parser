///|
/// 演示入口：解析内置的《橘子酸》示意片段并打印结果。
/// 输入文本与 examples/juzisuan.txt 完全一致。
/// 注意：这是为演示解析器写的两小节示意片段，
/// 不是《橘子酸》原曲的完整转录。
/// 运行：moon run cmd/main
fn main {
  let demo =
    #| 1=C 4/4
    #| 女高: 5 3 2 1 | 2 - - -
    #| 女低: 1 1 1 1 | 1 - - -
    #| 男高: 3 3 3 3 | 3 - - -
    #| 男低: 1 1 1 1 | 1 - - -
    #| 歌词: 橘子酸酸的
  match @lib.parse_score(demo) {
    Ok(score) => {
      println(@lib.format_score(score))
      println("解析成功：共 \{score.parts.length()} 个声部")
    }
    Err(e) => println("解析失败：\{e}")
  }
}
