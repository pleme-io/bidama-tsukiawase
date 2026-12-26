@moduledoc """
genba (現場, the place where the work is done): the checkout a spec is held against, read once and the same way in every project, whatever language its code is in.

A project's `spec/check.b` is then a few lines: it names its spec, adds its own laws to `drift`, and ends with `status`.

    ours?("/r/target/debug/a.rs", "/r") #=> false
"""

use("junjo", [:sort])
use("moji", [:after_first])
use("retsu", %i[flat_map is_empty])
use("settei", %i[knob settled])

use("tsukiawase", %i[disordered paid test_endings tests_in unheld])

@doc """
model: What the check may be told: `root`, the checkout it reads, which a nix check names as GEN_ROOT.

    model[:root][:default] #=> "."
"""
def model()
  {root: knob(".", {doc: "the checkout that is read"})}
end

@doc """
checkout: The directory the check reads.

    is_dir?(checkout) #=> true
"""
def checkout()
  settled("gen", model)[:root]
end

@doc """
left_out: The directories that hold what was built or fetched, never the project's own tests. A hidden directory is left out too.

    member?("target", left_out) #=> true
"""
def left_out()
  %w[build dist node_modules result target third_party vendor]
end

@doc """
ours?: Whether a file under `root` is the project's own: in no directory of `left_out`, in no hidden one, and not the spec itself.

    ours?("/r/src/a.rs", "/r") #=> true
    ours?("/r/spec/shiyou/shiyou.b", "/r") #=> false
    ours?("/r/spec/check.b", "/r") #=> false
    ours?("/r/.direnv/a.go", "/r") #=> false
"""
def ours?(path, root)
  rel = after_first(path, "#{root}/")
  not (
    rel == "spec/check.b" or
    starts_with?(rel, "spec/shiyou/") or
    any?((d) -> starts_with?(d, ".") or member?(d, left_out), split(rel, "/"))
  )
end

@doc """
sources_under: The project's own files that may hold a test, in a directory of a checkout.

    sources_under("/nonexistent", "/nonexistent") #=> []
"""
def sources_under(dir, root)
  if not is_dir?(dir)
    []
  else
    flat_map(
      filter((p) -> ours?(p, root), ls(dir)),
      fn(p)
        if is_dir?(p)
          sources_under(p, root)
        elsif any?((e) -> ends_with?(p, e), test_endings)
          [p]
        else
          []
        end
      end
    )
  end
end

@doc """
tests_under: The name of every test a checkout holds.

    tests_under("/nonexistent") #=> []
"""
def tests_under(root)
  distinct(
    flat_map(sources_under(root, root), (p) -> tests_in(p, read_file(p)))
  )
end

@doc """
drift: Where a project's promises and debts part from the tests its checkout holds, as sentences.

    drift([{name: "a", says: "w"}], [], []) #=> ["no test holds the promise: w (wanted: a)"]
"""
def drift(promises, owed, tests)
  append(unheld(promises, tests), paid(owed, tests), disordered(owed))
end

@doc """
status: What the check ends with: 0 when the two sides agree, 1 when anything parts.

    status([]) #=> 0
"""
def status(found)
  if is_empty(found)
    0
  else
    1
  end
end

def planted(files)
  root = temp_dir("genba")
  map(
    fn(f)
      path = path_join(root, f[0])
      mkdir_p(path_dirname(path))
      write_file(path, f[1])
    end,
    files
  )
  root
end

test "a checkout is read whole, and what was built or fetched is left out"
  rust = (name) -> join_lines(["#[test]", "fn #{name}() {}"])
  root = planted(
    [
      ["crates/a/src/lib.rs", rust("ours")],
      ["pkg/a_test.go", "func TestOurs(t *testing.T) {"],
      ["README.md", rust("a_page")],
      ["target/debug/a.rs", rust("built")],
      ["pkg/vendor/b/b_test.go", "func TestFetched(t *testing.T) {"],
      [".direnv/a.rs", rust("hidden")],
      ["spec/shiyou/shiyou.b", "test \"the spec's own\""],
      ["spec/check.b", "test \"the check's own\""],
      ["spec/models/a_spec.rb", "it 'ruby' do"]
    ]
  )
  assert sort(tests_under(root)) == %w[ours ruby]
  rm_rf(root)
end

test "a project that parts from its spec answers with status 1"
  promises = [{name: "it rains", says: "w"}]
  assert status(drift(promises, [], [])) == 1
  assert status(drift(promises, [], ["it rains"])) == 0
  assert status(drift([], promises, ["it rains"])) == 1
end
