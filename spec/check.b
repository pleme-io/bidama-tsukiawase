@moduledoc """
The spec held against the code, both ways: `blue run spec/check.b` says where they part, one sentence each, and ends with status 1 when they do.

    model[:root][:default] #=> "."
"""

use("retsu", %i[flat_map is_empty])
use("settei", %i[knob settled])
use("shiyou", %i[owed promises])
use("tsukiawase", %i[disordered paid tests_in unheld verdict])

@doc """
model: What the check may be told: `root`, the checkout it reads, which a nix check names as GEN_ROOT.

    model[:root][:default] #=> "."
"""
def model()
  {root: knob(".", {doc: "the checkout that is read"})}
end

def tests()
  bidamas = path_join(settled("gen", model)[:root], "bidamas")
  distinct(
    flat_map(
      filter((p) -> ends_with?(p, ".b"), walk_dir(bidamas)),
      (p) -> tests_in(p, read_file(p))
    )
  )
end

@doc """
drift: Every place the spec and the code part, as sentences.

    drift #=> []
"""
def drift()
  held = tests
  append(unheld(promises, held), paid(owed, held), disordered(owed))
end

test "the spec and the code agree"
  assert drift == []
end

def main()
  found = drift
  write_stdout(unlines(verdict(found, owed)))
  if not is_empty(found)
    exit_with(1)
  end
end
