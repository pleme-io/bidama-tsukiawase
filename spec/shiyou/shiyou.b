@moduledoc """
shiyou (仕様): what tsukiawase keeps and what it owes. This is the one place to change first; `spec/check.b` holds it against the code.

    owed #=> []
"""

@doc """
promises: What tsukiawase keeps. Each `name` is the name of a test, and `says` is the promise in plain words.

    promises[0][:name] #=> "a promise whose test was renamed is found"
"""
def promises()
  [
    {
      name: "a promise whose test was renamed is found",
      says: "a promise no test holds is told"
    },
    {
      name: "a promise that is kept may not stay owed",
      says: "a debt a test already pays is told"
    },
    {
      name: "what can be built now is named, the debt that opens the most first",
      says: "whoever starts work is told which debts wait for nothing and how many wait behind each"
    },
    {
      name: "a part no layer owns may use nothing",
      says: "a part outside every layer is told when it uses another"
    },
    {
      name: "a claim nobody could read is told, never taken as true",
      says: "a claim with no file to read it in is never taken as true"
    },
    {
      name: "a ring of states with no way to an end is found",
      says: "states that can never end are told"
    },
    {
      name: "a test is read by the same sentence in every language",
      says: "a promise may be held by a test in blue, Rust, Go, TypeScript, Python, Ruby or Lua"
    },
    {
      name: "a checkout is read whole, and what was built or fetched is left out",
      says: "the check of a project reads its own tests and nobody else's"
    },
    {
      name: "a project that parts from its spec answers with status 1",
      says: "a check that finds a difference fails"
    }
  ]
end

@doc """
owed: What tsukiawase wants and has not built, in building order: a `name` for the test that will hold it, what it `says`, and the names it comes `after`.

    owed #=> []
"""
def owed()
  []
end
