@moduledoc """
tsukiawase (突き合わせ, two records laid side by side to see where they differ): a project's spec held against its code.

A project says what it is in `spec/`, as plain blue values, and a small program
hands those values and the code's own text to the words here. Every word answers
with sentences: one for each place the two part, and an empty list when they
agree. Neither side wins by itself, so a sentence is a question for whoever owns
the project, never an edit.

The words expect these shapes, and read nothing themselves; `genba` reads a checkout for them:

- a layer is `{name:, parts:, hears:}`: the parts it owns, and the layers it may use besides itself
- a promise is `{name:, says:}`: `name` is the test that holds it
- a debt is `{name:, says:, after:}`: a promise not kept yet; `after` names the debts it waits for
- a claim is `{says:, file:, text:, stands:}`: something true of the code today, seen as a text that is `:there` or `:gone`
- a state is `{name:, within:, next:, late:}`: how long a thing may stay in it, where it goes, and where it goes when time runs out

    apart("part", ["a", "b"], ["b"]) #=> ["part a is in the spec and has no code"]
"""

use("gurafu", %i[graph reachable])
use("junjo", [:sort_stable_by])
use("moji", %i[after_first lines name_words trim])
use("retsu", %i[find_first first flat_map is_empty last rest size])
use("ronri", [:any])
use("settei", [:merge])

@doc """
apart: what one side has and the other lacks, as sentences.

    apart("part", ["a", "b"], ["b", "c"]) #=> ["part a is in the spec and has no code", "part c is in the code and the spec does not know it"]
"""
def apart(kind, spec, code)
  append(
    map(
      (n) -> "#{kind} #{n} is in the spec and has no code",
      filter((n) -> not member?(n, code), spec)
    ),
    map(
      (n) -> "#{kind} #{n} is in the code and the spec does not know it",
      filter((n) -> not member?(n, spec), code)
    )
  )
end

@doc """
sentence: a function's name read as words, so a promise is written the same way whatever language its test is in.

    sentence("a_learner_boots") #=> "a learner boots"
"""
def sentence(name)
  replace(name, "_", " ")
end

@doc """
after_each: what follows each place a text says `mark`.

    after_each("x=1 x=2", "x=") #=> ["1 ", "2"]
"""
def after_each(text, mark)
  rest(split(text, mark))
end

@doc """
quoted: the text a quote opens, up to the same quote again; nil when the text opens with none.

    quoted("'it rains', () => {") #=> "it rains"
    quoted("name, () => {") #=> nil
"""
def quoted(text)
  mark = first(chars(text))
  if member?(mark, ["\"", "'", "`"])
    first(rest(split(text, mark)))
  end
end

@doc """
called: the sentences a source gives to a test word that starts a line: `it("..."`, `test '...'`, `t.Run("..."`.

    called("  it('rains', () => {", ["it"]) #=> ["rains"]
    called("  await('rains')", ["it"]) #=> []
"""
def called(text, words)
  openings = flat_map(words, (w) -> ["#{w}(", "#{w} "])
  flat_map(
    map(trim, lines(text)),
    fn(line)
      filter(
        (n) -> n != nil,
        map(
          (o) -> quoted(after_first(line, o)),
          filter((o) -> starts_with?(line, o), openings)
        )
      )
    end
  )
end

@doc """
named: the functions a source declares under a mark, each read as a sentence.

    named("def test_it_rains(self):", "def test_") #=> ["it rains"]
"""
def named(text, mark)
  map((t) -> sentence(first(split(t, "("))), after_each(text, mark))
end

@doc """
go_sentence: a Go test's name after `Test`, as a sentence, in either way Go writes it.

    go_sentence("ItRains") #=> "it rains"
    go_sentence("_it_rains") #=> "it rains"
    go_sentence("AnHTTPServerBoots") #=> "an httpserver boots"
"""
def go_sentence(name)
  cs = chars(name)
  capital = (c) -> c != nil and c != downcase(c)
  spaced = map(
    fn(i)
      if capital(cs[i]) and i > 0 and not capital(cs[i - 1])
        " #{cs[i]}"
      else
        cs[i]
      end
    end,
    range(0, size(cs))
  )
  join(map(downcase, name_words(join(spaced, ""))), " ")
end

@doc """
test_endings: the endings of the files `tests_in` can read.

    member?(".go", test_endings) #=> true
"""
def test_endings()
  %w[.b .rs .go .ts .tsx .js .mjs .py .rb .lua]
end

@doc """
tests_in: the names of the tests a source declares, as sentences: Blue's `test "..."`, the function under a `#[test]` or a `#[tokio::test]` in Rust, Go's `func TestX` and `t.Run("..."`, `it` and `test` in TypeScript, JavaScript, Ruby and Lua, `def test_x` in Python and Ruby. A source of another kind declares none.

    tests_in("a.md", "it rains") #=> []
    tests_in("a.go", "func TestItRains(t *testing.T) {") #=> ["it rains"]
"""
def tests_in(path, text)
  ending = ".#{last(split(path, "."))}"
  if ending == ".b"
    map((t) -> first(split(t, "\"")), after_each(text, "test \""))
  elsif ending == ".rs"
    map(
      (t) -> sentence(first(split(first(after_each(t, "fn ")), "("))),
      filter(
        (t) -> contains?(t, "fn "),
        append(after_each(text, "#[test]"), after_each(text, "#[tokio::test"))
      )
    )
  elsif ending == ".go"
    append(
      map(
        (t) -> go_sentence(first(split(t, "("))),
        after_each(text, "func Test")
      ),
      called(text, ["t.Run"])
    )
  elsif member?(ending, %w[.ts .tsx .js .mjs .lua])
    called(text, %w[it test])
  elsif ending == ".py"
    named(text, "def test_")
  elsif ending == ".rb"
    append(called(text, %w[it test]), named(text, "def test_"))
  else
    []
  end
end

@doc """
unheld: the promises no test holds, given the names of every test.

    unheld([{name: "it rains", says: "w"}], []) #=> ["no test holds the promise: w (wanted: it rains)"]
"""
def unheld(promises, tests)
  map(
    (p) -> "no test holds the promise: #{p[:says]} (wanted: #{p[:name]})",
    filter((p) -> not member?(p[:name], tests), promises)
  )
end

@doc """
paid: what is still written as owed though a test already holds it.

    paid([{name: "it rains"}], ["it rains"]) #=> ["owed and already held by a test, so it is a promise now: it rains"]
"""
def paid(owed, tests)
  map(
    fn(o)
      "owed and already held by a test, so it is a promise now: #{o[:name]}"
    end,
    filter((o) -> member?(o[:name], tests), owed)
  )
end

@doc """
disordered: each debt that waits for one that is not owed before it.

    disordered([{name: "b", after: ["a"]}, {name: "a", after: []}]) #=> ["b waits for a, which is not owed before it"]
"""
def disordered(owed)
  step = fn(acc, o)
    early = filter((n) -> not member?(n, acc[:seen]), o[:after] or [])
    {
      seen: append(acc[:seen], [o[:name]]),
      said: append(
        acc[:said],
        map(
          (n) -> "#{o[:name]} waits for #{n}, which is not owed before it",
          early
        )
      )
    }
  end
  reduce(step, {seen: [], said: []}, owed)[:said]
end

@doc """
opened_by: the debts that cannot be built before `name` is: those that wait for it, and those that wait for them. `owed` stands in building order.

    opened_by([{name: "a", after: []}, {name: "b", after: ["a"]}, {name: "c", after: ["b"]}], "a") #=> ["b", "c"]
"""
def opened_by(owed, name)
  step = fn(acc, o)
    if any((n) -> n == name or member?(n, acc), o[:after] or [])
      append(acc, [o[:name]])
    else
      acc
    end
  end
  reduce(step, [], owed)
end

@doc """
ready: the debts that can be built now, since nothing they wait for is still owed, the one that opens the most first. Each is the debt as written, with `opens:`, how many wait behind it.

    map((o) -> o[:name], ready([{name: "a", after: []}, {name: "b", after: []}, {name: "c", after: ["b"]}])) #=> ["b", "a"]
"""
def ready(owed)
  names = map((o) -> o[:name], owed)
  free = filter((o) -> not any((n) -> member?(n, names), o[:after] or []), owed)
  weighed = map((o) -> merge(o, {opens: size(opened_by(owed, o[:name]))}), free)
  sort_stable_by((o) -> -o[:opens], weighed)
end

@doc """
layer_of: the layer that owns a part; nil when none does.

    layer_of([{name: :low, parts: ["a"], hears: []}], "a")[:name] #=> :low
"""
def layer_of(layers, part)
  find_first((l) -> member?(part, l[:parts]), layers)
end

@doc """
parts_of: every part the layers own, in order.

    parts_of([{name: :low, parts: ["a"], hears: []}, {name: :high, parts: ["b"], hears: [:low]}]) #=> ["a", "b"]
"""
def parts_of(layers)
  flat_map(layers, (l) -> l[:parts])
end

@doc """
misshapen: a part owned by two layers, and a layer that hears one nobody declared.

    misshapen([{name: :low, parts: ["a"], hears: [:sky]}]) #=> ["layer low hears sky, which is no layer"]
"""
def misshapen(layers)
  names = map((l) -> l[:name], layers)
  parts = parts_of(layers)
  append(
    map(
      (p) -> "part #{p} is owned by two layers",
      filter((p) -> size(filter((q) -> q == p, parts)) > 1, distinct(parts))
    ),
    flat_map(
      layers,
      fn(l)
        map(
          (h) -> "layer #{to_s(l[:name])} hears #{to_s(h)}, which is no layer",
          filter((h) -> not member?(h, names), l[:hears])
        )
      end
    )
  )
end

@doc """
allowed?: whether one part may use another: both in one layer, or the second in a layer the first one's layer hears.

    allowed?([{name: :low, parts: ["a", "b"], hears: []}], "a", "b") #=> true
"""
def allowed?(layers, part, used)
  mine = layer_of(layers, part)
  theirs = layer_of(layers, used)
  not mine.nil? and
    not theirs.nil? and
    member?(theirs[:name], append([mine[:name]], mine[:hears]))
end

@doc """
crossed: the uses no layer allows and nobody owes, and the owed ones that are gone. A use is `[user, used]`; `waiting` lists the uses that are known and to be removed.

    crossed([{name: :low, parts: ["a"], hears: []}, {name: :high, parts: ["b"], hears: [:low]}], [["a", "b"]], []) #=> ["a uses b, which its layer may not hear"]
"""
def crossed(layers, uses, waiting)
  found = filter((u) -> not allowed?(layers, u[0], u[1]), uses)
  append(
    map(
      (u) -> "#{u[0]} uses #{u[1]}, which its layer may not hear",
      filter((u) -> not member?(u, waiting), found)
    ),
    map(
      fn(u)
        "#{u[0]} no longer uses #{u[1]}, so that crossing is no longer owed"
      end,
      filter((u) -> not member?(u, found), waiting)
    )
  )
end

@doc """
moved: the claims about the code that are no longer so. `texts` maps each claim's `file` to what was read there; a claim whose file was not read is told too, because nothing was seen.

    moved([{says: "it never joins", file: "a", text: "join", stands: :gone}], {"a" => "join()"}) #=> ["the spec says: it never joins. The code changed: join is there now in a"]
"""
def moved(claims, texts)
  flat_map(
    claims,
    fn(c)
      text = get(texts, c[:file])
      if text.nil?
        [
          "the spec says: #{c[:says]}. Nothing was read at #{c[:file]}, so it is not known"
        ]
      elsif contains?(text, c[:text]) and c[:stands] == :gone
        [
          "the spec says: #{c[:says]}. The code changed: #{c[:text]} is there now in #{c[:file]}"
        ]
      elsif not contains?(text, c[:text]) and c[:stands] == :there
        [
          "the spec says: #{c[:says]}. The code changed: #{c[:text]} is gone from #{c[:file]}"
        ]
      else
        []
      end
    end
  )
end

@doc """
stuck: every way a thing could stay in a state for ever: a state that leads nowhere known, one with no time limit, one whose late exit is itself with nothing else to do, and one the end cannot be reached from. `ends` are the states a thing may rest in.

    stuck([{name: :asked, within: nil, next: [:gone], late: :gone}, {name: :gone, within: nil, next: [], late: nil}], [:gone]) #=> ["state asked has no time limit"]
"""
def stuck(states, ends)
  names = map((s) -> s[:name], states)
  edges = flat_map(
    states,
    fn(s)
      map(
        (n) -> [s[:name], n],
        filter((n) -> not n.nil?, append(s[:next], [s[:late]]))
      )
    end
  )
  ways = graph(edges, {})
  flat_map(
    filter((s) -> not member?(s[:name], ends), states),
    fn(s)
      name = to_s(s[:name])
      append(
        map(
          (n) -> "state #{name} leads to #{to_s(n)}, which is no state",
          filter(
            (n) -> not n.nil? and not member?(n, names),
            append(s[:next], [s[:late]])
          )
        ),
        if s[:within].nil?
          ["state #{name} has no time limit"]
        else
          []
        end,
        if s[:late].nil?
          ["state #{name} has no way out when time runs out"]
        else
          []
        end,
        if is_empty(filter((n) -> member?(n, ends), reachable(ways, s[:name])))
          ["state #{name} never reaches an end"]
        else
          []
        end
      )
    end
  )
end

@doc """
verdict: what a check prints: the sentences, or that the two agree and how much is owed.

    verdict([], [{name: "a"}]) #=> ["the spec and the code agree; 1 owed"]
"""
def verdict(found, owed)
  if is_empty(found)
    ["the spec and the code agree; #{size(owed)} owed"]
  else
    append(found, ["the spec and the code part in #{size(found)} places"])
  end
end

test "a promise whose test was renamed is found"
  assert size(unheld([{name: "a", says: "w"}], ["b"])) == 1
  assert unheld([{name: "a", says: "w"}], ["a"]) == []
end

test "a promise that is kept may not stay owed"
  assert size(paid([{name: "a"}, {name: "b"}], ["b"])) == 1
end

test "blue's own tests are read by their sentence"
  assert tests_in(
    "a.b",
    join_lines(["test \"it rains\"", "  assert 1 == 1"])
  ) == ["it rains"]
end

test "a test is read by the same sentence in every language"
  sources = [
    ["a.b", "test \"it rains\""],
    ["a.rs", join_lines(["#[test]", "fn it_rains() {}"])],
    ["a.go", "func TestItRains(t *testing.T) {"],
    ["b.go", "func Test_it_rains(t *testing.T) {"],
    ["c.go", "\tt.Run(\"it rains\", func(t *testing.T) {"],
    ["a.ts", "  it('it rains', () => {"],
    ["b.js", "test(`it rains`, async () => {"],
    ["a.py", "def test_it_rains():"],
    ["a.rb", "  it \"it rains\" do"],
    ["b.rb", "  def test_it_rains()"],
    ["a.lua", "  it(\"it rains\", function()"]
  ]
  assert map((s) -> tests_in(s[0], s[1]), sources) ==
    map((_s) -> ["it rains"], sources)
end

test "a word that only ends like a test word declares no test"
  assert tests_in(
    "a.ts",
    join_lines(["exit('it rains')", "await('it rains')"])
  ) == []
  assert tests_in("a.ts", "it(name, () => {") == []
end

test "a function that is no test holds nothing"
  assert tests_in(
    "a.rs",
    join_lines(["fn it_rains() {}", "#[test]", "fn it_pours() {}"])
  ) == ["it pours"]
end

test "an async test with arguments is read by its name"
  text = join_lines(
    ["#[tokio::test(flavor = \"multi_thread\")]", "async fn it_rains() {}"]
  )
  assert tests_in("a.rs", text) == ["it rains"]
end

test "a crossing is owed exactly as long as it exists"
  layers = [
    {name: :low, parts: ["a"], hears: []},
    {name: :high, parts: ["b"], hears: [:low]}
  ]
  assert crossed(layers, [%w[b a]], []) == []
  assert size(crossed(layers, [%w[a b]], [])) == 1
  assert crossed(layers, [%w[a b]], [%w[a b]]) == []
  assert size(crossed(layers, [], [%w[a b]])) == 1
end

test "a part no layer owns may use nothing"
  assert size(crossed([], [%w[a b]], [])) == 1
end

test "a claim nobody could read is told, never taken as true"
  claim = {says: "s", file: "a", text: "t", stands: :gone}
  assert size(moved([claim], {})) == 1
  assert moved([claim], {"a" => ""}) == []
  assert size(moved([assoc(claim, :stands, :there)], {"a" => ""})) == 1
  assert moved([assoc(claim, :stands, :there)], {"a" => "t"}) == []
end

test "a ring of states with no way to an end is found"
  ring = [
    {name: :a, within: "1m", next: [:b], late: :b},
    {name: :b, within: "1m", next: [:a], late: :a},
    {name: :gone, within: nil, next: [], late: nil}
  ]
  assert size(stuck(ring, [:gone])) == 2
end

test "a state that leads nowhere known is found"
  assert member?(
    "state a leads to sky, which is no state",
    stuck([{name: :a, within: "1m", next: [:sky], late: :sky}], [:gone])
  )
end

test "a state with no limit and no way out is told twice"
  bare = [
    {name: :a, within: nil, next: [:gone], late: nil},
    {name: :gone, within: nil, next: [], late: nil}
  ]
  assert stuck(bare, [:gone]) ==
    ["state a has no time limit", "state a has no way out when time runs out"]
end

test "what can be built now is named, the debt that opens the most first"
  owed = [
    {name: "a", after: []},
    {name: "b", after: ["long paid"]},
    {name: "c", after: ["b"]},
    {name: "d", after: ["c"]},
    {name: "e", after: %w[a d]}
  ]
  assert map((o) -> [o[:name], o[:opens]], ready(owed)) == [["b", 3], ["a", 1]]
  assert ready([]) == []
end

test "a verdict on what parts ends with the count"
  assert verdict(["x"], []) == ["x", "the spec and the code part in 1 places"]
end
