# jianpu-satb-parser

简谱解析与 SATB 声部分谱工具（MoonBit 实现）。

把手写的简谱文本解析成结构化的音符数据，按女高 / 女低 / 男高 /
男低四个声部分开，并检查每个音是否在该声部的常规音域内。
面向合唱排练场景：拿到一份四声部简谱，先用它验算调号、拍数、
音域，确认无误再拿去排练，而不是排练时才发现某个声部唱不上去。

> 参赛项目：2026 MoonBit 12 月黑客松（新项目申报）。
> 报名 GitHub ID：`pk5zfntvwr-beep`。

## 快速开始

前置要求：MoonBit 工具链（`moon` 命令）。安装见
[官方下载页](https://www.moonbitlang.com/download/)：

```sh
curl -fsSL https://cli.moonbitlang.com/install/unix.sh | bash
export PATH="$HOME/.moon/bin:$PATH"
```

```sh
# 类型检查
moon check

# 构建
moon build

# 跑全部测试（19 个）
moon test

# 跑演示
moon run cmd/main
```

本地实测环境：`moon 0.1.20261126`、`moonc v1.0.0-rc1`（2026-12-03）。
`moon check` 0 错误，`moon build` 成功，`moon test` 19/19 通过，
`moon run cmd/main` 输出见下。

## 输入与输出示例

输入（`examples/juzisuan.txt`，与 `cmd/main` 内置演示完全一致）：

```
1=C 4/4
女高: 5 3 2 1 | 2 - - -
女低: 1 1 1 1 | 1 - - -
男高: 3 3 3 3 | 3 - - -
男低: 1 1 1 1 | 1 - - -
歌词: 橘子酸酸的
```

输出：

```
调号 1=C  拍号 4/4
女高 Soprano: 5(G4) 3(E4) 2(D4) 1(C4) | 2(D4)x16/4
女低 Alto: 1(C4) 1(C4) 1(C4) 1(C4) | 1(C4)x16/4
男高 Tenor: 3(E4) 3(E4) 3(E4) 3(E4) | 3(E4)x16/4
男低 Bass: 1(C4) 1(C4) 1(C4) 1(C4) | 1(C4)x16/4
音域检查：通过，共 0 处越界
解析成功：共 4 个声部
```

完整语法见 [GRAMMAR.md](GRAMMAR.md)：调号（`1=C`、`1=bE`）、
音级与升降号、高低音点、附点与下划线时值、延音线 `-`、
小节线、歌词对位、逐小节拍数校验。

## 核心 API

库包是 `pk5zfntvwr-beep/jianpu-satb-parser/src`，主要公开函数：

| 函数 | 作用 |
| --- | --- |
| `parse_score(text) -> Result[Score, String]` | 解析整首乐谱文本 |
| `parse_key(text) -> Result[Key, String]` | 解析调号，如 `"bE"` |
| `parse_note_token(tok, key, bar) -> Result[Note, String]` | 解析单个音符 token |
| `parse_voice_line(label, content, key, beats) -> Result[Part, String]` | 解析一行声部 |
| `find_part(score, voice) -> Part?` | 按声部取分谱 |
| `check_range(part) -> Array[RangeViolation]` | 检查一个声部的音域 |
| `check_score_ranges(score) -> Array[RangeViolation]` | 检查整首乐谱的音域 |
| `degree_to_midi(key, degree, accidental, octave) -> Int` | 音级换算 MIDI 号 |
| `note_name(midi) -> String` | MIDI 号转音名，如 60 -> `"C4"` |
| `format_score(score) -> String` | 可读摘要（含音域检查结果） |

错误用 `Result[_, String]` 返回，信息里带行号、声部名或 token 原文，
不抛异常、不静默忽略。时值用四分之一拍的整数记（四分音符 4，
附点 6，八分 2，十六分 1），不用浮点数。

## 项目结构

```
jianpu-satb-parser/
├── moon.mod            # 模块信息：pk5zfntvwr-beep/jianpu-satb-parser
├── LICENSE             # MIT
├── README.md
├── GRAMMAR.md          # 输入格式完整说明
├── src/
│   ├── moon.pkg        # 库包
│   ├── types.mbt       # 类型：Voice / Key / Note / Part / Score / RangeViolation
│   ├── pitch.mbt       # 调号解析、音级 -> MIDI、音名
│   ├── parser.mbt      # 文本切分、token 解析、整谱解析、歌词对位
│   └── satb.mbt        # 分谱查找、音域检查、可读输出
├── test/
│   ├── moon.pkg        # 测试包（导入 src 为 @lib）
│   └── parser_test.mbt # 19 个黑盒测试
├── cmd/
│   └── main/
│       ├── moon.pkg    # 可执行包
│       └── main.mbt    # 演示入口：解析内置片段并打印
└── examples/
    ├── juzisuan.txt    # 演示输入（两小节示意片段，非原曲完整转录）
    └── README.md       # 示例说明与实测输出
```

布局说明：本项目遵循 MoonBit 官方 `moon new` 的包布局
（库包 + `cmd/main` 可执行包 + `*_test.mbt` 黑盒测试），
只是库包放在 `src/`、测试放在 `test/`，以便职责清晰；
`moon check` / `moon build` / `moon test` 均已验证通过。

## 同类项目比较（2026-12-03 在 GitHub 上查到的结果）

查的关键词：简谱解析、numbered notation / jianpu parser、音阶 scale、
SATB 四声部、合唱乐谱、MoonBit 音乐类项目。
下面 5 个是最相关的。**本项目的代码是独立写的，没有复制其中任何一个
项目的代码**；借鉴的只是公开文档里讲清楚的通用思路（见“借鉴”一栏），
并在下面注明来源与许可证。

| 项目 | 做什么 | 语言 | 许可证 |
| --- | --- | --- | --- |
| [muzenplaats/musje](https://github.com/muzenplaats/musje) | 简谱音乐处理器：解析、渲染、播放 | JavaScript | Unlicense |
| [ssb22/jianpu-ly](https://github.com/ssb22/jianpu-ly) | 把简谱转成 LilyPond 排版代码，用于打印 | Python | Apache-2.0 |
| [huichiy/Music-Score-Converter](https://github.com/huichiy/Music-Score-Converter) | 把 MusicXML / MIDI 转成简谱的网页工具，带 OCR | TypeScript | MIT |
| [rahulk0908/satb-harmonizer](https://github.com/rahulk0908/satb-harmonizer) | 给一条旋律自动生成 SATB 四声部和声（ABC 记谱输入） | JavaScript | 无许可证文件 |
| [TMDLang/Tmd-TS](https://github.com/TMDLang/Tmd-TS) | TMD 记谱工具：首调（movable-do）思维，`?=` 改调即转调 | TypeScript | MIT |

我们的项目和它们的区别：

- **musje / jianpu-ly**：只做“简谱”这一端。musje 面向渲染播放，
  jianpu-ly 面向 LilyPond 打印；两者都不做 SATB 声部分离，
  也不做音域检查。我们的输入是“四行声部 + 一行歌词”的整谱文本，
  输出是分声部的音符数据 + 越界报告。
- **Music-Score-Converter**：方向相反，它是把五线谱 / MIDI
  **转成**简谱；我们是把手写简谱**解析成**结构化数据。
  借鉴：它用的大调半音表 `scaleDegrees = [0, 2, 4, 5, 7, 9, 11]`
  是十二平均律大调的通用事实，我们的 `scale_steps()` 用了同一组数，
  实现是自己写的。
- **satb-harmonizer**：它是“作曲”（给旋律生成和声），
  我们是“解析 + 校验”（给已写好的四声部简谱验算）。
  借鉴：它用的常规 SATB 音域（女高 C4–A5、女低 G3–D5、
  男高 C3–A4、男低 E2–E4）被我们用作音域检查的取值，
  这是合唱写作的通用约定，不是代码。
  注意：该仓库在 GitHub API 上查不到许可证文件，
  因此我们没有参考它的任何代码，只参考了 README 里公开的规则描述。
- **Tmd-TS**：它也是首调思维（`1`–`7` + 改调即转调），
  但它是一套面向流行歌曲创作的完整记谱语言（带段落、和弦、
  编排流程），我们的范围小得多：只做“解析 + 分谱 + 音域检查”
  这一件事，且输出是给程序用的结构化数据，不是给人看的乐谱。

### MoonBit 里的同类项目

在 GitHub 上用 `moonbit music`、`jianpu moonbit` 查过（2026-12-03）：
**没有找到用 MoonBit 写的简谱解析器，也没有 MoonBit 的 SATB 分谱工具**
（`jianpu moonbit` 搜索结果为 0）。
最接近的 MoonBit 音乐项目是：

- [Zcxssxx/moonbit-music-theory](https://github.com/Zcxssxx/moonbit-music-theory)
  （MoonBit，Apache-2.0）：纯代数音乐理论库，音名 / 音程 / 音阶 /
  和弦 / 罗马数字分析 / MIDI 编解码，还有声部进行诊断。
  它做的是**音名体系**（`C4`、`Cmaj7`）的理论计算，
  不解析简谱文本，不处理歌词，不做“四行声部分谱”。
  我们的音高换算思路与它在数学上是一致的（同一套十二平均律），
  但代码是独立写的，且本项目零依赖，没有引用它。
- [ubugeeei-prod/relanote](https://github.com/ubugeeei-prod/relanote)
  （MoonBit，MIT）：相对音高作曲语言，一切按相对音程写，
  不是简谱解析，也不是 SATB。
- [dowdiness/moondsp](https://github.com/dowdiness/moondsp)
  （MoonBit，Apache-2.0）：DSP 音频引擎；以及
  [xiaohedehub/MoonBit-Music-Audio-Library](https://github.com/xiaohedehub/MoonBit-Music-Audio-Library)
  （MoonBit，MIT）：WAV/MP3 等音频格式解析库。
  两者都处理音频信号/文件，不处理乐谱文本。

结论：本项目在 MoonBit 生态里补的是“简谱文本 -> SATB 结构化数据”
这一块空白，用的是通用音乐解析思路（分词、音级换算、逐小节校验、
音域表），不是对某个现有项目的移植。

## AI 辅助说明（按黑客松“AI 可解释”要求）

- 本项目用 AI 辅助编写代码、测试与文档，但**目标、技术选型与
  质量由参赛者掌握**：语法以 MoonBit 官方文档
  （`docs.moonbitlang.com` 的 Build System Tutorial 与
  A Tour of MoonBit for Beginners）为准，写出的每一点都经过
  `moon check` / `moon build` / `moon test` / `moon run` 实测，
  不是只凭模型记忆。
- 实测中发现并修正的两个与模型记忆不符的点，已记在下面
  “实现说明”里：`?` 运算符在当前工具链不可用、
  `derive(...)` 后置语法已废弃。
- 没有直接复制任何同类项目的代码（见上一节）。

## 实现说明（写代码时实际踩到的点）

- 工具链：`moon 0.1.20261126`，`moonc v1.0.0-rc1`。
  首次安装时标准库 `moonbitlang/core` 未随安装包解压成功，
  需先 `moon update` 再 `moon fetch moonbitlang/core`，
  并把取回的标准库放到 `~/.moon/lib/core`，否则
  `moon check` 会报 `Cannot inject the standard library`。
  这是本机安装问题，不是项目问题；在正常安装的工具链上
  `moon test` 可直接运行。
- `?` 运算符：在当前工具链的普通函数里不能用
  （`Parse error, unexpected token '?'`），因此全部错误传递
  都改成显式的 `match ... { Ok(v) => v, Err(e) => return Err(e) }`。
- `derive`：`struct ... } derive(Eq, Debug)` 的后置写法已废弃，
  统一改成声明前的 `#derive(Eq, Debug)`。
- `assert_true` 等断言只能在 `test` 块里用，不能放在普通
  helper 函数里；测试里的取声部 helper 因此改成返回空声部，
  让后续的长度断言去失败。
- 数组 `push` / `pop` 不需要 `let mut`（数组本身就是可变的），
  多余的 `mut` 会被编译器当作错误警告。
- 已知警告（不影响构建与测试，共 2 条）：`moon check` /
  `moon test` 会对 `test/moon.pkg` 报 `unused_package`，
  因为 `test/` 包里只有测试文件，检查器在分析非测试部分时
  认为导入未被使用；但 19 个测试全部经由 `@lib` 调用，
  导入实际是被使用的。这是工具链检查器的误报，
  不是代码问题。

## 黑客松验收对照

| 验收标准 | 本项目的情况 |
| --- | --- |
| MoonBit 为主要实现语言 | 全部业务逻辑为 MoonBit（`.mbt`），无其他语言实现 |
| 仓库公开、持续提交 | 待推送到 `github.com/pk5zfntvwr-beep/jianpu-satb-parser` 公开仓库（本机已备好完整项目，未推送） |
| 能够运行 | `moon run cmd/main` 可运行，输出见上；`moon build` 成功 |
| 清晰 README、可运行示例、必要测试 | 本文件 + `examples/juzisuan.txt` + `test/parser_test.mbt`（19 个测试） |
| 开源合规 | MIT，见 `LICENSE`；`moon.mod` 的 `license` 字段同样为 MIT |
| AI 可解释 | 见“AI 辅助说明”一节；所有语法依据均可追溯到官方文档与实测 |

## 局限与后续

见 [GRAMMAR.md](GRAMMAR.md) 的“v1 不支持的内容”：
弱起小节、跨小节连音线、反复/力度/装饰音、行内转调、
各声部不同歌词，v1 都不支持，遇到会明确报错而不是静默忽略。
后续可做：导出 MusicXML / MIDI（可参考 moonbit-music-theory
的 SMF 编解码）、五线谱渲染、多声部歌词。

## 许可证

MIT，见 [LICENSE](LICENSE)。
